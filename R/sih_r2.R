# sih_r2.R -- SIH-RD and SIH-SP access via the healthbr-data R2 mirror
#
# The healthbr-data project redistributes the SIH "AIH reduzida" (RD) and
# professional-services (SP) files exactly as published by the Ministry of
# Health, as hive-partitioned Parquet:
#   sih/rd/   ano=YYYY/mes=MM/uf=XX/part-0.parquet   (1992-present)
#   sih/sp/   ano=YYYY/mes=MM/uf=XX/part-0.parquet   (1997-present)
# The rejected-AIH files (RJ) are not on the mirror.
# `ano`/`mes` is the BILLING COMPETENCE (competencia) of the AIH -- the same
# unit as the FTP file RD{UF}{yy}{mm}.dbc -- not the admission date. Every
# column is a string, exactly as read from the .dbc; each Parquet carries a
# `healthbr` provenance record in its footer and the dataset has a
# manifest.json (one entry per partition, keyed "YYYY-MM-UF") with the source
# URL, MD5 and size of the .dbc, the processing timestamp and the Parquet
# SHA-256. See the consumer contract in the healthbr-data repository.
#
# Output is shaped exactly like the FTP path (`year`, `month`, `uf_source` +
# the raw columns, all character) and shares the FTP path's local
# partitioned cache ("sih_data"): the content is identical by construction,
# only the transport differs.
# ============================================================================

#' R2 prefix and manifest path of a SIH file type on the mirror
#' @noRd
.sih_r2_prefix <- function(type = "RD") {
  stringr::str_c("sih/", tolower(type))
}

#' @noRd
.sih_r2_manifest_path <- function(type = "RD") {
  stringr::str_c(.sih_r2_prefix(type), "/manifest.json")
}


# ============================================================================
# manifest summary + provenance
# ============================================================================

#' Column names of the SIH-RD manifest summary (and of sih_status())
#' @noRd
sih_r2_status_cols <- c(
  "dataset",
  "year",
  "month",
  "uf",
  "records",
  "processing_timestamp",
  "source_url",
  "source_hash_md5",
  "source_size_bytes",
  "parquet_path",
  "parquet_sha256",
  "parquet_size_bytes",
  "pipeline_version",
  "git_commit"
)

#' Summarise the SIH-RD manifest as one row per partition
#'
#' Each manifest entry describes one DATASUS file (source_*), the Parquet it
#' became (`output_files`, always one file per partition: path, sha256,
#' size, record_count) and the healthbr-data pipeline that wrote it
#' (`pipeline_version`, `git_commit`). `output_files` arrives as a one-row
#' data.frame when the manifest is parsed with `simplifyVector = TRUE` and
#' as a list of lists otherwise; both shapes are read.
#'
#' @return A tibble with the columns in `sih_r2_status_cols`, sorted by year,
#'   month and uf, with the manifest's `last_updated` and `manifest_version`
#'   as attributes of the same names -- or NULL when the manifest is
#'   unreachable and not cached. Never errors.
#' @noRd
.sih_r2_manifest_summary <- function(cache_dir, type = "RD") {
  manifest_path <- .sih_r2_manifest_path(type)
  manifest <- .r2_manifest(manifest_path, cache_dir)
  if (is.null(manifest) || is.null(manifest$partitions)) {
    return(NULL)
  }

  # Session memo keyed on the manifest's own identity: building the summary
  # walks 11k+ partitions and cost ~4.6 s per call (measured 2026-09-05 with
  # 11,157 partitions), which every sih_data(source = "r2") call was paying
  # even with a warm cache. The parsed manifest is already memoised by
  # .r2_manifest(); the summary derived from it is memoised the same way.
  stamp <- rlang::hash(manifest)
  memo_key <- paste0("summary:", manifest_path)
  memo <- .r2_env[[memo_key]]
  if (!is.null(memo) && identical(memo$stamp, stamp)) {
    return(memo$summary)
  }

  parts <- manifest$partitions
  keys <- names(parts)

  scalar_chr <- function(v) {
    if (is.null(v) || length(v) == 0) NA_character_ else as.character(v[[1]])
  }
  scalar_num <- function(v) {
    if (is.null(v) || length(v) == 0) NA_real_ else as.numeric(v[[1]])
  }
  get_chr <- function(field) {
    vapply(
      parts,
      function(p) scalar_chr(p[[field]]),
      character(1),
      USE.NAMES = FALSE
    )
  }
  get_num <- function(field) {
    vapply(
      parts,
      function(p) scalar_num(p[[field]]),
      numeric(1),
      USE.NAMES = FALSE
    )
  }
  # first output file of a partition, whatever shape the parser gave it --
  # computed ONCE per partition (as.list() on a one-row data frame is what
  # made the three per-field passes slow)
  first_output <- function(p) {
    of <- p[["output_files"]]
    if (is.null(of) || length(of) == 0) {
      return(NULL)
    }
    if (is.data.frame(of)) {
      if (nrow(of) == 0) NULL else as.list(of[1, , drop = FALSE])
    } else {
      of[[1]]
    }
  }
  outputs <- lapply(parts, first_output)
  get_output_chr <- function(field) {
    vapply(
      outputs,
      function(o) scalar_chr(o[[field]]),
      character(1),
      USE.NAMES = FALSE
    )
  }
  get_output_num <- function(field) {
    vapply(
      outputs,
      function(o) scalar_num(o[[field]]),
      numeric(1),
      USE.NAMES = FALSE
    )
  }

  summ <- tibble::tibble(
    dataset = stringr::str_c("sih_", tolower(type)),
    year = as.integer(substr(keys, 1, 4)),
    month = as.integer(substr(keys, 6, 7)),
    uf = substr(keys, 9, 10),
    records = get_num("total_records"),
    processing_timestamp = get_chr("processing_timestamp"),
    source_url = get_chr("source_url"),
    source_hash_md5 = get_chr("source_hash_md5"),
    source_size_bytes = get_num("source_size_bytes"),
    parquet_path = get_output_chr("path"),
    parquet_sha256 = get_output_chr("sha256"),
    parquet_size_bytes = get_output_num("size_bytes"),
    pipeline_version = get_chr("pipeline_version"),
    git_commit = get_chr("git_commit")
  )
  summ <- summ[order(summ$year, summ$month, summ$uf), ]
  attr(summ, "last_updated") <- scalar_chr(manifest$last_updated)
  attr(summ, "manifest_version") <- scalar_chr(manifest$manifest_version)
  .r2_env[[memo_key]] <- list(stamp = stamp, summary = summ)
  summ
}


#' Provenance rows for the partitions a sih_data() call touched
#' @return A tibble or NULL (never errors).
#' @noRd
.sih_r2_provenance <- function(years, months, ufs, cache_dir, type = "RD") {
  tryCatch(
    {
      s <- .sih_r2_manifest_summary(cache_dir, type)
      if (is.null(s)) {
        return(NULL)
      }
      out <- s[
        s$year %in%
          as.integer(years) &
          s$month %in% as.integer(months) &
          s$uf %in% ufs,
      ]
      if (nrow(out) == 0) NULL else out
    },
    error = function(e) NULL
  )
}


# ============================================================================
# eager fetch (sih/rd/ano=YYYY/mes=MM/uf=XX/)
# ============================================================================

#' Shape one R2 read like the FTP path: year/month/uf_source in front
#' @noRd
.sih_r2_shape <- function(df, year, month) {
  df$year <- as.integer(year)
  df$month <- as.integer(month)
  df$uf_source <- as.character(df$uf)
  df$mes <- NULL
  df$uf <- NULL
  .sipni_front_cols(df, c("year", "month", "uf_source"))
}


#' Fetch SIH-RD microdata from R2 for a year x month x UF grid
#'
#' Serves whatever the local partitioned cache already has, then reads the
#' missing combinations from R2 -- one arrow dataset per year (the bucket
#' layout), one collect per month with a pushdown filter on `uf`. Failed
#' combinations are labelled like the FTP path ("AC 2023/01") so the caller
#' can report them uniformly.
#'
#' @return list(results = list of tibbles, failed_labels = character).
#' @noRd
.sih_r2_fetch <- function(
  years,
  months,
  ufs,
  cache,
  cache_dir,
  creds,
  type = "RD"
) {
  cache_dir <- .sih_cache_dir(cache_dir)
  dataset_name <- .sih_dataset_name(type)
  results <- list()
  failed <- character(0)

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
    # a partition written while its competence was open is stale
    if (nrow(combos) > 0) {
      keep <- vapply(
        seq_len(nrow(combos)),
        function(i) {
          .sih_cache_servable(
            cache_dir,
            dataset_name,
            combos$uf_source[i],
            combos$year[i],
            combos$month[i]
          )
        },
        logical(1)
      )
      combos <- combos[keep, , drop = FALSE]
    }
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
        # trim to the servable combinations, not to the whole request: the
        # per-column filter above also matches stale (marked) partitions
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

  label <- function(uf, y, m) paste(uf, paste0(y, "/", sprintf("%02d", m)))

  # 2. read missing combos from R2, one arrow dataset per year
  for (y in sort(unique(todo$year))) {
    todo_y <- todo[todo$year == y, ]
    ds <- tryCatch(
      .r2_open_dataset(
        paste0(.sih_r2_prefix(type), "/ano=", y),
        creds,
        partition_cols = c("mes", "uf")
      ),
      error = function(e) NULL
    )
    if (is.null(ds)) {
      failed <- c(failed, label(todo_y$uf_source, y, todo_y$month))
      next
    }

    for (m in sort(unique(todo_y$month))) {
      need_ufs <- todo_y$uf_source[todo_y$month == m]
      mes_chr <- sprintf("%02d", m)
      cli::cli_inform(c(
        "i" = "Reading SIH-{type} data from R2: {y}/{mes_chr} ({length(need_ufs)} UF(s))..."
      ))
      df <- tryCatch(
        {
          ds |>
            dplyr::filter(.data$mes == !!mes_chr, .data$uf %in% !!need_ufs) |>
            dplyr::collect()
        },
        error = function(e) NULL
      )

      got_ufs <- if (is.null(df) || nrow(df) == 0) {
        character(0)
      } else {
        unique(df$uf)
      }
      missing_ufs <- setdiff(need_ufs, got_ufs)
      if (length(missing_ufs) > 0) {
        failed <- c(failed, label(missing_ufs, y, m))
      }
      if (length(got_ufs) == 0) {
        next
      }

      df <- .sih_r2_shape(df, y, m)
      if (isTRUE(cache)) {
        .cache_append_partitioned(
          df,
          cache_dir,
          dataset_name,
          c("uf_source", "year", "month")
        )
        .sih_cache_mark(cache_dir, dataset_name, got_ufs, y, m)
      }
      results <- c(results, list(df))
    }
  }

  list(results = results, failed_labels = failed)
}


# ============================================================================
# lazy access (remote dataset, nothing downloaded)
# ============================================================================

#' Lazy SIH-RD dataset over the R2 mirror
#'
#' The bucket spans 14 historical schemas (35 to 113 columns), so the whole
#' prefix cannot be opened with an inferred schema: the first file arrow
#' meets is from 1992. Instead the schema is taken from the newest requested
#' year and imposed on each requested year, opened under its own `ano=`
#' prefix (partitioned by `mes`/`uf`, with `ano` added as a constant) and
#' unioned. Only the requested years are listed: listing the whole prefix
#' (11,184 objects, one per UF-month since 1992) took 12.7 s against 1.1 s
#' for one year (measured 2026-10-14).
#'
#' @return An arrow Dataset (or duckdb tbl) with `year`, `month`, `uf_source`
#'   in front of the raw columns, or NULL if the mirror cannot be opened.
#' @noRd
.sih_r2_lazy <- function(years, months, ufs, backend, creds, type = "RD") {
  years <- sort(as.integer(years))
  prefix <- .sih_r2_prefix(type)
  newest <- .r2_open_dataset(
    paste0(prefix, "/ano=", max(years)),
    creds,
    partition_cols = c("mes", "uf")
  )
  sch <- newest$schema

  # partitions are pruned inside each year: a filter written after the
  # union is not pushed into the scans (two years of RR read every file of
  # both years, 92 s)
  per_year <- lapply(years, function(y) {
    # the newest year was already listed to take the schema
    yd <- if (y == max(years)) {
      newest
    } else {
      .r2_open_dataset(
        paste0(prefix, "/ano=", y),
        creds,
        partition_cols = c("mes", "uf"),
        schema = sch
      )
    }
    yd <- yd |> dplyr::filter(.data$uf %in% !!ufs)
    if (length(months) < 12) {
      yd <- yd |> dplyr::filter(.data$mes %in% !!sprintf("%02d", months))
    }
    yd |> dplyr::mutate(ano = !!as.character(y))
  })
  ds <- Reduce(dplyr::union_all, per_year)
  raw_cols <- setdiff(names(newest$schema), c("mes", "uf"))
  ds <- ds |>
    dplyr::mutate(
      year = as.integer(.data$ano),
      month = as.integer(.data$mes),
      uf_source = .data$uf
    ) |>
    dplyr::select(dplyr::all_of(c("year", "month", "uf_source", raw_cols)))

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
# status (exported)
# ============================================================================

#' Status of the SIH datasets on the healthbr-data R2 mirror
#'
#' Reads the mirror's `manifest.json` (revalidated by ETag, cached locally)
#' and returns one row per published partition (billing competence x state
#' of the hospital): the DATASUS source file it came from (URL, MD5, size),
#' the Parquet it became (path in the bucket, SHA-256, size, record count),
#' when it was processed and by which version of the healthbr-data pipeline.
#' This is what [sih_data()] reads by default; use it to see which
#' competences are published, to detect a re-issued file (the MD5 changes)
#' and to record the exact files behind a derived product.
#'
#' @param cache_dir Character. Cache directory for the local copy of the
#'   manifest. Default: the SIH module cache.
#' @param type Character. \code{"RD"} (default) or \code{"SP"}. The
#'   rejected-AIH files (\code{"RJ"}) are not on the mirror.
#'
#' @return A tibble with one row per partition and columns `dataset`, `year`,
#'   `month`, `uf`, `records`, `processing_timestamp` (UTC),
#'   `source_url`, `source_hash_md5`, `source_size_bytes` (the DATASUS
#'   `.dbc`), `parquet_path`, `parquet_sha256`, `parquet_size_bytes` (the
#'   mirror's Parquet), `pipeline_version` and `git_commit` (the healthbr-data
#'   pipeline that wrote it). The manifest's `last_updated` timestamp and
#'   `manifest_version` come along as attributes of the same names
#'   (`attr(st, "last_updated")`). Empty (with a warning) if the manifest
#'   cannot be read and no local copy exists.
#'
#' @export
#' @family sih
#'
#' @examplesIf interactive()
#' st <- sih_status()
#' # competences published for Roraima in 2024
#' st[st$uf == "RR" & st$year == 2024, ]
#' # when the mirror's manifest was last updated
#' attr(st, "last_updated")
#' # professional-services files
#' sih_status(type = "SP")
sih_status <- function(cache_dir = NULL, type = "RD") {
  type <- .sih_validate_type(type)
  if (!isTRUE(sih_types[[type]]$r2)) {
    cli::cli_abort(c(
      "{type} files are not on the healthbr-data mirror.",
      "i" = "{.fun sih_data} reads them from the DATASUS FTP."
    ))
  }
  cache_dir <- .sih_cache_dir(cache_dir)
  s <- .sih_r2_manifest_summary(cache_dir, type)
  if (is.null(s)) {
    cli::cli_warn(c(
      "!" = "Could not read the SIH-{type} manifest from the healthbr-data mirror.",
      "i" = "The R2 mirror may be unreachable and no local copy was cached."
    ))
    return(tibble::tibble(
      dataset = character(0),
      year = integer(0),
      month = integer(0),
      uf = character(0),
      records = numeric(0),
      processing_timestamp = character(0),
      source_url = character(0),
      source_hash_md5 = character(0),
      source_size_bytes = numeric(0),
      parquet_path = character(0),
      parquet_sha256 = character(0),
      parquet_size_bytes = numeric(0),
      pipeline_version = character(0),
      git_commit = character(0)
    ))
  }
  s
}
