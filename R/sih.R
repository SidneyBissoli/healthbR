# sih functions for healthbR package
# functions to access hospital admission microdata from the SIH (Sistema de
# Informacoes Hospitalares) via DATASUS FTP

# ============================================================================
# internal validation functions
# ============================================================================

#' Validate SIH year parameter
#' @noRd
.sih_validate_year <- function(year, status = "all", type = "RD") {
  .validate_year(
    year,
    sih_years(status = status, type = type),
    years_fn_hint = stringr::str_c(
      "sih_years(status = 'all', type = '",
      type,
      "')"
    )
  )
}

#' Validate SIH file type ("RD", "SP" or "RJ", case-insensitive)
#' @noRd
.sih_validate_type <- function(type, call = rlang::caller_env()) {
  if (!is.character(type) || length(type) != 1 || is.na(type)) {
    cli::cli_abort(
      "{.arg type} must be one of {.val {names(sih_types)}}.",
      call = call
    )
  }
  type <- toupper(type)
  if (!type %in% names(sih_types)) {
    cli::cli_abort(
      c(
        "Unknown SIH file type {.val {type}}.",
        "i" = "Use one of {.val {names(sih_types)}}."
      ),
      call = call
    )
  }
  type
}

#' Name of the local partitioned dataset of a SIH file type
#'
#' RD keeps the name it had before other types existed, so caches written
#' by earlier versions stay valid.
#' @noRd
.sih_dataset_name <- function(type = "RD") {
  if (identical(type, "RD")) {
    "sih_data"
  } else {
    stringr::str_c("sih_", tolower(type), "_data")
  }
}

#' Variables metadata of a SIH file type
#' @noRd
.sih_type_metadata <- function(type = "RD") {
  switch(
    type,
    RD = sih_variables_metadata,
    SP = sih_sp_variables_metadata,
    RJ = dplyr::bind_rows(
      sih_variables_metadata[sih_variables_metadata$variable != "DIAGSEC1", ],
      sih_rj_extra_metadata
    )
  )
}

#' Column holding the principal diagnosis in a SIH file type
#' @noRd
.sih_diag_col <- function(type = "RD") {
  if (identical(type, "SP")) "SP_CIDPRI" else "DIAG_PRINC"
}

#' Validate SIH UF parameter
#' @noRd
.sih_validate_uf <- function(uf) {
  .validate_uf(uf, sih_uf_list)
}


#' Validate SIH vars parameter (warning only)
#' @noRd
.sih_validate_vars <- function(vars, type = "RD") {
  known_vars <- .sih_type_metadata(type)$variable
  invalid <- vars[!vars %in% known_vars]

  if (length(invalid) > 0) {
    cli::cli_warn(c(
      "Variable(s) {.val {invalid}} not in known SIH variables.",
      "i" = "Use {.code sih_variables()} to see available variables.",
      "i" = "Proceeding anyway (variables will be dropped if not found)."
    ))
  }
}


# ============================================================================
# internal helper functions
# ============================================================================

#' Build FTP URL for SIH .dbc file
#' @noRd
.sih_build_ftp_url <- function(year, month, uf, type = "RD") {
  ftp_first <- sih_types[[type]]$ftp_first
  if (year < ftp_first) {
    cli::cli_abort(c(
      "Year {.val {year}} is not supported by the DATASUS FTP fallback for {type} files (it starts in {ftp_first}).",
      "i" = "Earlier {type} years are served by the healthbr-data mirror: use {.code source = \"r2\"}."
    ))
  }

  yy <- sprintf("%02d", year %% 100)
  mm <- sprintf("%02d", month)
  folder <- if (year >= 2008L) "200801_" else "199201_200712"

  stringr::str_c(
    "ftp://ftp.datasus.gov.br/dissemin/publicos/SIHSUS/",
    folder,
    "/Dados/",
    type,
    uf,
    yy,
    mm,
    ".dbc"
  )
}


#' Get/create SIH cache directory
#' @noRd
.sih_cache_dir <- function(cache_dir = NULL) {
  .module_cache_dir("sih", cache_dir)
}


# DATASUS rewrites every RD file once a month for about 13 months after its
# competence: measured on the FTP listing of 2026-12-14, competence 2023-01
# was last rewritten in 2024-02, 2024-12 in 2026-01 and 2025-10 in 2026-11.
# A rewrite adds late AIHs and revises values (AM 2026-09: 19,722 rows on
# 2026-12-01, 21,983 after the rewrite of 2026-12-12). One month of margin.
sih_open_months <- 14L

#' Is a SIH competence still being rewritten by DATASUS?
#'
#' @param year,month Integer competence.
#' @param today Date used as "now" (injectable for tests).
#' @return Logical, vectorised over `year` and `month`.
#' @noRd
.sih_competence_open <- function(year, month, today = Sys.Date()) {
  now <- as.integer(format(today, "%Y")) * 12L + as.integer(format(today, "%m"))
  competence <- as.integer(year) * 12L + as.integer(month)
  now - competence <= sih_open_months
}

#' Partition keys of one SIH file in the cache (order of the partitioning)
#' @noRd
.sih_cache_keys <- function(uf, year, month) {
  list(uf_source = uf, year = as.integer(year), month = as.integer(month))
}

#' Can a cached SIH partition be served?
#'
#' A partition written while its competence was open carries the
#' `.preliminary` marker and is never served: it is read again from the
#' source, and the copy written once the competence closes is unmarked.
#' @noRd
.sih_cache_servable <- function(cache_dir, dataset_name, uf, year, month) {
  !.cache_is_preliminary(
    cache_dir,
    dataset_name,
    .sih_cache_keys(uf, year, month)
  )
}

#' Mark the cached partitions of the given files as open or closed
#' @noRd
.sih_cache_mark <- function(cache_dir, dataset_name, ufs, year, month) {
  open <- .sih_competence_open(year, month)
  for (uf in ufs) {
    .cache_mark_preliminary(
      cache_dir,
      dataset_name,
      .sih_cache_keys(uf, year, month),
      open
    )
  }
  invisible(NULL)
}


#' Download and read a SIH .dbc file for one UF/year/month
#'
#' Returns a tibble with `year`, `month`, and `uf_source` columns already added.
#' Uses partitioned cache (Hive-style) when arrow is available, with
#' flat cache as migration fallback.
#'
#' @noRd
.sih_download_and_read <- function(
  year,
  month,
  uf,
  cache = TRUE,
  cache_dir = NULL,
  type = "RD"
) {
  cache_dir <- .sih_cache_dir(cache_dir)
  dataset_name <- .sih_dataset_name(type)
  target_year <- as.integer(year)
  target_month <- as.integer(month)
  target_uf <- uf

  # 1. check partitioned cache first (preferred path); a partition written
  # while its competence was open is stale, so it is downloaded again
  if (
    isTRUE(cache) &&
      .has_arrow() &&
      .has_partitioned_cache(cache_dir, dataset_name) &&
      .sih_cache_servable(
        cache_dir,
        dataset_name,
        target_uf,
        target_year,
        target_month
      )
  ) {
    cached <- .cache_read_partition(
      cache_dir,
      dataset_name,
      list(uf_source = target_uf, year = target_year, month = target_month)
    )
    if (!is.null(cached)) return(cached)
  }

  # 2. download from FTP
  url <- .sih_build_ftp_url(year, month, uf, type)
  temp_dbc <- tempfile(fileext = ".dbc")
  on.exit(if (file.exists(temp_dbc)) file.remove(temp_dbc), add = TRUE)

  cli::cli_inform(c(
    "i" = "Downloading SIH-{type} data: {uf} {year}/{sprintf('%02d', month)}..."
  ))

  .datasus_download(url, temp_dbc)

  # check file size
  if (file.size(temp_dbc) < 100) {
    cli::cli_abort(c(
      "Downloaded file appears corrupted (too small).",
      "x" = "File size: {file.size(temp_dbc)} bytes",
      "i" = "The DATASUS FTP may be experiencing issues. Try again later."
    ))
  }

  # read .dbc
  data <- .read_dbc(temp_dbc)

  # add partition columns
  data$year <- target_year
  data$month <- target_month
  data$uf_source <- target_uf
  cols <- names(data)
  data <- data[, c(
    "year",
    "month",
    "uf_source",
    setdiff(cols, c("year", "month", "uf_source"))
  )]

  # 4. write to partitioned cache
  if (isTRUE(cache)) {
    .cache_append_partitioned(
      data,
      cache_dir,
      dataset_name,
      c("uf_source", "year", "month")
    )
    .sih_cache_mark(
      cache_dir,
      dataset_name,
      target_uf,
      target_year,
      target_month
    )
  }

  data
}


# ============================================================================
# exported functions
# ============================================================================

#' List Available SIH Years
#'
#' Returns an integer vector with years for which hospital admission microdata
#' are available. Since 0.4.0.9000 the range starts in 1992: years before 2008
#' exist only on the healthbr-data R2 mirror (the DATASUS FTP fallback starts
#' in 2008) and have no \code{RACA_COR} column (race/color was added to the
#' AIH layout in 2008). SP files start in 1997 and RJ files in 2006.
#'
#' @param status Character. Filter by data status. One of:
#'   \itemize{
#'     \item \code{"final"}: Definitive data only (default).
#'     \item \code{"preliminary"}: Preliminary data only.
#'     \item \code{"all"}: All available data (definitive + preliminary).
#'   }
#' @param type Character. File type: \code{"RD"} (default), \code{"SP"} or
#'   \code{"RJ"}. See [sih_data()].
#'
#' @return An integer vector of available years.
#'
#' @export
#' @family sih
#'
#' @examples
#' sih_years()
#' sih_years(status = "all")
#' sih_years(status = "all", type = "RJ")
sih_years <- function(status = "final", type = "RD") {
  status <- match.arg(status, c("final", "preliminary", "all"))
  type <- .sih_validate_type(type)

  years <- switch(
    status,
    "final" = sih_available_years$final,
    "preliminary" = sih_available_years$preliminary,
    "all" = sort(c(sih_available_years$final, sih_available_years$preliminary))
  )
  years[years >= sih_types[[type]]$first]
}


#' SIH Module Information
#'
#' Displays information about the Hospital Information System (SIH),
#' including data sources, available years, and usage guidance.
#'
#' @return A list with module information (invisibly).
#'
#' @export
#' @family sih
#'
#' @examples
#' sih_info()
sih_info <- function() {
  final_range <- range(sih_available_years$final)
  prelim_range <- sih_available_years$preliminary

  cli::cli_h1("SIH \u2014 Sistema de Informa\u00e7\u00f5es Hospitalares")

  cli::cli_text("")
  cli::cli_text("Fonte:          Minist\u00e9rio da Sa\u00fade / DATASUS")
  cli::cli_text(
    "Acesso:         Espelho R2 healthbr-data (padr\u00e3o) com fallback FTP DATASUS"
  )
  cli::cli_text(
    "Documento base: Autoriza\u00e7\u00e3o de Interna\u00e7\u00e3o Hospitalar (AIH)"
  )
  cli::cli_text("Granularidade:  Mensal (um arquivo por UF/m\u00eas)")

  cli::cli_h2("Dados dispon\u00edveis")
  cli::cli_bullets(c(
    "*" = "{.fun sih_data}: Microdados de interna\u00e7\u00f5es hospitalares",
    " " = "  Anos definitivos:   {final_range[1]}\u2013{final_range[2]}",
    " " = "  Anos preliminares:  {prelim_range}",
    "*" = "{.fun sih_variables}: Lista de vari\u00e1veis dispon\u00edveis",
    "*" = "{.fun sih_dictionary}: Dicion\u00e1rio completo com categorias"
  ))

  cli::cli_h2("Vari\u00e1veis-chave")
  cli::cli_text("  DIAG_PRINC  Diagn\u00f3stico principal (CID-10)")
  cli::cli_text("  DT_INTER    Data de interna\u00e7\u00e3o")
  cli::cli_text("  MUNIC_RES   Munic\u00edpio de resid\u00eancia (IBGE)")
  cli::cli_text("  SEXO        Sexo (0=Ign, 1=Masc, 3=Fem)")
  cli::cli_text("  MORTE       \u00d3bito hospitalar (0=N\u00e3o, 1=Sim)")
  cli::cli_text("  VAL_TOT     Valor total da AIH")

  cli::cli_h2("Fontes de dados")
  cli::cli_bullets(c(
    "*" = "R2 healthbr-data (padr\u00e3o): Parquet id\u00eantico ao .dbc do FTP, 1992\u2013presente, com proveni\u00eancia (URL, MD5 e data de download do arquivo de origem)",
    "*" = "FTP DATASUS (fallback): arquivos RD{{UF}}{{aa}}{{mm}}.dbc, 2008\u2013presente",
    " " = "  RACA_COR (ra\u00e7a/cor) s\u00f3 existe no leiaute da AIH a partir de 2008.",
    " " = "  Use {.arg source} em {.fun sih_data} para fixar uma fonte."
  ))

  cli::cli_h2("Tipos de arquivo ({.arg type} em {.fun sih_data})")
  cli::cli_bullets(c(
    "*" = "RD (padr\u00e3o): AIH aprovadas, uma linha por AIH, 1992\u2013presente",
    "*" = "SP: servi\u00e7os profissionais, uma linha por ato da AIH, 1997\u2013presente (espelho + FTP)",
    "*" = "RJ: AIH rejeitadas, leiaute do RD + campos ST_*, 2006\u2013presente (s\u00f3 FTP)"
  ))

  cli::cli_text("")
  cli::cli_alert_info(
    "Dados mensais: use {.arg month} em {.fun sih_data} para selecionar meses."
  )
  cli::cli_alert_info(
    "{.fun sih_status} lista as compet\u00eancias publicadas no espelho, com hash e data de cada arquivo."
  )

  invisible(list(
    name = "SIH - Sistema de Informa\u00e7\u00f5es Hospitalares",
    source = "healthbr-data R2 (Parquet) + DATASUS FTP",
    final_years = sih_available_years$final,
    preliminary_years = sih_available_years$preliminary,
    n_variables = nrow(sih_variables_metadata),
    url_r2 = "https://github.com/SidneyBissoli/healthbr-data",
    url_ftp = "ftp://ftp.datasus.gov.br/dissemin/publicos/SIHSUS/",
    url = "ftp://ftp.datasus.gov.br/dissemin/publicos/SIHSUS/"
  ))
}


#' List SIH Variables
#'
#' Returns a tibble with available variables in the SIH microdata,
#' including descriptions and value types.
#'
#' @param year Integer. If provided, returns variables available for that
#'   specific year (reserved for future use). Default: NULL.
#' @param search Character. Optional search term to filter variables by
#'   name or description. Case-insensitive.
#' @param type Character. File type: \code{"RD"} (default), \code{"SP"} or
#'   \code{"RJ"}. SP lists all 36 columns of the professional-services file;
#'   RJ lists the RD variables the rejected-AIH file carries plus its three
#'   \code{ST_*} columns.
#'
#' @return A tibble with columns: variable, description, type, section.
#'
#' @export
#' @family sih
#'
#' @examples
#' sih_variables()
#' sih_variables(search = "diag")
#' sih_variables(search = "valor")
#' sih_variables(type = "SP")
sih_variables <- function(year = NULL, search = NULL, type = "RD") {
  type <- .sih_validate_type(type)
  result <- .sih_type_metadata(type)

  result <- .search_metadata(result, search, c("variable", "description"))

  result
}


#' SIH Data Dictionary
#'
#' Returns a tibble with the complete data dictionary for the SIH,
#' including variable descriptions and category labels.
#'
#' @param variable Character. If provided, returns dictionary for a specific
#'   variable only. Default: NULL (returns all variables).
#' @param type Character. File type: \code{"RD"} (default), \code{"SP"} or
#'   \code{"RJ"}. RJ shares the RD codes; SP has its own (\code{IN_TP_VAL},
#'   \code{SP_U_AIH}).
#'
#' @return A tibble with columns: variable, description, code, label.
#'
#' @export
#' @family sih
#'
#' @examples
#' sih_dictionary()
#' sih_dictionary("SEXO")
#' sih_dictionary("CAR_INT")
#' sih_dictionary(type = "SP")
sih_dictionary <- function(variable = NULL, type = "RD") {
  type <- .sih_validate_type(type)
  result <- if (type == "SP") sih_sp_dictionary_data else sih_dictionary_data

  if (!is.null(variable)) {
    variable <- toupper(variable)
    result <- result[result$variable %in% variable, ]

    if (nrow(result) == 0) {
      cli::cli_warn(c(
        "Variable {.val {variable}} not found in SIH dictionary.",
        "i" = "Use {.code sih_dictionary()} to see all available variables."
      ))
    }
  }

  result
}


#' @param combinations Optional data frame with columns `year`, `month` and
#'   `uf`: the exact files to read, used when only part of a request is
#'   missing (the mirror lacked some files). Default: every combination of
#'   `year`, `month` and `target_ufs`.
#' @noRd
.sih_download_loop <- function(
  year = NULL,
  month = NULL,
  target_ufs = NULL,
  cache,
  cache_dir,
  combinations = NULL,
  type = "RD"
) {
  if (is.null(combinations)) {
    combinations <- expand.grid(
      year = year,
      month = month,
      uf = target_ufs,
      stringsAsFactors = FALSE
    )
  }

  n_combos <- nrow(combinations)
  if (n_combos > 1) {
    cli::cli_inform(c(
      "i" = "Downloading {n_combos} file(s) ({length(unique(combinations$uf))} UF(s) x {length(unique(combinations$year))} year(s) x {length(unique(combinations$month))} month(s))..."
    ))
  }

  labels <- paste(
    combinations$uf,
    paste0(combinations$year, "/", sprintf("%02d", combinations$month))
  )

  results <- .map_parallel(
    seq_len(n_combos),
    .delay = 0.5,
    .progress = "Downloading",
    function(i) {
      yr <- combinations$year[i]
      mo <- combinations$month[i]
      st <- combinations$uf[i]

      tryCatch(
        {
          .sih_download_and_read(
            yr,
            mo,
            st,
            cache = cache,
            cache_dir = cache_dir,
            type = type
          )
        },
        error = function(e) {
          NULL
        }
      )
    }
  )

  succeeded <- !vapply(results, is.null, logical(1))
  failed_labels <- labels[!succeeded]
  results <- results[succeeded]

  if (length(results) == 0) {
    cli::cli_abort(
      "No data could be downloaded for the requested year(s)/month(s)/UF(s)."
    )
  }

  list(data = dplyr::bind_rows(results), failed_labels = failed_labels)
}


#' Labels of SIH files ("AC 2023/01") from a combinations data frame
#' @noRd
.sih_combo_labels <- function(combos) {
  if (nrow(combos) == 0) {
    return(character(0))
  }
  paste(combos$uf, paste0(combos$year, "/", sprintf("%02d", combos$month)))
}

#' Combinations data frame from SIH file labels ("AC 2023/01")
#' @noRd
.sih_labels_to_combos <- function(labels) {
  ym <- sub("^\\S+ ", "", labels)
  data.frame(
    year = as.integer(substr(ym, 1, 4)),
    month = as.integer(substr(ym, 6, 7)),
    uf = sub(" .*$", "", labels),
    stringsAsFactors = FALSE
  )
}

#' Which files can a source serve?
#'
#' The FTP fallback reads RD and SP from 2008 on and RJ from 2006 on; the
#' mirror carries RD (1992-) and SP (1997-) and no RJ. See `sih_types`.
#' @noRd
.sih_source_reaches <- function(source, combos, type = "RD") {
  spec <- sih_types[[type]]
  if (identical(source, "datasus")) {
    combos$year >= spec$ftp_first
  } else {
    rep(isTRUE(spec$r2), nrow(combos))
  }
}

#' Fetch SIH data through the source priority chain
#'
#' Tries each source in order ("r2" = healthbr-data mirror, "datasus" = FTP).
#' Each source is asked only for the files the previous ones did not serve,
#' so a file missing from the mirror is read from the FTP instead of being
#' dropped from the result.
#'
#' @return list(data = tibble, failed_labels = character (files no source
#'   served), source = character vector of the sources that served rows, in
#'   order).
#' @noRd
.sih_fetch <- function(
  sources,
  year,
  month,
  target_ufs,
  cache,
  cache_dir,
  creds,
  type = "RD"
) {
  todo <- expand.grid(
    year = as.integer(year),
    month = as.integer(month),
    uf = target_ufs,
    stringsAsFactors = FALSE
  )
  served <- list()
  used <- character(0)

  for (i in seq_along(sources)) {
    s <- sources[i]
    reach <- .sih_source_reaches(s, todo, type)
    if (!any(reach)) {
      next
    }
    ask <- todo[reach, , drop = FALSE]
    res <- tryCatch(
      {
        if (s == "r2") {
          r <- .sih_r2_fetch(
            unique(ask$year),
            unique(ask$month),
            unique(ask$uf),
            cache,
            cache_dir,
            creds,
            type = type
          )
          list(
            data = dplyr::bind_rows(r$results),
            failed_labels = r$failed_labels
          )
        } else {
          .sih_download_loop(
            cache = cache,
            cache_dir = cache_dir,
            combinations = ask,
            type = type
          )
        }
      },
      error = function(e) {
        cli::cli_warn("Source {.val {s}} failed: {conditionMessage(e)}")
        NULL
      }
    )

    # keep only what was asked: a source asked for a grid may return more
    asked <- .sih_combo_labels(ask)
    got_rows <- !is.null(res) && nrow(res$data) > 0
    if (got_rows) {
      d <- res$data
      d <- d[
        .sih_combo_labels(data.frame(
          year = d$year,
          month = d$month,
          uf = d$uf_source
        )) %in%
          asked,
        ,
        drop = FALSE
      ]
      if (nrow(d) > 0) {
        served <- c(served, list(d))
        used <- c(used, s)
      }
    }
    missing <- if (is.null(res)) {
      ask
    } else {
      .sih_labels_to_combos(intersect(res$failed_labels, asked))
    }
    todo <- rbind(todo[!reach, , drop = FALSE], missing)
    if (nrow(todo) == 0 || i == length(sources)) {
      next
    }

    nxt <- sources[i + 1]
    n_next <- sum(.sih_source_reaches(nxt, todo, type))
    if (n_next == 0) {
      next
    }
    if (got_rows) {
      cli::cli_warn(c(
        "!" = "{n_next} file{?s} missing from source {.val {s}}; reading {?it/them} from {.val {nxt}}."
      ))
    } else {
      cli::cli_warn(c(
        "!" = "No data from source {.val {s}}; falling back to {.val {nxt}}."
      ))
    }
  }

  if (length(served) == 0) {
    cli::cli_abort(
      "No data could be downloaded for the requested year(s)/month(s)/UF(s)."
    )
  }
  list(
    data = dplyr::bind_rows(served),
    failed_labels = .sih_combo_labels(todo),
    source = used
  )
}


#' Download SIH Hospital Admission Microdata
#'
#' Returns hospital admission microdata. By default the SIH-RD files
#' ("AIH reduzida"), one row per approved hospital admission record (AIH);
#' `type` reads the professional-services (SP) or rejected-AIH (RJ) files
#' instead. Data is organized monthly -- one file per state (UF) per billing
#' competence (month).
#'
#' By default data are read from the **healthbr-data R2 mirror** (Parquet on
#' Cloudflare R2, values byte-identical to the Ministry's `.dbc` files, with
#' provenance metadata for every file) and the package falls back to the
#' DATASUS FTP if the mirror is unreachable -- see `source`. Both transports
#' share the same local cache, because the content is the same by
#' construction.
#'
#' @param year Integer. Year(s) of the data. Required.
#' @param month Integer. Month(s) of the data (1-12). If NULL (default),
#'   downloads all 12 months. Example: `1` (January), `1:6` (first semester).
#' @param vars Character vector. Variables to keep. If NULL (default),
#'   returns all available variables. Use [sih_variables()] to see
#'   available variables.
#' @param uf Character. Two-letter state abbreviation(s) to download.
#'   If NULL (default), downloads all 27 states.
#'   Example: `"SP"`, `c("SP", "RJ")`.
#' @param diagnosis Character. CID-10 code pattern(s) to filter by principal
#'   diagnosis (`DIAG_PRINC`; `SP_CIDPRI` in SP files). Supports partial
#'   matching (prefix).
#'   If NULL (default), returns all diagnoses.
#'   Example: `"I21"` (acute myocardial infarction), `"J"` (respiratory).
#' @param parse Logical. If TRUE (default), converts columns to
#'   appropriate types (integer, double, Date) based on the variable
#'   metadata. Use [sih_variables()] to see the target type for each
#'   variable. Set to FALSE for backward-compatible all-character output.
#' @param col_types Named list. Override the default type for specific
#'   columns. Names are column names, values are type strings:
#'   \code{"character"}, \code{"integer"}, \code{"double"},
#'   \code{"date_dmy"}, \code{"date_ymd"}, \code{"date_ym"}, \code{"date"}.
#'   Example: \code{list(VAL_TOT = "character")} to keep VAL_TOT as character.
#' @param cache Logical. If TRUE (default), caches downloaded data for
#'   faster future access.
#' @param cache_dir Character. Directory for caching. Default:
#'   `tools::R_user_dir("healthbR", "cache")`.
#' @param lazy Logical. If TRUE, returns a lazy query object instead of a
#'   tibble. Requires the \pkg{arrow} package. The lazy object supports
#'   dplyr verbs (filter, select, mutate, etc.) which are pushed down
#'   to the query engine before collecting into memory. Call
#'   \code{dplyr::collect()} to materialize the result. Default: FALSE.
#' @param backend Character. Backend for lazy evaluation: \code{"arrow"}
#'   (default) or \code{"duckdb"}. Only used when \code{lazy = TRUE}.
#'   DuckDB backend requires the \pkg{duckdb} package.
#' @param source Character. Source priority: \code{c("r2", "datasus")}
#'   (default) reads from the healthbr-data R2 mirror and falls back to the
#'   DATASUS FTP if the mirror yields nothing; \code{"r2"} or
#'   \code{"datasus"} alone pins a source. The R2 source requires the
#'   \pkg{arrow} package; without it the package uses the FTP directly.
#' @param r2_credentials List or NULL. Credentials for the R2 bucket
#'   (\code{access_key_id}, \code{secret_access_key}, optionally
#'   \code{endpoint} and \code{bucket}). NULL (default) uses the public
#'   read-only token of the healthbr-data mirror.
#' @param type Character. Which SIH file to read: \code{"RD"} (default,
#'   approved AIHs, one row per AIH, 1992-), \code{"SP"} (professional
#'   services, one row per act billed inside an AIH, 1997-) or \code{"RJ"}
#'   (rejected AIHs, 2006-). See the section "File types".
#'
#' @return A tibble with hospital admission microdata. Includes columns
#'   `year`, `month`, and `uf_source` to identify the source file when
#'   multiple years/months/states are combined: `year`/`month` are the
#'   BILLING COMPETENCE of the AIH (the month the account was processed),
#'   not the admission date, which is `DT_INTER`; `uf_source` is the state
#'   of the hospital, not of the patient's residence (`MUNIC_RES`).
#'   Two attributes record where the data came from:
#'   \code{attr(x, "healthbr_source")} (\code{"r2"}, \code{"datasus"}, or
#'   \code{c("r2", "datasus")} when the mirror lacked some files and they
#'   were read from the FTP) and, when the mirror served rows,
#'   \code{attr(x, "healthbr_provenance")}, a tibble with one row per mirror
#'   file (competence, UF, DATASUS URL, MD5, size, record count and
#'   processing timestamp) -- see [sih_status()].
#'
#' @details
#' ## File types
#' DATASUS publishes three files per state and competence, all read the same
#' way (same sources, cache rules and `year`/`month`/`uf_source` columns):
#' \itemize{
#'   \item \strong{RD} (default): approved AIHs, one row per AIH. Mirror
#'     1992-, FTP 2008-.
#'   \item \strong{SP}: professional services, one row per act (procedure,
#'     exam, ICU day, prosthesis...) billed inside an AIH -- about 11 rows
#'     per AIH, so a month of a large state has millions of rows. Joins to
#'     RD by `SP_NAIH == N_AIH`; `SP_U_AIH == "1"` marks one row per AIH
#'     (their count equals the RD rows of the same file, measured on Acre
#'     2025-01). Mirror 1997-, FTP 2008-.
#'   \item \strong{RJ}: AIHs rejected in processing. RD layout (without the
#'     federal/manager supplements, UCI and the nine secondary diagnoses)
#'     plus `ST_SITUAC`, `ST_BLOQ` and `ST_MOT_BLO`, whose codes DATASUS does
#'     not publish. Not on the mirror: always read from the FTP, 2006-.
#'     Some AIHs reappear in RD after correction (4.6\% of Acre 2025-01).
#' }
#' A state without rejected AIHs in a month has no RJ file; it is reported
#' as a failed download.
#'
#' ## Sources
#' The mirror stores each DATASUS file `RD{UF}{yy}{mm}.dbc` as one Parquet
#' partition `sih/rd/ano=YYYY/mes=MM/uf=XX/`, all columns as character, and
#' publishes a manifest with the MD5 and size of every source file. Reading
#' from it needs no decompression and transfers only the columns actually
#' used. The FTP path downloads the `.dbc` (decompressed internally with
#' vendored C code from the blast library; no external dependencies). A file
#' the mirror does not have yet (it is updated weekly) is read from the FTP,
#' from 2008 on.
#'
#' ## Recent competences change
#' DATASUS rewrites each file every month for about 13 months after its
#' competence, adding late AIHs and revising values (measured in December
#' 2026: Amazonas 2026-09 went from 19,722 to 21,983 AIHs in one rewrite).
#' Files of the last 14 competences are therefore never served from the
#' local cache: they are read again from the source on every call, and the
#' copy cached once the competence closes is kept. The mirror follows the
#' FTP weekly, so for the newest competences `source = "datasus"` can be a
#' few days ahead of it.
#'
#' ## Counting like TabNet
#' Each row is one approved AIH ("AIH pagas" in TabNet). TabNet's
#' "Internacoes" excludes long-stay continuation AIHs (`IDENT == "5"`):
#' count `IDENT != "5"` to reproduce it. "Valor total" is the sum of
#' `VAL_TOT`, in the currency of the competence (cruzeiros in 1992, not
#' deflated). By state, TabNet's "local de internacao" tables match
#' `uf_source`. Measured against TabNet for AC, AM and SE in 1992-01,
#' 1995-06, 2000-12, 2007-07, 2008-01, 2012-06, 2019-03, 2023-07 and
#' 2025-01: equal counts and values.
#'
#' ## Competence versus admission date
#' A file of competence `2023-01` holds the admissions billed in January
#' 2023, including admissions that started months earlier; conversely the
#' admissions of December 2023 are spread over the competences of December
#' 2023 to April 2024. Measured on the whole mirror (2016-2026), the four
#' competences following a year close 99.7-99.9% of that year's admissions.
#' To count admissions by the date they started, filter on `DT_INTER` after
#' reading a window of competences.
#'
#' ## Lazy evaluation with R2
#' With \code{lazy = TRUE} and the R2 source first, the returned object is a
#' remote dataset over the mirror: nothing is downloaded until
#' \code{dplyr::collect()}, and filters/column selections are pushed down to
#' the Parquet files. Listing the mirror takes a few seconds. With
#' \code{source = "datasus"}, lazy evaluation works over the local cache as
#' before.
#'
#' SIH data is monthly, so an entire year for all states means 324 files
#' (27 UFs x 12 months). Use `uf` and `month` to limit reads.
#'
#' ## Parallel downloads
#' When downloading multiple files (e.g., several months or states), install
#' \pkg{furrr} and \pkg{future} and set a parallel plan to speed up downloads:
#' `future::plan(future::multisession, workers = 4)`. See
#' `vignette("healthbR")` for details.
#'
#' @export
#' @family sih
#'
#' @seealso [censo_populacao()] for population denominators to calculate
#'   hospitalization rates.
#'
#' @examplesIf interactive()
#' # all admissions in Acre, January 2022
#' ac_jan <- sih_data(year = 2022, month = 1, uf = "AC")
#'
#' # heart attacks in Sao Paulo, first semester 2022
#' infarct_sp <- sih_data(year = 2022, month = 1:6, uf = "SP",
#'                         diagnosis = "I21")
#'
#' # professional services (acts) of the Acre AIHs of January 2022
#' sp_ac <- sih_data(year = 2022, month = 1, uf = "AC", type = "SP")
#'
#' # rejected AIHs, Acre, January 2022 (FTP only)
#' rj_ac <- sih_data(year = 2022, month = 1, uf = "AC", type = "RJ")
#'
#' # only key variables, Rio de Janeiro, March 2022
#' sih_data(year = 2022, month = 3, uf = "RJ",
#'          vars = c("DIAG_PRINC", "DT_INTER", "SEXO",
#'                   "IDADE", "MORTE", "VAL_TOT"))
sih_data <- function(
  year,
  month = NULL,
  vars = NULL,
  uf = NULL,
  diagnosis = NULL,
  parse = TRUE,
  col_types = NULL,
  cache = TRUE,
  cache_dir = NULL,
  lazy = FALSE,
  backend = c("arrow", "duckdb"),
  source = c("r2", "datasus"),
  r2_credentials = NULL,
  type = "RD"
) {
  # validate inputs
  type <- .sih_validate_type(type)
  year <- .sih_validate_year(year, type = type)
  month <- .validate_month(month)
  if (!is.null(uf)) {
    uf <- .sih_validate_uf(uf)
  }
  if (!is.null(vars)) {
    .sih_validate_vars(vars, type)
  }
  backend <- match.arg(backend)
  dataset_name <- .sih_dataset_name(type)
  diag_col <- .sih_diag_col(type)

  # resolve sources; RJ is not on the mirror, and without arrow the mirror
  # cannot be read
  sources <- .resolve_sources(source)
  if (!isTRUE(sih_types[[type]]$r2) && "r2" %in% sources) {
    if (length(sources) == 1) {
      cli::cli_abort(c(
        "{type} files are not on the healthbr-data mirror.",
        "i" = "Use {.code source = \"datasus\"} to read them from the FTP."
      ))
    }
    sources <- setdiff(sources, "r2")
  }
  if ("r2" %in% sources && !.has_arrow()) {
    if (length(sources) > 1) {
      cli::cli_inform(c(
        "i" = "Package {.pkg arrow} is not installed; using DATASUS directly.",
        "i" = "Install {.pkg arrow} to enable the (faster) R2 backend."
      ))
      sources <- setdiff(sources, "r2")
    } else {
      .r2_check_arrow()
    }
  }
  creds <- if ("r2" %in% sources) .r2_credentials(r2_credentials) else NULL

  # determine UFs to download
  target_ufs <- if (!is.null(uf)) toupper(uf) else sih_uf_list

  # compute lazy args once
  cache_dir_resolved <- .sih_cache_dir(cache_dir)
  lazy_filters <- list(year = year, uf_source = target_ufs)
  if (!is.null(month)) {
    lazy_filters$month <- as.integer(month)
  }
  lazy_select <- if (!is.null(vars)) {
    unique(c("year", "month", "uf_source", vars))
  } else {
    NULL
  }

  # the diagnosis filter must reach the lazy query too: it reads the cache
  # or the mirror, not the downloaded rows
  lazy_rows <- stats::setNames(list(diagnosis), diag_col)

  # lazy return: remote R2 dataset (nothing downloaded), else local cache
  if (isTRUE(lazy) && sources[1] == "r2") {
    ds <- tryCatch(
      .sih_r2_lazy(year, month, target_ufs, backend, creds, type),
      error = function(e) {
        cli::cli_warn(
          "Could not open the R2 mirror lazily: {conditionMessage(e)}"
        )
        NULL
      }
    )
    if (!is.null(ds)) {
      if (isTRUE(parse)) {
        cli::cli_inform("{.arg parse} is ignored when {.arg lazy} is TRUE.")
      }
      ds <- .lazy_filter_rows(ds, lazy_rows)
      if (!is.null(lazy_select)) {
        ds <- dplyr::select(ds, dplyr::any_of(lazy_select))
      }
      return(ds)
    }
  }
  ds <- .try_lazy_cache(
    lazy,
    backend,
    cache_dir_resolved,
    dataset_name,
    lazy_filters,
    lazy_select,
    parse = parse,
    row_filters = lazy_rows
  )
  if (!is.null(ds)) {
    return(ds)
  }

  # fetch through the source chain, bind, and collect failures
  dl <- .sih_fetch(
    sources,
    year,
    month,
    target_ufs,
    cache,
    cache_dir,
    creds,
    type
  )
  results <- dl$data
  failed_labels <- dl$failed_labels

  # parse column types
  if (isTRUE(parse) && !isTRUE(lazy)) {
    type_spec <- .build_type_spec(.sih_type_metadata(type))
    results <- .parse_columns(results, type_spec, col_types = col_types)
  }

  # filter by diagnosis if requested
  if (!is.null(diagnosis)) {
    diag_pattern <- .code_prefix_pattern(diagnosis)
    if (diag_col %in% names(results)) {
      results <- results[grepl(diag_pattern, results[[diag_col]]), ]
    } else {
      cli::cli_warn(
        "Column {.var {diag_col}} not found in data. Cannot filter by diagnosis."
      )
    }
  }

  out <- .data_return(
    results,
    lazy,
    backend,
    cache_dir_resolved,
    dataset_name,
    lazy_filters,
    lazy_select,
    failed_labels,
    if (type == "RD") "SIH" else stringr::str_c("SIH-", type),
    row_filters = lazy_rows
  )

  # record the source that served the data + manifest provenance (mirror)
  if (is.data.frame(out)) {
    attr(out, "healthbr_source") <- dl$source
    if ("r2" %in% dl$source) {
      prov <- .sih_r2_provenance(
        year,
        month,
        target_ufs,
        cache_dir_resolved,
        type
      )
      if (!is.null(prov)) attr(out, "healthbr_provenance") <- prov
    }
  }
  out
}


#' Show SIH Cache Status
#'
#' Shows information about cached SIH data files.
#'
#' @param cache_dir Character. Cache directory path. Default:
#'   `tools::R_user_dir("healthbR", "cache")`.
#'
#' @return A tibble with cache file information (invisibly).
#'
#' @export
#' @family sih
#'
#' @examples
#' sih_cache_status()
sih_cache_status <- function(cache_dir = NULL) {
  .cache_status("sih", "SIH", .sih_cache_dir(cache_dir))
}


#' Clear SIH Cache
#'
#' Deletes cached SIH data files.
#'
#' @param cache_dir Character. Cache directory path. Default:
#'   `tools::R_user_dir("healthbR", "cache")`.
#'
#' @return Invisible NULL.
#'
#' @export
#' @family sih
#'
#' @examplesIf interactive()
#' sih_clear_cache()
sih_clear_cache <- function(cache_dir = NULL) {
  .clear_cache("sih", "SIH", .sih_cache_dir(cache_dir))
}
