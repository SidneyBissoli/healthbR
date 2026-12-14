# sim functions for healthbR package
# functions to access mortality microdata from the SIM (Sistema de
# Informacoes sobre Mortalidade) via DATASUS FTP

# ============================================================================
# internal validation functions
# ============================================================================

#' Validate SIM year parameter
#' @noRd
.sim_validate_year <- function(year, status = "all") {
  .validate_year(
    year,
    sim_years(status = status),
    years_fn_hint = "sim_years(status = 'all')"
  )
}

#' Validate SIM UF parameter
#' @noRd
.sim_validate_uf <- function(uf) {
  .validate_uf(uf, sim_uf_list)
}


#' Validate SIM vars parameter (warning only)
#' @noRd
.sim_validate_vars <- function(vars) {
  known_vars <- sim_variables_metadata$variable
  invalid <- vars[!vars %in% known_vars]

  if (length(invalid) > 0) {
    cli::cli_warn(c(
      "Variable(s) {.val {invalid}} not in known SIM variables.",
      "i" = "Use {.code sim_variables()} to see available variables.",
      "i" = "Proceeding anyway (variables will be dropped if not found)."
    ))
  }
}


# ============================================================================
# internal helper functions
# ============================================================================

#' Convert UF abbreviation to IBGE code
#' @noRd
.sim_uf_to_code <- function(uf) {
  uf <- toupper(uf)
  invalid <- uf[!uf %in% names(sim_uf_codes)]

  if (length(invalid) > 0) {
    cli::cli_abort(c(
      "Invalid UF abbreviation(s): {.val {invalid}}.",
      "i" = "Valid values: {.val {names(sim_uf_codes)}}"
    ))
  }

  unname(sim_uf_codes[uf])
}


#' Build FTP URL for a SIM .dbc file
#'
#' Non-fetal deaths (`type = "DO"`) come in one file per UF and year:
#' `CID9/DORES/DOR{UF}{YY}.DBC` (1979-1995), `CID10/DORES/DO{UF}{YYYY}.dbc`
#' (final years from 1996) and `PRELIM/DORES/DO{UF}{YYYY}.dbc`. Fetal deaths
#' (`type = "DOFET"`) come in one national file per year, `DOFET{YY}`, in
#' `CID9/DOFET`, `CID10/DOFET` and `PRELIM/DOFET`. The FTP ignores case.
#' @noRd
.sim_build_ftp_url <- function(year, uf = NULL, type = "DO") {
  year <- as.integer(year)
  era <- if (year %in% sim_available_years$preliminary) {
    "PRELIM"
  } else if (year %in% sim_available_years$final && year <= 1995L) {
    "CID9"
  } else if (year %in% sim_available_years$final) {
    "CID10"
  } else {
    cli::cli_abort(c(
      "Year {.val {year}} is not available in SIM.",
      "i" = "Use {.code sim_years(status = 'all')} to see available years."
    ))
  }
  yy <- sprintf("%02d", year %% 100L)
  file <- if (type == "DOFET") {
    stringr::str_c("DOFET/DOFET", yy)
  } else if (era == "CID9") {
    stringr::str_c("DORES/DOR", uf, yy)
  } else {
    stringr::str_c("DORES/DO", uf, year)
  }
  stringr::str_c(
    "ftp://ftp.datasus.gov.br/dissemin/publicos/SIM/",
    era,
    "/",
    file,
    ".dbc"
  )
}


#' Is a SIM year preliminary?
#' @noRd
.sim_is_preliminary <- function(year) {
  as.integer(year) %in% sim_available_years$preliminary
}


#' UFs with a SIM file in a given year
#'
#' Tocantins was created in 1988; its files start in 1989.
#' @noRd
.sim_ufs_in_year <- function(year) {
  if (as.integer(year) < 1989L) setdiff(sim_uf_list, "TO") else sim_uf_list
}


#' UF of residence from the municipality code
#'
#' `CODMUNRES` (from 1996) or `MUNIRES` (1979-1995); the first two digits
#' are the IBGE code of the UF. Unknown codes give NA.
#' @noRd
.sim_uf_of_residence <- function(data) {
  col <- intersect(c("CODMUNRES", "MUNIRES"), names(data))[1]
  if (is.na(col)) {
    return(rep(NA_character_, nrow(data)))
  }
  code <- substr(as.character(data[[col]]), 1, 2)
  unname(names(sim_uf_codes)[match(code, sim_uf_codes)])
}


#' Get/create SIM cache directory
#' @noRd
.sim_cache_dir <- function(cache_dir = NULL) {
  .module_cache_dir("sim", cache_dir)
}


#' Decode SIM IDADE variable to years
#'
#' The IDADE variable is a 3-digit code where the first digit encodes the
#' unit (0=minutes, 1=hours, 2=days, 3=months, 4=years, 5=100+ years)
#' and the last two digits encode the value. Unknown age is `9xx` from 1996
#' and `000` in 1979-1995 (the CID-9 era never records age in minutes;
#' matched against TabNet's "Idade ignorada" in 1990 and 1995).
#'
#' @param idade Character vector. The raw IDADE values.
#' @param year Integer vector (recycled) or NULL. Year of each record.
#'
#' @return Numeric vector. Age in years (fractions for < 1 year).
#'
#' @noRd
.sim_decode_age <- function(idade, year = NULL) {
  # handle NA and empty strings
  idade <- ifelse(idade == "" | is.na(idade), NA_character_, idade)
  if (!is.null(year)) {
    idade[idade %in% "000" & as.integer(year) <= 1995L] <- NA_character_
  }

  # extract unit (1st digit) and value (2nd-3rd digits)
  unit <- as.integer(substr(idade, 1, 1))
  value <- as.integer(substr(idade, 2, 3))

  dplyr::case_when(
    is.na(unit) | is.na(value) ~ NA_real_,
    unit == 0L ~ value / (365.25 * 24 * 60), # minutes to years
    unit == 1L ~ value / (365.25 * 24), # hours to years
    unit == 2L ~ value / 365.25, # days to years
    unit == 3L ~ value / 12, # months to years
    unit == 4L ~ as.double(value), # years (0-99)
    unit == 5L ~ 100 + as.double(value), # 100+ years
    TRUE ~ NA_real_
  )
}


#' Download and read one SIM .dbc file
#'
#' `type = "DO"`: one UF and year, cached in `sim_data/` partitioned by
#' `uf_source` and `year`. `type = "DOFET"`: the national file of one year,
#' cached in `sim_fetal_data/` partitioned by `year`, with `uf_source` taken
#' from the municipality of residence. Returns a tibble with `year` and
#' `uf_source` columns.
#'
#' @noRd
.sim_download_and_read <- function(
  year,
  uf = NULL,
  cache = TRUE,
  cache_dir = NULL,
  type = "DO"
) {
  cache_dir <- .sim_cache_dir(cache_dir)
  fetal <- identical(type, "DOFET")
  dataset_name <- if (fetal) "sim_fetal_data" else "sim_data"
  target_year <- as.integer(year)
  keys <- if (fetal) {
    list(year = target_year)
  } else {
    list(uf_source = uf, year = target_year)
  }
  preliminary <- .sim_is_preliminary(target_year)

  # 1. check partitioned cache first (preferred path); a partition written
  # while the year was preliminary is stale, so it is downloaded again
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
  url <- .sim_build_ftp_url(target_year, uf, type = type)
  temp_dbc <- tempfile(fileext = ".dbc")
  on.exit(if (file.exists(temp_dbc)) file.remove(temp_dbc), add = TRUE)

  label <- if (fetal) "fetal deaths, Brazil" else uf
  cli::cli_inform(c(
    "i" = "Downloading SIM data: {label} {year}..."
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
  data$uf_source <- if (fetal) .sim_uf_of_residence(data) else uf
  cols <- names(data)
  data <- data[, c("year", "uf_source", setdiff(cols, c("year", "uf_source")))]

  # 3. write to partitioned cache
  if (isTRUE(cache)) {
    .cache_append_partitioned(
      data,
      cache_dir,
      dataset_name,
      names(keys)
    )
    .cache_mark_preliminary(cache_dir, dataset_name, keys, preliminary)
  }

  data
}


# ============================================================================
# exported functions
# ============================================================================

#' List Available SIM Years
#'
#' Returns an integer vector with years for which mortality microdata are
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
#' @family sim
#'
#' @examples
#' sim_years()
#' sim_years(status = "all")
sim_years <- function(status = "final") {
  status <- match.arg(status, c("final", "preliminary", "all"))

  switch(
    status,
    "final" = sim_available_years$final,
    "preliminary" = sim_available_years$preliminary,
    "all" = sort(c(sim_available_years$final, sim_available_years$preliminary))
  )
}


#' SIM Module Information
#'
#' Displays information about the Mortality Information System (SIM),
#' including data sources, available years, and usage guidance.
#'
#' @return A list with module information (invisibly).
#'
#' @export
#' @family sim
#'
#' @examples
#' sim_info()
sim_info <- function() {
  final_range <- range(sim_available_years$final)
  prelim_range <- range(sim_available_years$preliminary)

  cli::cli_h1("SIM \u2014 Sistema de Informa\u00e7\u00f5es sobre Mortalidade")

  cli::cli_text("")
  cli::cli_text("Fonte:          Minist\u00e9rio da Sa\u00fade / DATASUS")
  cli::cli_text("Acesso:         FTP DATASUS")
  cli::cli_text("Documento base: Declara\u00e7\u00e3o de \u00d3bito (DO)")

  cli::cli_h2("Dados dispon\u00edveis")
  cli::cli_bullets(c(
    "*" = "{.fun sim_data}: Microdados de mortalidade (n\u00e3o fetais; fetais com {.code type = \"DOFET\"})",
    " " = "  CID-9 de 1979 a 1995, CID-10 desde 1996",
    " " = "  Anos definitivos:   {final_range[1]}\u2013{final_range[2]}",
    " " = "  Anos preliminares:  {prelim_range[1]}\u2013{prelim_range[2]}",
    "*" = "{.fun sim_variables}: Lista de vari\u00e1veis dispon\u00edveis",
    "*" = "{.fun sim_dictionary}: Dicion\u00e1rio completo com categorias"
  ))

  cli::cli_h2("Vari\u00e1veis-chave")
  cli::cli_text(
    "  CAUSABAS    Causa b\u00e1sica do \u00f3bito (CID-9 ou CID-10)"
  )
  cli::cli_text("  DTOBITO     Data do \u00f3bito")
  cli::cli_text("  CODMUNRES   Munic\u00edpio de resid\u00eancia (IBGE)")
  cli::cli_text("  SEXO        Sexo")
  cli::cli_text("  IDADE       Idade (codificada)")
  cli::cli_text("  RACACOR     Ra\u00e7a/cor")

  cli::cli_text("")
  cli::cli_alert_info(
    "Use com {.fun censo_populacao} para calcular taxas de mortalidade."
  )

  invisible(list(
    name = "SIM - Sistema de Informa\u00e7\u00f5es sobre Mortalidade",
    source = "DATASUS FTP",
    final_years = sim_available_years$final,
    preliminary_years = sim_available_years$preliminary,
    n_variables = nrow(sim_variables_metadata),
    url = "ftp://ftp.datasus.gov.br/dissemin/publicos/SIM/"
  ))
}


#' List SIM Variables
#'
#' Returns a tibble with available variables in the SIM microdata,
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
#' @family sim
#'
#' @examples
#' sim_variables()
#' sim_variables(search = "causa")
#' sim_variables(search = "mae")
sim_variables <- function(year = NULL, search = NULL) {
  result <- sim_variables_metadata

  result <- .search_metadata(result, search, c("variable", "description"))

  result
}


#' SIM Data Dictionary
#'
#' Returns a tibble with the complete data dictionary for the SIM,
#' including variable descriptions and category labels.
#'
#' @param variable Character. If provided, returns dictionary for a specific
#'   variable only. Default: NULL (returns all variables).
#'
#' @return A tibble with columns: variable, description, code, label.
#'
#' @export
#' @family sim
#'
#' @examples
#' sim_dictionary()
#' sim_dictionary("SEXO")
#' sim_dictionary("RACACOR")
sim_dictionary <- function(variable = NULL) {
  result <- sim_dictionary_data

  if (!is.null(variable)) {
    variable <- toupper(variable)
    result <- result[result$variable %in% variable, ]

    if (nrow(result) == 0) {
      cli::cli_warn(c(
        "Variable {.val {variable}} not found in SIM dictionary.",
        "i" = "Use {.code sim_dictionary()} to see all available variables."
      ))
    }
  }

  result
}


# --- internal helpers for sim_data() -----------------------------------------

#' Download and bind SIM data for all year x UF combinations
#' @return List with `data` (data.frame) and `failed_labels` (character).
#' @noRd
.sim_download_loop <- function(
  year,
  target_ufs,
  cache,
  cache_dir,
  type = "DO",
  uf_requested = NULL
) {
  fetal <- identical(type, "DOFET")
  if (fetal) {
    # one national file per year; states are filtered after reading
    combinations <- data.frame(year = year, uf = NA_character_)
    labels <- stringr::str_c("BR ", year, " (fetal)")
  } else {
    combinations <- expand.grid(
      year = year,
      uf = target_ufs,
      stringsAsFactors = FALSE
    )
    # Tocantins has no file before 1989
    keep <- !(combinations$uf == "TO" & combinations$year < 1989L)
    combinations <- combinations[keep, , drop = FALSE]
    labels <- paste(combinations$uf, combinations$year)
  }

  n_combos <- nrow(combinations)
  if (n_combos == 0) {
    cli::cli_abort(c(
      "No SIM file exists for the requested year(s)/UF(s).",
      "i" = "Tocantins was created in 1988; its files start in 1989."
    ))
  }
  if (n_combos > 1) {
    cli::cli_inform(c(
      "i" = "Downloading {n_combos} file(s)..."
    ))
  }

  results <- .map_parallel(
    seq_len(n_combos),
    .delay = 0.5,
    .progress = "Downloading",
    function(i) {
      yr <- combinations$year[i]
      st <- combinations$uf[i]
      tryCatch(
        .sim_download_and_read(
          yr,
          st,
          cache = cache,
          cache_dir = cache_dir,
          type = type
        ),
        error = function(e) NULL
      )
    }
  )

  succeeded <- !vapply(results, is.null, logical(1))
  failed_labels <- labels[!succeeded]
  results <- results[succeeded]

  if (length(results) == 0) {
    cli::cli_abort(
      "No data could be downloaded for the requested year(s)/UF(s)."
    )
  }

  data <- dplyr::bind_rows(results)
  if (fetal && !is.null(uf_requested)) {
    data <- data[data$uf_source %in% uf_requested, , drop = FALSE]
  }

  list(data = data, failed_labels = failed_labels)
}

#' Post-process SIM data (cause filter, parse, age decode)
#' @return List with `data` (data.frame) and `lazy_select` (character or NULL).
#' @noRd
.sim_post_process <- function(
  data,
  cause,
  decode_age,
  parse,
  col_types,
  lazy,
  vars,
  lazy_select
) {
  # filter by cause
  if (!is.null(cause)) {
    cause_pattern <- .code_prefix_pattern(cause)
    if ("CAUSABAS" %in% names(data)) {
      data <- data[grepl(cause_pattern, data$CAUSABAS), ]
    } else {
      cli::cli_warn(
        "Column {.var CAUSABAS} not found in data. Cannot filter by cause."
      )
    }
  }

  # parse column types
  if (isTRUE(parse) && !isTRUE(lazy)) {
    type_spec <- .build_type_spec(sim_variables_metadata)
    data <- .parse_columns(data, type_spec, col_types = col_types)
  }

  # decode age
  if (isTRUE(decode_age) && "IDADE" %in% names(data)) {
    age_col <- .sim_decode_age(data$IDADE, data$year)
    idade_pos <- which(names(data) == "IDADE")
    if (length(idade_pos) == 1) {
      data <- tibble::add_column(data, age_years = age_col, .after = idade_pos)
    } else {
      data$age_years <- age_col
    }
  }

  # include age_years in select_cols for eager path
  if (isTRUE(decode_age) && "IDADE" %in% (vars %||% character(0))) {
    lazy_select <- unique(c(lazy_select, "age_years"))
  }

  list(data = data, lazy_select = lazy_select)
}

#' Pre-download lazy return for SIM
#'
#' Like `.try_lazy_cache()`, but completeness is checked per year with the
#' states that have a file in that year (no Tocantins before 1989), and per
#' year only for the national fetal file.
#' @noRd
.sim_try_lazy_cache <- function(
  lazy,
  backend,
  cache_dir,
  dataset_name,
  filters,
  select_cols,
  parse = FALSE,
  type = "DO",
  row_filters = list()
) {
  if (!isTRUE(lazy)) {
    return(NULL)
  }
  complete <- all(vapply(
    filters$year,
    function(y) {
      wanted <- if (type == "DOFET") {
        list(year = y)
      } else {
        list(
          year = y,
          uf_source = intersect(filters$uf_source, .sim_ufs_in_year(y))
        )
      }
      .cache_has_partitions(cache_dir, dataset_name, wanted)
    },
    logical(1)
  ))
  if (!complete) {
    return(NULL)
  }
  if (isTRUE(parse)) {
    cli::cli_inform("{.arg parse} is ignored when {.arg lazy} is TRUE.")
  }
  backend <- match.arg(backend, c("arrow", "duckdb"))
  .lazy_return(
    cache_dir,
    dataset_name,
    backend,
    filters = filters,
    select_cols = select_cols,
    row_filters = row_filters
  )
}

# --- main sim_data() function ------------------------------------------------

#' Download SIM Mortality Microdata
#'
#' Downloads and returns mortality microdata from DATASUS FTP.
#' Each row represents one death record (Declaracao de Obito): non-fetal
#' deaths (`type = "DO"`, the default) or fetal deaths
#' (`type = "DOFET"`), from 1979 on.
#' Data is downloaded as compressed .dbc files, decompressed internally, and
#' returned as a tibble.
#'
#' @param year Integer. Year(s) of the data. Required. See [sim_years()].
#' @param vars Character vector. Variables to keep. If NULL (default),
#'   returns all available variables. Use [sim_variables()] to see
#'   available variables.
#' @param uf Character. Two-letter state abbreviation(s) to download.
#'   If NULL (default), downloads all 27 states.
#'   Example: `"SP"`, `c("SP", "RJ")`.
#' @param cause Character. Code pattern(s) to filter by underlying cause of
#'   death (`CAUSABAS`). Supports partial matching (prefix).
#'   If NULL (default), returns all causes. Codes are CID-10 from 1996
#'   (example: `"I21"`, infarct; `"C"`, all neoplasms) and CID-9 in
#'   1979-1995 (four digits, no letter; example: `"410"`, infarct).
#' @param decode_age Logical. If TRUE (default), adds a numeric column
#'   `age_years` with age in years decoded from the `IDADE` variable
#'   (non-fetal deaths only).
#' @param parse Logical. If TRUE (default), converts columns to
#'   appropriate types (integer, double, Date) based on the variable
#'   metadata. Use [sim_variables()] to see the target type for each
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
#'   read preliminary years too (see [sim_years()] with
#'   `status = "preliminary"`).
#' @param type Character. `"DO"` (default) for non-fetal deaths, read from
#'   one file per state; `"DOFET"` for fetal deaths, which DATASUS publishes
#'   as one national file per year (`uf` then filters by state of
#'   residence after the download).
#'
#' @return A tibble with mortality microdata. Includes columns `year`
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
#' For non-fetal deaths, `uf_source` is the state of the file, which is the
#' state of residence; for fetal deaths it comes from the municipality of
#' residence (`CODMUNRES`, or `MUNIRES` before 1996).
#'
#' ## 1979-1995 (CID-9 era)
#' Before 1996 the files follow another layout, returned as published:
#' the cause of death is CID-9, and several columns have other names
#' (`DATAOBITO`, `DATANASC`, `MUNIRES`, `MUNIOCOR`, `ESTCIVIL`,
#' `INSTRUCAO`, `PESONASC` instead of `DTOBITO`, `DTNASC`, `CODMUNRES`,
#' `CODMUNOCOR`, `ESTCIV`, `ESC`, `PESO`). `DATAOBITO` is `yymmdd` and the
#' day is often `00` (not recorded), so it stays character. Codes of
#' categorical columns may differ from those in [sim_dictionary()], which
#' describes the CID-10 layout. Tocantins starts in 1989. Deaths with
#' unknown state of residence in 1995 (a separate DATASUS file) are not
#' read, as they are not in the TabNet totals.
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
#' @family sim
#'
#' @seealso [censo_populacao()] for population denominators to calculate
#'   mortality rates.
#'
#' @examplesIf interactive()
#' # all deaths in Acre, 2022
#' ac_2022 <- sim_data(year = 2022, uf = "AC")
#'
#' # deaths by infarct in Sao Paulo, 2020-2022
#' infarct_sp <- sim_data(year = 2020:2022, uf = "SP", cause = "I21")
#'
#' # only key variables, Rio de Janeiro, 2022
#' sim_data(year = 2022, uf = "RJ",
#'          vars = c("DTOBITO", "SEXO", "IDADE",
#'                   "RACACOR", "CODMUNRES", "CAUSABAS"))
#'
#' # fetal deaths of residents of Sergipe, 2022
#' sim_data(year = 2022, uf = "SE", type = "DOFET")
#'
#' # CID-9 era: acute myocardial infarction (410) in Acre, 1990
#' sim_data(year = 1990, uf = "AC", cause = "410")
#'
#' # preliminary data (may still be rewritten by the Ministry of Health)
#' sim_data(year = max(sim_years("preliminary")), uf = "AC",
#'          preliminary = TRUE)
sim_data <- function(
  year,
  vars = NULL,
  uf = NULL,
  cause = NULL,
  decode_age = TRUE,
  parse = TRUE,
  col_types = NULL,
  cache = TRUE,
  cache_dir = NULL,
  lazy = FALSE,
  backend = c("arrow", "duckdb"),
  preliminary = FALSE,
  type = c("DO", "DOFET")
) {
  # validate inputs
  type <- match.arg(type)
  year <- .sim_validate_year(year)
  prelim_years <- year[.sim_is_preliminary(year)]
  if (length(prelim_years) > 0) {
    # plural forms built here: a numeric {.val} would reset cli's quantity
    plural <- length(prelim_years) > 1
    noun <- if (plural) "Years" else "Year"
    verb <- if (plural) "are" else "is"
    pronoun <- if (plural) "them" else "it"
    if (!isTRUE(preliminary)) {
      cli::cli_abort(c(
        "{noun} {.val {prelim_years}} {verb} preliminary in SIM.",
        "i" = "Use {.code preliminary = TRUE} to read preliminary data."
      ))
    }
    cli::cli_inform(c(
      "!" = "{noun} {.val {prelim_years}} {verb} preliminary: the Ministry \\
             of Health may rewrite {pronoun} without notice."
    ))
  }
  if (!is.null(uf)) {
    uf <- .sim_validate_uf(uf)
  }
  if (!is.null(vars)) {
    .sim_validate_vars(vars)
  }
  if (
    !is.null(uf) && type == "DO" && "TO" %in% toupper(uf) && any(year < 1989L)
  ) {
    cli::cli_inform(c(
      "i" = "Tocantins was created in 1988; its SIM files start in 1989."
    ))
  }
  if (!is.null(cause) && any(year <= 1995L)) {
    cli::cli_inform(c(
      "i" = "Causes are CID-9 codes in 1979-1995 and CID-10 from 1996: \\
             {.arg cause} is matched as given in each year."
    ))
  }

  # determine UFs to download
  target_ufs <- if (!is.null(uf)) toupper(uf) else sim_uf_list

  # compute lazy args
  cache_dir_resolved <- .sim_cache_dir(cache_dir)
  dataset_name <- if (type == "DOFET") "sim_fetal_data" else "sim_data"
  lazy_filters <- list(
    year = year,
    # the national fetal file keeps every state unless `uf` was given
    uf_source = if (type == "DOFET" && is.null(uf)) NULL else target_ufs
  )
  lazy_select <- if (!is.null(vars)) {
    unique(c("year", "uf_source", vars))
  } else {
    NULL
  }

  # the cause filter must reach the lazy query too: it reads the cache
  lazy_rows <- list(CAUSABAS = cause)

  # pre-download lazy check
  ds <- .sim_try_lazy_cache(
    lazy,
    backend,
    cache_dir_resolved,
    dataset_name,
    lazy_filters,
    lazy_select,
    parse = parse,
    type = type,
    row_filters = lazy_rows
  )
  if (!is.null(ds)) {
    return(ds)
  }

  # download, post-process, return
  # fetal deaths have no age: IDADE is empty or zero in those files
  if (type == "DOFET") {
    decode_age <- FALSE
  }
  dl <- .sim_download_loop(
    year,
    target_ufs,
    cache,
    cache_dir,
    type = type,
    uf_requested = if (!is.null(uf)) toupper(uf)
  )
  pp <- .sim_post_process(
    dl$data,
    cause,
    decode_age,
    parse,
    col_types,
    lazy,
    vars,
    lazy_select
  )

  .data_return(
    pp$data,
    lazy,
    backend,
    cache_dir_resolved,
    dataset_name,
    lazy_filters,
    pp$lazy_select,
    dl$failed_labels,
    "SIM",
    row_filters = lazy_rows
  )
}


#' Show SIM Cache Status
#'
#' Shows information about cached SIM data files.
#'
#' @param cache_dir Character. Cache directory path. Default:
#'   `tools::R_user_dir("healthbR", "cache")`.
#'
#' @return A tibble with cache file information (invisibly).
#'
#' @export
#' @family sim
#'
#' @examples
#' sim_cache_status()
sim_cache_status <- function(cache_dir = NULL) {
  .cache_status("sim", "SIM", .sim_cache_dir(cache_dir))
}


#' Clear SIM Cache
#'
#' Deletes cached SIM data files.
#'
#' @param cache_dir Character. Cache directory path. Default:
#'   `tools::R_user_dir("healthbR", "cache")`.
#'
#' @return Invisible NULL.
#'
#' @export
#' @family sim
#'
#' @examplesIf interactive()
#' sim_clear_cache()
sim_clear_cache <- function(cache_dir = NULL) {
  .clear_cache("sim", "SIM", .sim_cache_dir(cache_dir))
}
