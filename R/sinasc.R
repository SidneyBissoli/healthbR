# sinasc functions for healthbR package
# functions to access live birth microdata from the SINASC (Sistema de
# Informacoes sobre Nascidos Vivos) via DATASUS FTP

# ============================================================================
# internal validation functions
# ============================================================================

#' Validate SINASC year parameter
#' @noRd
.sinasc_validate_year <- function(year, status = "all") {
  .validate_year(
    year,
    sinasc_years(status = status),
    years_fn_hint = "sinasc_years(status = 'all')"
  )
}

#' Validate SINASC UF parameter
#' @noRd
.sinasc_validate_uf <- function(uf) {
  # "EX": births in Brazil to mothers residing abroad (DNEX files)
  .validate_uf(uf, c(sinasc_uf_list, "EX"))
}


#' Validate SINASC vars parameter (warning only)
#' @noRd
.sinasc_validate_vars <- function(vars) {
  known_vars <- c(sinasc_variables_metadata$variable, sinasc_columns_1994_1995)
  invalid <- vars[!vars %in% known_vars]

  if (length(invalid) > 0) {
    cli::cli_warn(c(
      "Variable(s) {.val {invalid}} not in known SINASC variables.",
      "i" = "Use {.code sinasc_variables()} to see available variables.",
      "i" = "Proceeding anyway (variables will be dropped if not found)."
    ))
  }
}


# ============================================================================
# internal helper functions
# ============================================================================

#' Build FTP URL for SINASC .dbc file
#'
#' 1994-1995: `1994_1995/Dados/DNRES/DNR{UF}{YYYY}.dbc`; final years from
#' 1996: `1996_/Dados/DNRES/DN{UF}{YYYY}.dbc`; preliminary years:
#' `PRELIM/DNRES/DN{UF}{YYYY}.dbc`. Mothers residing abroad (`uf = "EX"`,
#' from 2014): `DNEX{YYYY}.dbc`, but in `PRELIM/` the file kept up to date
#' is `DNEX{YY}.dbc` (measured on 2026-12-11: `DNEX25`/`DNEX26` updated with
#' the state files, `DNEX2025`/`DNEX2026` stale since July 2026).
#' @noRd
.sinasc_build_ftp_url <- function(year, uf) {
  year <- as.integer(year)
  final <- year %in% sinasc_available_years$final
  prelim <- year %in% sinasc_available_years$preliminary
  if (!final && !prelim) {
    cli::cli_abort(c(
      "Year {.val {year}} is not available in SINASC.",
      "i" = "Use {.code sinasc_years(status = 'all')} to see available years."
    ))
  }
  if (uf == "EX" && year < sinasc_exterior_first_year) {
    cli::cli_abort(
      "Births to mothers residing abroad start in \\
       {sinasc_exterior_first_year}."
    )
  }
  file <- if (year <= 1995L) {
    stringr::str_c("1994_1995/Dados/DNRES/DNR", uf, year)
  } else if (prelim && uf == "EX") {
    stringr::str_c("PRELIM/DNRES/DNEX", sprintf("%02d", year %% 100L))
  } else if (prelim) {
    stringr::str_c("PRELIM/DNRES/DN", uf, year)
  } else {
    stringr::str_c("1996_/Dados/DNRES/DN", uf, year)
  }
  stringr::str_c(
    "ftp://ftp.datasus.gov.br/dissemin/publicos/SINASC/",
    file,
    ".dbc"
  )
}


#' Is a SINASC year preliminary?
#' @noRd
.sinasc_is_preliminary <- function(year) {
  as.integer(year) %in% sinasc_available_years$preliminary
}


#' Get/create SINASC cache directory
#' @noRd
.sinasc_cache_dir <- function(cache_dir = NULL) {
  .module_cache_dir("sinasc", cache_dir)
}


#' Download and read a SINASC .dbc file for one UF/year
#'
#' Returns a tibble with `year` and `uf_source` columns already added.
#' Uses partitioned cache when arrow is available.
#' @noRd
.sinasc_download_and_read <- function(
  year,
  uf,
  cache = TRUE,
  cache_dir = NULL
) {
  cache_dir <- .sinasc_cache_dir(cache_dir)
  dataset_name <- "sinasc_data"
  target_year <- as.integer(year)
  target_uf <- uf
  keys <- list(uf_source = target_uf, year = target_year)
  preliminary <- .sinasc_is_preliminary(target_year)

  # 1. check partitioned cache; a partition written while the year was
  # preliminary is stale, so it is downloaded again
  if (
    isTRUE(cache) &&
      .has_arrow() &&
      .has_partitioned_cache(cache_dir, dataset_name) &&
      !.cache_is_preliminary(cache_dir, dataset_name, keys)
  ) {
    cached <- .cache_read_partition(cache_dir, dataset_name, keys)
    if (!is.null(cached)) return(cached)
  }

  # 2. download from FTP
  url <- .sinasc_build_ftp_url(year, uf)
  temp_dbc <- tempfile(fileext = ".dbc")
  on.exit(if (file.exists(temp_dbc)) file.remove(temp_dbc), add = TRUE)

  cli::cli_inform(c(
    "i" = "Downloading SINASC data: {uf} {year}..."
  ))

  .datasus_download(url, temp_dbc)

  if (file.size(temp_dbc) < 100) {
    cli::cli_abort(c(
      "Downloaded file appears corrupted (too small).",
      "x" = "File size: {file.size(temp_dbc)} bytes",
      "i" = "The DATASUS FTP may be experiencing issues. Try again later."
    ))
  }

  data <- .read_dbc(temp_dbc)

  # add partition columns
  data$year <- target_year
  data$uf_source <- target_uf
  cols <- names(data)
  data <- data[, c("year", "uf_source", setdiff(cols, c("year", "uf_source")))]

  # 4. write to partitioned cache
  if (isTRUE(cache)) {
    .cache_append_partitioned(
      data,
      cache_dir,
      dataset_name,
      c("uf_source", "year")
    )
    .cache_mark_preliminary(cache_dir, dataset_name, keys, preliminary)
  }

  data
}


# ============================================================================
# exported functions
# ============================================================================

#' List Available SINASC Years
#'
#' Returns an integer vector with years for which live birth microdata are
#' available from DATASUS FTP.
#'
#' @param status Character. Filter by data status. One of:
#'   \itemize{
#'     \item \code{"final"}: Definitive data only (default).
#'     \item \code{"preliminary"}: Preliminary data only.
#'     \item \code{"all"}: All available data (definitive + preliminary).
#'   }
#'
#' @return An integer vector of available years.
#'
#' @export
#' @family sinasc
#'
#' @examples
#' sinasc_years()
#' sinasc_years(status = "all")
sinasc_years <- function(status = "final") {
  status <- match.arg(status, c("final", "preliminary", "all"))

  switch(
    status,
    "final" = sinasc_available_years$final,
    "preliminary" = sinasc_available_years$preliminary,
    "all" = sort(c(
      sinasc_available_years$final,
      sinasc_available_years$preliminary
    ))
  )
}


#' SINASC Module Information
#'
#' Displays information about the Live Birth Information System (SINASC),
#' including data sources, available years, and usage guidance.
#'
#' @return A list with module information (invisibly).
#'
#' @export
#' @family sinasc
#'
#' @examples
#' sinasc_info()
sinasc_info <- function() {
  final_range <- range(sinasc_available_years$final)
  prelim_range <- range(sinasc_available_years$preliminary)

  cli::cli_h1(
    "SINASC \u2014 Sistema de Informa\u00e7\u00f5es sobre Nascidos Vivos"
  )

  cli::cli_text("")
  cli::cli_text("Fonte:          Minist\u00e9rio da Sa\u00fade / DATASUS")
  cli::cli_text("Acesso:         FTP DATASUS")
  cli::cli_text("Documento base: Declara\u00e7\u00e3o de Nascido Vivo (DN)")

  cli::cli_h2("Dados dispon\u00edveis")
  cli::cli_bullets(c(
    "*" = "{.fun sinasc_data}: Microdados de nascidos vivos",
    " " = "  Anos definitivos:   {final_range[1]}\u2013{final_range[2]} (1994\u20131995 no layout antigo)",
    " " = "  M\u00e3es residentes no exterior: {.code uf = \"EX\"}, desde {sinasc_exterior_first_year}",
    " " = "  Anos preliminares:  {prelim_range[1]}\u2013{prelim_range[2]}",
    "*" = "{.fun sinasc_variables}: Lista de vari\u00e1veis dispon\u00edveis",
    "*" = "{.fun sinasc_dictionary}: Dicion\u00e1rio completo com categorias"
  ))

  cli::cli_h2("Vari\u00e1veis-chave")
  cli::cli_text("  DTNASC      Data de nascimento")
  cli::cli_text(
    "  CODMUNRES   Munic\u00edpio de resid\u00eancia da m\u00e3e (IBGE)"
  )
  cli::cli_text("  SEXO        Sexo")
  cli::cli_text("  PESO        Peso ao nascer (gramas)")
  cli::cli_text("  IDADEMAE    Idade da m\u00e3e")
  cli::cli_text("  GESTACAO    Semanas de gesta\u00e7\u00e3o")
  cli::cli_text("  PARTO       Tipo de parto")
  cli::cli_text("  CONSULTAS   Consultas pr\u00e9-natal")
  cli::cli_text("  CODANOMAL   Anomalia cong\u00eanita (CID-10)")

  cli::cli_text("")
  cli::cli_alert_info(
    "Use com {.fun censo_populacao} para calcular taxas de natalidade."
  )

  invisible(list(
    name = "SINASC - Sistema de Informa\u00e7\u00f5es sobre Nascidos Vivos",
    source = "DATASUS FTP",
    final_years = sinasc_available_years$final,
    preliminary_years = sinasc_available_years$preliminary,
    n_variables = nrow(sinasc_variables_metadata),
    url = "ftp://ftp.datasus.gov.br/dissemin/publicos/SINASC/"
  ))
}


#' List SINASC Variables
#'
#' Returns a tibble with available variables in the SINASC microdata,
#' including descriptions and value types.
#'
#' @param year Integer. If provided, returns variables available for that
#'   specific year (reserved for future use). Default: NULL.
#' @param search Character. Optional search term to filter variables by
#'   name or description. Case-insensitive.
#'
#' @return A tibble with columns: variable, description, type, section.
#'
#' @export
#' @family sinasc
#'
#' @examples
#' sinasc_variables()
#' sinasc_variables(search = "mae")
#' sinasc_variables(search = "parto")
sinasc_variables <- function(year = NULL, search = NULL) {
  result <- sinasc_variables_metadata

  result <- .search_metadata(result, search, c("variable", "description"))

  result
}


#' SINASC Data Dictionary
#'
#' Returns a tibble with the complete data dictionary for the SINASC,
#' including variable descriptions and category labels.
#'
#' @param variable Character. If provided, returns dictionary for a specific
#'   variable only. Default: NULL (returns all variables).
#'
#' @return A tibble with columns: variable, description, code, label.
#'
#' @export
#' @family sinasc
#'
#' @examples
#' sinasc_dictionary()
#' sinasc_dictionary("SEXO")
#' sinasc_dictionary("PARTO")
sinasc_dictionary <- function(variable = NULL) {
  result <- sinasc_dictionary_data

  if (!is.null(variable)) {
    variable <- toupper(variable)
    result <- result[result$variable %in% variable, ]

    if (nrow(result) == 0) {
      cli::cli_warn(c(
        "Variable {.val {variable}} not found in SINASC dictionary.",
        "i" = "Use {.code sinasc_dictionary()} to see all available variables."
      ))
    }
  }

  result
}


#' Download SINASC Live Birth Microdata
#'
#' Downloads and returns live birth microdata from DATASUS FTP.
#' Each row represents one live birth record (Declaracao de Nascido Vivo).
#' Data is downloaded per state (UF) as compressed .dbc files, decompressed
#' internally, and returned as a tibble.
#'
#' @param year Integer. Year(s) of the data. Required.
#' @param vars Character vector. Variables to keep. If NULL (default),
#'   returns all available variables. Use [sinasc_variables()] to see
#'   available variables.
#' @param uf Character. Two-letter state abbreviation(s) of the mother's
#'   state of residence. If NULL (default), downloads all 27 states.
#'   `"EX"` reads births in Brazil to mothers residing abroad (from 2014),
#'   which are in no state file and are never included by default.
#'   Example: `"SP"`, `c("SP", "RJ")`, `"EX"`.
#' @param anomaly Character. CID-10 code pattern(s) to filter by congenital
#'   anomaly (`CODANOMAL`). Supports partial matching (prefix).
#'   If NULL (default), returns all records.
#'   Example: `"Q90"` (Down syndrome), `"Q"` (all anomalies).
#' @param parse Logical. If TRUE (default), converts columns to
#'   appropriate types (integer, double, Date) based on the variable
#'   metadata. Use [sinasc_variables()] to see the target type for each
#'   variable. Set to FALSE for backward-compatible all-character output.
#' @param col_types Named list. Override the default type for specific
#'   columns. Names are column names, values are type strings:
#'   \code{"character"}, \code{"integer"}, \code{"double"},
#'   \code{"date_dmy"}, \code{"date_ymd"}, \code{"date_ym"}, \code{"date"}.
#'   Example: \code{list(PESO = "character")} to keep PESO as character.
#' @param cache Logical. If TRUE (default), caches downloaded data for
#'   faster future access.
#' @param cache_dir Character. Directory for caching. Default:
#'   `tools::R_user_dir("healthbR", "cache")`.
#'
#' @param lazy Logical. If TRUE, returns a lazy query object instead of a
#'   tibble. Requires the \pkg{arrow} package. The lazy object supports
#'   dplyr verbs (filter, select, mutate, etc.) which are pushed down
#'   to the query engine before collecting into memory. Call
#'   \code{dplyr::collect()} to materialize the result. Default: FALSE.
#' @param backend Character. Backend for lazy evaluation: \code{"arrow"}
#'   (default) or \code{"duckdb"}. Only used when \code{lazy = TRUE}.
#'   DuckDB backend requires the \pkg{duckdb} package.
#' @param preliminary Logical. If FALSE (default), only final years are
#'   accepted and asking for a preliminary year is an error. Set to TRUE to
#'   read preliminary years too (see [sinasc_years()] with
#'   `status = "preliminary"`).
#'
#' @return A tibble with live birth microdata. Includes columns `year`
#'   and `uf_source` to identify the source when multiple years/states
#'   are combined.
#'
#' @details
#' Data is downloaded from DATASUS FTP as .dbc files (one per state per year).
#' The .dbc format is decompressed internally using vendored C code from the
#' blast library. No external dependencies are required.
#'
#' When `uf` is specified, only the requested state(s) are downloaded,
#' making the operation much faster than downloading the entire country.
#'
#' ## 1994-1995
#' Before 1996 the files follow another layout, returned as published:
#' several columns have other names (`DATA_NASC`, `MUNI_MAE`, `MUNI_OCOR`,
#' `LOCAL_OCOR`, `TIPO_PARTO`, `TIPO_GRAV`, `IDADE_MAE`, `INSTR_MAE`,
#' `RACCOR`, `PRE_NATAL` instead of `DTNASC`, `CODMUNRES`, `CODMUNNASC`,
#' `LOCNASC`, `PARTO`, `GRAVIDEZ`, `IDADEMAE`, `ESCMAE`, `RACACOR`,
#' `CONSULTAS`). `DATA_NASC` is `yyyymmdd` and the day or month is
#' sometimes `00` (not recorded), so it stays character. Codes of
#' categorical columns may differ from those in [sinasc_dictionary()],
#' which describes the current layout. Births with unknown state of
#' residence in 1995 (a separate DATASUS file) are not read, as they are not
#' in the TabNet totals.
#'
#' ## Mothers residing abroad
#' Births in Brazil to mothers residing abroad are in a file of their own
#' (`uf = "EX"`, from 2014; about 700 a year). They are in no state file and
#' TabNet leaves them out of its totals by residence and by place of birth,
#' so `uf = NULL` does not read them; `CODMUNNASC` gives the municipality of
#' birth and `CODPAISRES` the country of residence.
#'
#' ## Preliminary years
#' DATASUS closes year N around December of N+1. Until then, N and N+1 are
#' published as preliminary data, which the Ministry of Health rewrites
#' without notice. Preliminary years are read only with
#' `preliminary = TRUE`; they are always downloaded again (the cache never
#' serves them), and a partition cached while a year was preliminary is
#' downloaded again once the year turns final.
#'
#' ## Parallel downloads
#' When downloading multiple files (e.g., several years or states), install
#' \pkg{furrr} and \pkg{future} and set a parallel plan to speed up downloads:
#' `future::plan(future::multisession, workers = 4)`. See
#' `vignette("healthbR")` for details.
#'
#' @export
#' @family sinasc
#'
#' @seealso [censo_populacao()] for population denominators to calculate
#'   birth rates.
#'
#' @examplesIf interactive()
#' # all births in Acre, 2022
#' ac_2022 <- sinasc_data(year = 2022, uf = "AC")
#'
#' # births with anomalies in Sao Paulo, 2020-2022
#' anomalies_sp <- sinasc_data(year = 2020:2022, uf = "SP", anomaly = "Q")
#'
#' # only key variables, Rio de Janeiro, 2022
#' sinasc_data(year = 2022, uf = "RJ",
#'             vars = c("DTNASC", "SEXO", "PESO",
#'                      "IDADEMAE", "PARTO", "CONSULTAS"))
#'
#' # births in Brazil to mothers residing abroad, 2024
#' sinasc_data(year = 2024, uf = "EX")
#'
#' # older layout, own column names
#' sinasc_data(year = 1995, uf = "AC")
#'
#' # preliminary data (may still be rewritten by the Ministry of Health)
#' sinasc_data(year = max(sinasc_years("preliminary")), uf = "AC",
#'             preliminary = TRUE)
sinasc_data <- function(
  year,
  vars = NULL,
  uf = NULL,
  anomaly = NULL,
  parse = TRUE,
  col_types = NULL,
  cache = TRUE,
  cache_dir = NULL,
  lazy = FALSE,
  backend = c("arrow", "duckdb"),
  preliminary = FALSE
) {
  # validate inputs
  year <- .sinasc_validate_year(year)
  prelim_years <- year[.sinasc_is_preliminary(year)]
  if (length(prelim_years) > 0) {
    # plural forms built here: a numeric {.val} would reset cli's quantity
    plural <- length(prelim_years) > 1
    noun <- if (plural) "Years" else "Year"
    verb <- if (plural) "are" else "is"
    pronoun <- if (plural) "them" else "it"
    if (!isTRUE(preliminary)) {
      cli::cli_abort(c(
        "{noun} {.val {prelim_years}} {verb} preliminary in SINASC.",
        "i" = "Use {.code preliminary = TRUE} to read preliminary data."
      ))
    }
    cli::cli_inform(c(
      "!" = "{noun} {.val {prelim_years}} {verb} preliminary: the Ministry \\
             of Health may rewrite {pronoun} without notice."
    ))
  }
  if (!is.null(uf)) {
    uf <- .sinasc_validate_uf(uf)
  }
  if (!is.null(vars)) {
    .sinasc_validate_vars(vars)
  }

  # determine UFs to download
  target_ufs <- if (!is.null(uf)) toupper(uf) else sinasc_uf_list

  # compute lazy args once
  cache_dir_resolved <- .sinasc_cache_dir(cache_dir)
  lazy_filters <- list(year = year, uf_source = target_ufs)
  lazy_select <- if (!is.null(vars)) {
    unique(c("year", "uf_source", vars))
  } else {
    NULL
  }

  # the anomaly filter must reach the lazy query too: it reads the cache
  lazy_rows <- list(CODANOMAL = anomaly)

  # pre-download lazy check
  ds <- .try_lazy_cache(
    lazy,
    backend,
    cache_dir_resolved,
    "sinasc_data",
    lazy_filters,
    lazy_select,
    parse = parse,
    row_filters = lazy_rows
  )
  if (!is.null(ds)) {
    return(ds)
  }

  # build all year x UF combinations
  combinations <- expand.grid(
    year = year,
    uf = target_ufs,
    stringsAsFactors = FALSE
  )
  # the file of mothers residing abroad starts in 2014
  keep <- !(combinations$uf == "EX" &
    combinations$year < sinasc_exterior_first_year)
  combinations <- combinations[keep, , drop = FALSE]
  if (nrow(combinations) == 0) {
    cli::cli_abort(c(
      "No SINASC file exists for the requested year(s)/UF(s).",
      "i" = "Births to mothers residing abroad ({.code uf = \"EX\"}) start \\
             in {sinasc_exterior_first_year}."
    ))
  }

  n_combos <- nrow(combinations)
  if (n_combos > 1) {
    cli::cli_inform(c(
      "i" = "Downloading {n_combos} file(s) ({length(unique(combinations$uf))} UF(s) x {length(unique(combinations$year))} year(s))..."
    ))
  }

  # download and read each combination
  labels <- paste(combinations$uf, combinations$year)

  results <- .map_parallel(
    seq_len(n_combos),
    .delay = 0.5,
    .progress = "Downloading",
    function(i) {
      yr <- combinations$year[i]
      st <- combinations$uf[i]

      tryCatch(
        {
          .sinasc_download_and_read(
            yr,
            st,
            cache = cache,
            cache_dir = cache_dir
          )
        },
        error = function(e) {
          NULL
        }
      )
    }
  )

  # remove NULLs and bind
  succeeded <- !vapply(results, is.null, logical(1))
  failed_labels <- labels[!succeeded]
  results <- results[succeeded]

  if (length(results) == 0) {
    cli::cli_abort(
      "No data could be downloaded for the requested year(s)/UF(s)."
    )
  }

  results <- dplyr::bind_rows(results)

  # parse column types
  if (isTRUE(parse) && !isTRUE(lazy)) {
    type_spec <- .build_type_spec(sinasc_variables_metadata)
    results <- .parse_columns(results, type_spec, col_types = col_types)
  }

  # filter by anomaly if requested
  if (!is.null(anomaly)) {
    anomaly_pattern <- .code_prefix_pattern(anomaly)
    if ("CODANOMAL" %in% names(results)) {
      results <- results[grepl(anomaly_pattern, results$CODANOMAL), ]
    } else {
      cli::cli_warn(
        "Column {.var CODANOMAL} not found in data. Cannot filter by anomaly."
      )
    }
  }

  .data_return(
    results,
    lazy,
    backend,
    cache_dir_resolved,
    "sinasc_data",
    lazy_filters,
    lazy_select,
    failed_labels,
    "SINASC",
    row_filters = lazy_rows
  )
}


#' Show SINASC Cache Status
#'
#' Shows information about cached SINASC data files.
#'
#' @param cache_dir Character. Cache directory path. Default:
#'   `tools::R_user_dir("healthbR", "cache")`.
#'
#' @return A tibble with cache file information (invisibly).
#'
#' @export
#' @family sinasc
#'
#' @examples
#' sinasc_cache_status()
sinasc_cache_status <- function(cache_dir = NULL) {
  .cache_status("sinasc", "SINASC", .sinasc_cache_dir(cache_dir))
}


#' Clear SINASC Cache
#'
#' Deletes cached SINASC data files.
#'
#' @param cache_dir Character. Cache directory path. Default:
#'   `tools::R_user_dir("healthbR", "cache")`.
#'
#' @return Invisible NULL.
#'
#' @export
#' @family sinasc
#'
#' @examplesIf interactive()
#' sinasc_clear_cache()
sinasc_clear_cache <- function(cache_dir = NULL) {
  .clear_cache("sinasc", "SINASC", .sinasc_cache_dir(cache_dir))
}
