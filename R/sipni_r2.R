# sipni_r2.R -- SI-PNI access via the healthbr-data Cloudflare R2 mirror
#
# The healthbr-data project redistributes the SI-PNI datasets exactly as
# published by the Ministry of Health, as hive-partitioned Parquet:
#   sipni/microdados/            ano=YYYY/mes=MM/uf=XX/   (2020+, JSON origin)
#   sipni/agregados/doses/       ano=YYYY/uf=XX/          (DPNI, 1994-2019)
#   sipni/agregados/cobertura/   ano=YYYY/uf=XX/          (CPNI, 1994-2019)
#   sipni/dicionarios/           *.parquet                (flat files)
# All values are byte-identical to the source files; every Parquet carries a
# `healthbr` provenance record and each dataset has a manifest.json.
#
# NOTE: the 2020+ microdata on R2 comes from the Ministry's JSON exports
# (56 fields, names like `dt_vacina`, `ds_vacina`), NOT from the CSV exports
# `source = "datasus"` reads (same 56 fields, seven with another name).
# Each source returns its own column set, exactly as published.

# ============================================================================
# constants
# ============================================================================

#' R2 prefixes for the SI-PNI datasets
#' @noRd
sipni_r2_prefix_microdados <- "sipni/microdados"

#' @noRd
sipni_r2_prefix_doses <- "sipni/agregados/doses"

#' @noRd
sipni_r2_prefix_cobertura <- "sipni/agregados/cobertura"

#' @noRd
sipni_r2_prefix_dicionarios <- "sipni/dicionarios"

#' Manifest object paths (microdados manifest lives at sipni/manifest.json --
#' legacy exception documented in the healthbr-data consumer contract)
#' @noRd
sipni_r2_manifest_paths <- c(
  microdados = "sipni/manifest.json",
  doses = "sipni/agregados/doses/manifest.json",
  cobertura = "sipni/agregados/cobertura/manifest.json"
)


# ============================================================================
# manifest summaries (availability + provenance)
# ============================================================================

#' Summarize one SI-PNI manifest into a partition-level tibble
#'
#' @param which One of "microdados", "doses", "cobertura".
#' @param cache_dir Resolved sipni cache directory.
#' @return A tibble (dataset, year, month, uf, records, processing_timestamp,
#'   source_url), or NULL when the manifest is unreachable and not cached.
#' @noRd
.sipni_r2_manifest_summary <- function(which, cache_dir) {
  manifest <- .r2_manifest(sipni_r2_manifest_paths[[which]], cache_dir)
  if (is.null(manifest) || is.null(manifest$partitions)) {
    return(NULL)
  }

  parts <- manifest$partitions
  keys <- names(parts)

  get_chr <- function(field) {
    vapply(
      parts,
      function(p) {
        v <- p[[field]]
        if (is.null(v) || length(v) == 0) NA_character_ else as.character(v[1])
      },
      character(1),
      USE.NAMES = FALSE
    )
  }
  records <- vapply(
    parts,
    function(p) {
      v <- p[["total_records"]]
      if (is.null(v) || length(v) == 0) NA_real_ else as.numeric(v[1])
    },
    numeric(1),
    USE.NAMES = FALSE
  )

  if (which == "microdados") {
    year <- as.integer(substr(keys, 1, 4))
    month <- as.integer(substr(keys, 6, 7))
    uf <- rep(NA_character_, length(keys))
  } else {
    year <- as.integer(substr(keys, 1, 4))
    month <- rep(NA_integer_, length(keys))
    uf <- substr(keys, 6, 7)
  }

  summ <- tibble::tibble(
    dataset = which,
    year = year,
    month = month,
    uf = uf,
    records = records,
    processing_timestamp = get_chr("processing_timestamp"),
    source_url = get_chr("source_url")
  )

  # remember microdata years for dynamic year validation this session
  if (which == "microdados") {
    .r2_env[["sipni_years"]] <- sort(unique(summ$year))
  }

  summ
}


#' Provenance rows for the partitions a sipni_data() call touched
#' @return A tibble or NULL (never errors).
#' @noRd
.sipni_r2_provenance <- function(ftp_source, api_source, params, cache_dir) {
  out <- list()
  tryCatch(
    {
      if (identical(api_source, "r2") && length(params$api_years) > 0) {
        s <- .sipni_r2_manifest_summary("microdados", cache_dir)
        if (!is.null(s)) {
          out <- c(
            out,
            list(s[
              s$year %in% params$api_years & s$month %in% params$month_vals,
            ])
          )
        }
      }
      if (identical(ftp_source, "r2") && length(params$ftp_years) > 0) {
        which <- if (toupper(params$type) == "CPNI") "cobertura" else "doses"
        s <- .sipni_r2_manifest_summary(which, cache_dir)
        if (!is.null(s)) {
          out <- c(
            out,
            list(s[
              s$year %in% params$ftp_years & s$uf %in% params$target_ufs,
            ])
          )
        }
      }
      if (length(out) == 0) {
        return(NULL)
      }
      dplyr::bind_rows(out)
    },
    error = function(e) NULL
  )
}


#' ETag of the Ministry file behind each month of the mirror microdata
#'
#' @param creds Credentials list: the manifest only describes the public
#'   bucket, so nothing is returned for another one.
#' @return Named character ("2025-05" -> ETag), or NULL if unknown.
#' @noRd
.sipni_r2_month_etags <- function(cache_dir, creds = NULL) {
  if (
    !is.null(creds) &&
      !(identical(creds$endpoint, healthbr_r2_endpoint) &&
        identical(creds$bucket, healthbr_r2_bucket))
  ) {
    return(NULL)
  }
  manifest <- tryCatch(
    .r2_manifest(sipni_r2_manifest_paths[["microdados"]], cache_dir),
    error = function(e) NULL
  )
  if (is.null(manifest$partitions)) {
    return(NULL)
  }
  vapply(
    manifest$partitions,
    function(p) as.character(p$source_etag %||% NA_character_)[1],
    character(1)
  )
}


#' ETag of one month, or NULL if unknown
#' @noRd
.sipni_month_etag <- function(etags, year, month) {
  key <- sprintf("%d-%02d", as.integer(year), as.integer(month))
  if (is.null(etags) || !key %in% names(etags)) NULL else etags[[key]]
}


#' Years available in the R2 microdata (session-cached), or NULL
#' @noRd
.sipni_r2_microdados_years <- function() {
  .r2_env[["sipni_years"]]
}


# ============================================================================
# local cache helpers for the R2 paths
# ============================================================================

#' Distinct partition combos already present in a local partitioned cache
#'
#' @param cache_dir Resolved cache directory.
#' @param dataset_name Cache dataset name.
#' @param cols Character vector of partition columns to read.
#' @return A tibble of distinct combos (possibly empty).
#' @noRd
.sipni_r2_cached_combos <- function(cache_dir, dataset_name, cols) {
  proto <- list(year = integer(0), month = integer(0), uf_source = character(0))
  empty <- tibble::as_tibble(proto[cols])
  if (!.has_arrow() || !.has_partitioned_cache(cache_dir, dataset_name)) {
    return(empty)
  }
  tryCatch(
    {
      ds <- arrow::open_dataset(
        file.path(cache_dir, dataset_name),
        unify_schemas = TRUE
      )
      ds |>
        dplyr::select(dplyr::all_of(cols)) |>
        dplyr::distinct() |>
        dplyr::collect()
    },
    error = function(e) empty
  )
}


# ============================================================================
# microdata fetch (2020+, sipni/microdados/)
# ============================================================================

#' Standardize a collected R2 microdata chunk to module conventions
#'
#' Adds `year`, `month` (integer) and `uf_source` from the hive partition
#' values and drops the raw partition columns. Data columns are untouched.
#' @noRd
.sipni_r2_shape_microdados <- function(df, year) {
  df$year <- as.integer(year)
  df$month <- as.integer(df$mes)
  df$uf_source <- as.character(df$uf)
  df$mes <- NULL
  df$uf <- NULL
  cols <- names(df)
  df[, c(
    "year",
    "month",
    "uf_source",
    setdiff(cols, c("year", "month", "uf_source"))
  )]
}


#' Fetch SI-PNI microdata (2020+) from R2
#'
#' Serves what is in the local partitioned cache and still matches the mirror
#' (months are republished at any time, see `.cache_matches_source()`) and
#' reads the remaining (year, month, uf) combos from the bucket, opening one dataset
#' per year (`ano=YYYY/` subtree) so no bucket-wide listing is needed.
#'
#' @return list(results = list of tibbles, failed_labels = character).
#' @noRd
.sipni_r2_fetch_microdados <- function(
  years,
  months,
  ufs,
  cache,
  cache_dir,
  creds
) {
  cache_dir <- .sipni_cache_dir(cache_dir)
  dataset_name <- "sipni_r2_data"
  results <- list()
  failed <- character(0)
  etags <- .sipni_r2_month_etags(cache_dir, creds)

  # 1. serve cached combos locally
  wanted <- expand.grid(
    year = as.integer(years),
    month = as.integer(months),
    uf_source = ufs,
    stringsAsFactors = FALSE
  )
  have <- tibble::tibble(
    year = integer(0),
    month = integer(0),
    uf_source = character(0)
  )
  if (isTRUE(cache)) {
    combos <- .sipni_r2_cached_combos(
      cache_dir,
      dataset_name,
      c("year", "month", "uf_source")
    )
    combos <- dplyr::semi_join(
      combos,
      wanted,
      by = c("year", "month", "uf_source")
    )
    # a month republished after it was cached is read again
    fresh <- vapply(
      seq_len(nrow(combos)),
      function(i) {
        .cache_matches_source(
          cache_dir,
          dataset_name,
          as.list(combos[i, c("uf_source", "year", "month")]),
          .sipni_month_etag(etags, combos$year[i], combos$month[i])
        )
      },
      logical(1)
    )
    combos <- combos[fresh, , drop = FALSE]
    if (nrow(combos) > 0) {
      have <- dplyr::inner_join(
        wanted,
        combos,
        by = c("year", "month", "uf_source")
      )
      if (nrow(have) > 0) {
        ds <- arrow::open_dataset(
          file.path(cache_dir, dataset_name),
          unify_schemas = TRUE
        )
        cached <- ds |>
          dplyr::filter(
            .data$year %in% !!unique(have$year),
            .data$month %in% !!unique(have$month),
            .data$uf_source %in% !!unique(have$uf_source)
          ) |>
          dplyr::collect()
        # trim to the servable combos: the coarse filter also brings others,
        # including outdated partitions that are read again below
        cached <- .r2_trim_to_wanted(
          cached,
          have,
          c("year", "month", "uf_source")
        )
        cached <- .sipni_front_cols(cached, c("year", "month", "uf_source"))
        if (nrow(cached) > 0) results <- c(results, list(cached))
      }
    }
  }

  todo <- dplyr::anti_join(wanted, have, by = c("year", "month", "uf_source"))
  if (nrow(todo) == 0) {
    return(list(results = results, failed_labels = failed))
  }

  # 2. read missing combos from R2, one arrow dataset per year
  for (y in sort(unique(todo$year))) {
    todo_y <- todo[todo$year == y, ]
    ds <- tryCatch(
      .r2_open_dataset(
        paste0(sipni_r2_prefix_microdados, "/ano=", y),
        creds,
        partition_cols = c("mes", "uf")
      ),
      error = function(e) NULL
    )
    if (is.null(ds)) {
      failed <- c(
        failed,
        paste0("R2 ", y, "-", sprintf("%02d", sort(unique(todo_y$month))))
      )
      next
    }

    for (m in sort(unique(todo_y$month))) {
      need_ufs <- todo_y$uf_source[todo_y$month == m]
      mes_chr <- sprintf("%02d", m)
      cli::cli_inform(c(
        "i" = "Reading SI-PNI microdata from R2: {y}-{mes_chr} ({length(need_ufs)} UF(s))..."
      ))
      df <- tryCatch(
        {
          ds |>
            dplyr::filter(.data$mes == !!mes_chr, .data$uf %in% !!need_ufs) |>
            dplyr::collect()
        },
        error = function(e) NULL
      )

      if (is.null(df) || nrow(df) == 0) {
        failed <- c(failed, paste0("R2 ", y, "-", mes_chr))
        next
      }

      df <- .sipni_r2_shape_microdados(df, y)
      if (isTRUE(cache)) {
        keys <- lapply(unique(df$uf_source), function(u) {
          list(uf_source = u, year = as.integer(y), month = as.integer(m))
        })
        for (k in keys) {
          unlink(
            .cache_partition_path(cache_dir, dataset_name, k),
            recursive = TRUE
          )
        }
        .cache_append_partitioned(
          df,
          cache_dir,
          dataset_name,
          c("uf_source", "year", "month")
        )
        for (k in keys) {
          .cache_stamp(
            cache_dir,
            dataset_name,
            k,
            .sipni_month_etag(etags, y, m)
          )
        }
      }
      results <- c(results, list(df))
    }
  }

  list(results = results, failed_labels = failed)
}


# ============================================================================
# aggregated fetch (1994-2019, sipni/agregados/{doses,cobertura}/)
# ============================================================================

#' Fetch SI-PNI aggregated data (DPNI/CPNI, 1994-2019) from R2
#'
#' Output is shaped exactly like the FTP path (`year` + `uf_source` + the
#' original DBF columns, CPNI `COBERT` decimal comma fixed), and shares the
#' FTP path's local partitioned cache -- the content is identical by
#' construction, only the transport differs.
#'
#' @return list(results = list of tibbles, failed_labels = character).
#' @noRd
.sipni_r2_fetch_agregados <- function(
  type,
  years,
  ufs,
  cache,
  cache_dir,
  creds
) {
  cache_dir <- .sipni_cache_dir(cache_dir)
  type <- toupper(type)
  prefix <- if (type == "CPNI") {
    sipni_r2_prefix_cobertura
  } else {
    sipni_r2_prefix_doses
  }
  dataset_name <- stringr::str_c("sipni_", tolower(type), "_data")
  results <- list()
  failed <- character(0)

  # 1. serve cached combos locally (cache shared with the FTP path)
  wanted <- expand.grid(
    year = as.integer(years),
    uf_source = ufs,
    stringsAsFactors = FALSE
  )
  have <- tibble::tibble(year = integer(0), uf_source = character(0))
  if (isTRUE(cache)) {
    combos <- .sipni_r2_cached_combos(
      cache_dir,
      dataset_name,
      c("year", "uf_source")
    )
    if (nrow(combos) > 0) {
      have <- dplyr::inner_join(wanted, combos, by = c("year", "uf_source"))
      if (nrow(have) > 0) {
        ds <- arrow::open_dataset(
          file.path(cache_dir, dataset_name),
          unify_schemas = TRUE
        )
        cached <- ds |>
          dplyr::filter(
            .data$year %in% !!unique(have$year),
            .data$uf_source %in% !!unique(have$uf_source)
          ) |>
          dplyr::collect()
        cached <- .r2_trim_to_wanted(cached, wanted, c("year", "uf_source"))
        cached <- .sipni_front_cols(cached, c("year", "uf_source"))
        if (nrow(cached) > 0) results <- c(results, list(cached))
      }
    }
  }

  todo <- dplyr::anti_join(wanted, have, by = c("year", "uf_source"))
  if (nrow(todo) == 0) {
    return(list(results = results, failed_labels = failed))
  }

  # 2. read missing combos from R2, one arrow dataset per year
  for (y in sort(unique(todo$year))) {
    need_ufs <- todo$uf_source[todo$year == y]
    cli::cli_inform(c(
      "i" = "Reading SI-PNI {type} from R2: {y} ({length(need_ufs)} UF(s))..."
    ))
    df <- tryCatch(
      {
        ds <- .r2_open_dataset(
          paste0(prefix, "/ano=", y),
          creds,
          partition_cols = "uf"
        )
        ds |>
          dplyr::filter(.data$uf %in% !!need_ufs) |>
          dplyr::collect()
      },
      error = function(e) NULL
    )

    if (is.null(df) || nrow(df) == 0) {
      failed <- c(failed, paste("R2", type, y))
      next
    }

    df$year <- as.integer(y)
    df$uf_source <- as.character(df$uf)
    df$uf <- NULL
    # same fix the FTP path applies before caching (decimal comma)
    if (type == "CPNI" && "COBERT" %in% names(df)) {
      df$COBERT <- gsub(",", ".", df$COBERT)
    }
    cols <- names(df)
    df <- df[, c("year", "uf_source", setdiff(cols, c("year", "uf_source")))]

    if (isTRUE(cache)) {
      .cache_append_partitioned(
        df,
        cache_dir,
        dataset_name,
        c("uf_source", "year")
      )
    }
    results <- c(results, list(df))
  }

  list(results = results, failed_labels = failed)
}


# ============================================================================
# lazy access (remote arrow dataset, no download)
# ============================================================================

#' Lazy query over the remote R2 dataset (single era only)
#'
#' Returns the remote dataset filtered by the request. Column layout is the
#' bucket contract layout (partition columns `ano`, `mes`, `uf` as strings),
#' not the eager `year`/`month`/`uf_source` convention -- dplyr verbs are
#' pushed down to R2, so only the touched row groups are transferred.
#'
#' @return An arrow Dataset query, a duckdb tbl, or NULL if the request
#'   spans both eras (mixed FTP + microdata years).
#' @noRd
.sipni_r2_lazy <- function(params, backend, creds) {
  has_ftp <- length(params$ftp_years) > 0
  has_api <- length(params$api_years) > 0
  if (has_ftp && has_api) {
    return(NULL)
  }

  if (has_api) {
    ds <- .r2_open_dataset(
      sipni_r2_prefix_microdados,
      creds,
      partition_cols = c("ano", "mes", "uf")
    )
    ds <- ds |>
      dplyr::filter(
        .data$ano %in% !!as.character(params$api_years),
        .data$uf %in% !!params$target_ufs
      )
    if (length(params$month_vals) < 12) {
      ds <- ds |>
        dplyr::filter(.data$mes %in% !!sprintf("%02d", params$month_vals))
    }
  } else {
    prefix <- if (toupper(params$type) == "CPNI") {
      sipni_r2_prefix_cobertura
    } else {
      sipni_r2_prefix_doses
    }
    # aggregates change layout across years (schema per source file, per
    # the healthbr-data contract) -> union the schemas; costs one footer
    # read per file in the prefix
    ds <- .r2_open_dataset(
      prefix,
      creds,
      partition_cols = c("ano", "uf"),
      unify_schemas = TRUE
    )
    ds <- ds |>
      dplyr::filter(
        .data$ano %in% !!as.character(params$ftp_years),
        .data$uf %in% !!params$target_ufs
      )
  }

  if (backend == "duckdb") {
    if (!.has_duckdb()) {
      cli::cli_abort(c(
        "Package {.pkg duckdb} is required for {.code backend = \"duckdb\"}.",
        "i" = "Install with: {.code install.packages('duckdb')}"
      ))
    }
    ds <- arrow::to_duckdb(ds)
  }
  ds
}


# ============================================================================
# dictionaries (sipni/dicionarios/)
# ============================================================================

#' Mapping between R2 dictionary files and sipni variable names
#' @noRd
sipni_r2_dict_files <- tibble::tibble(
  file = c("imuno", "imunocob", "dose", "fxet", "ano", "mes"),
  variable = c("IMUNO", "IMUNO", "DOSE", "FX_ETARIA", "ANO", "MES"),
  description = c(
    "C\u00f3digo do imunobiol\u00f3gico (doses aplicadas)",
    "C\u00f3digo do imunobiol\u00f3gico (cobertura vacinal)",
    "Tipo de dose",
    "Faixa et\u00e1ria",
    "Ano de refer\u00eancia",
    "M\u00eas"
  )
)


#' Expand a .cnv-style dictionary into a data-code lookup
#'
#' In the .cnv-derived dictionaries, `code` is the sequential category code
#' of the .cnv file and `source_codes` holds the value(s) found in the .dbf
#' DATA files -- possibly several per label, comma-separated and/or as
#' ranges (e.g. "88,45" or "11-31"). This expands each entry into one row
#' per data code, so the result joins directly against sipni_data()
#' columns. Rows without source_codes (e.g. the coverage indicators, whose
#' `code` already is the data value) pass through unchanged.
#'
#' When more than one category claims the same data code, the more
#' SPECIFIC claim wins: codes listed explicitly take precedence over codes
#' that only fall inside a range -- ranges are residual catch-alls by
#' construction (e.g. FX_ETARIA "Idade ignorada" spans "00-99" and must
#' not override the explicit age groups). Ties between equally specific
#' claims resolve to the first entry.
#'
#' @param dict A tibble as returned by `.sipni_r2_dictionary()`.
#' @return A tibble (variable, description, code, label).
#' @noRd
.sipni_expand_dict_lookup <- function(dict) {
  expand_codes <- function(source_codes, code) {
    if (is.na(source_codes)) {
      return(tibble::tibble(code = code, from_range = FALSE))
    }
    parts <- trimws(strsplit(source_codes, ",", fixed = TRUE)[[1]])
    dplyr::bind_rows(lapply(parts, function(p) {
      m <- regmatches(p, regexec("^([0-9]+)-([0-9]+)$", p))[[1]]
      if (length(m) == 3) {
        tibble::tibble(
          code = sprintf(
            paste0("%0", nchar(m[2]), "d"),
            seq(as.integer(m[2]), as.integer(m[3]))
          ),
          from_range = TRUE
        )
      } else {
        tibble::tibble(code = p, from_range = FALSE)
      }
    }))
  }

  rows <- lapply(seq_len(nrow(dict)), function(i) {
    codes <- expand_codes(dict$source_codes[i], dict$code[i])
    tibble::tibble(
      variable = dict$variable[i],
      description = dict$description[i],
      code = codes$code,
      label = dict$label[i],
      from_range = codes$from_range
    )
  })

  dplyr::bind_rows(rows) |>
    dplyr::arrange(.data$from_range) |> # explicit claims first (stable)
    dplyr::distinct(
      .data$variable,
      .data$description,
      .data$code,
      .keep_all = TRUE
    ) |>
    dplyr::arrange(.data$variable, .data$description, .data$code) |>
    dplyr::select("variable", "description", "code", "label")
}


#' Complete and correct the published dictionaries
#'
#' IMUNO.CNV has one line cut short, so the conversion read its data code
#' ("30") as the end of the label; and IMUNOCOB.DBF lacks coverage codes that
#' other official tables explain (`sipni_coverage_labels`).
#' @param dict A tibble as returned by `.sipni_r2_dictionary()`.
#' @return The same tibble, corrected.
#' @noRd
.sipni_fix_dictionary <- function(dict) {
  cut <- dict$variable == "IMUNO" &
    is.na(dict$source_codes) &
    grepl("\\(IGHVZ\\) 30$", dict$label)
  dict$label[cut] <- sub(" 30$", "", dict$label[cut])
  dict$source_codes[cut] <- "30"

  coverage <- sipni_r2_dict_files$description[
    sipni_r2_dict_files$file == "imunocob"
  ]
  known <- dict$code[dict$description == coverage]
  extra <- sipni_coverage_labels[!names(sipni_coverage_labels) %in% known]
  dplyr::bind_rows(
    dict,
    tibble::tibble(
      variable = "IMUNO",
      description = coverage,
      code = names(extra),
      label = unname(extra),
      source_codes = NA_character_
    )
  )
}


#' Read the SI-PNI dictionaries from R2 (with flat local cache)
#'
#' @return A tibble (variable, description, code, label, source_codes).
#' @noRd
.sipni_r2_dictionary <- function(cache = TRUE, cache_dir = NULL, creds = NULL) {
  cache_dir <- .sipni_cache_dir(cache_dir)
  cache_base <- "sipni_r2_dictionary"

  if (isTRUE(cache)) {
    cached <- .cache_read(cache_dir, cache_base)
    if (!is.null(cached)) return(tibble::as_tibble(cached))
  }

  creds <- creds %||% .r2_credentials()
  fs <- .r2_filesystem(creds)

  parts <- lapply(seq_len(nrow(sipni_r2_dict_files)), function(i) {
    row <- sipni_r2_dict_files[i, ]
    path <- paste0(
      creds$bucket,
      "/",
      sipni_r2_prefix_dicionarios,
      "/",
      row$file,
      ".parquet"
    )
    d <- arrow::read_parquet(fs$path(path))
    if (row$file == "imunocob") {
      tibble::tibble(
        variable = row$variable,
        description = row$description,
        code = as.character(d$imuno),
        label = as.character(d$nome),
        source_codes = NA_character_
      )
    } else {
      tibble::tibble(
        variable = row$variable,
        description = row$description,
        code = as.character(d$code),
        label = as.character(d$label),
        source_codes = if ("source_codes" %in% names(d)) {
          as.character(d$source_codes)
        } else {
          NA_character_
        }
      )
    }
  })
  result <- dplyr::bind_rows(parts)

  if (isTRUE(cache)) {
    .cache_write(result, cache_dir, cache_base)
  }
  result
}


# ============================================================================
# exported: sipni_status()
# ============================================================================

#' SI-PNI Data Availability on the R2 Mirror
#'
#' Reads the `manifest.json` provenance files of the healthbr-data R2 mirror
#' and returns, for each published partition, when it was processed, from
#' which Ministry source file, and how many records it holds. Use it to see
#' which years/months are actually available before calling
#' \code{\link{sipni_data}()}, and to audit the provenance of the mirror.
#'
#' @param dataset Character. Which dataset(s) to report:
#'   \code{"microdados"} (individual-level 2020+, monthly partitions),
#'   \code{"doses"} (DPNI aggregates 1994--2019, year x UF partitions),
#'   \code{"cobertura"} (CPNI aggregates 1994--2019). Default: all three.
#' @param cache_dir Character. Cache directory (manifests are cached locally
#'   and revalidated by ETag). Default:
#'   \code{tools::R_user_dir("healthbR", "cache")}.
#'
#' @return A tibble with columns: \code{dataset}, \code{year}, \code{month}
#'   (NA for aggregates), \code{uf} (NA for microdata -- partitions are
#'   monthly and national), \code{records}, \code{processing_timestamp}
#'   (as recorded by the pipeline, no timezone), \code{source_url} (the
#'   Ministry file the partition was derived from).
#'
#' @details
#' The manifests are the mirror's source of truth: they record the source
#' file's URL, size and hash, the processing timestamp, and the SHA-256 of
#' every published Parquet. Data on the mirror are byte-identical to the
#' Ministry's files; see the healthbr-data reproducibility policy for the
#' full audit recipe.
#'
#' @export
#' @family sipni
#'
#' @examplesIf interactive()
#' # everything the mirror currently holds
#' sipni_status()
#'
#' # which 2026 microdata months are published?
#' dplyr::filter(sipni_status("microdados"), year == 2026)
sipni_status <- function(
  dataset = c("microdados", "doses", "cobertura"),
  cache_dir = NULL
) {
  datasets <- match.arg(dataset, several.ok = TRUE)
  cache_dir <- .sipni_cache_dir(cache_dir)

  out <- list()
  unreachable <- character(0)
  for (d in datasets) {
    s <- .sipni_r2_manifest_summary(d, cache_dir)
    if (is.null(s)) {
      unreachable <- c(unreachable, d)
    } else {
      out <- c(out, list(s))
    }
  }

  if (length(unreachable) > 0) {
    cli::cli_warn(c(
      "!" = "Could not read the manifest(s) for {.val {unreachable}}.",
      "i" = "The R2 mirror may be unreachable and no local copy was cached."
    ))
  }
  if (length(out) == 0) {
    return(tibble::tibble(
      dataset = character(0),
      year = integer(0),
      month = integer(0),
      uf = character(0),
      records = numeric(0),
      processing_timestamp = character(0),
      source_url = character(0)
    ))
  }

  dplyr::bind_rows(out)
}
