# sinan functions for healthbR package
# functions to access notifiable diseases data from the SINAN (Sistema de
# Informacao de Agravos de Notificacao) via DATASUS FTP

# ============================================================================
# internal validation functions
# ============================================================================

#' Expand a range string of `sinan_valid_diseases` ("2007-2013 2015-2018")
#' @noRd
.sinan_expand_years <- function(ranges) {
  parts <- strsplit(strsplit(ranges, " ", fixed = TRUE)[[1]], "-", fixed = TRUE)
  years <- lapply(parts, function(p) {
    p <- as.integer(p)
    seq.int(p[1], p[length(p)])
  })
  as.integer(unlist(years))
}


#' Validate SINAN year parameter for a disease
#' @noRd
.sinan_validate_year <- function(year, status = "all", disease = "DENG") {
  .validate_year(
    year,
    sinan_years(status = status, disease = disease),
    years_fn_hint = stringr::str_c(
      "sinan_years(status = 'all', disease = '",
      disease,
      "')"
    )
  )
}


#' Validate SINAN disease parameter
#'
#' Codes that repeat another disease are replaced by it, with a message.
#' @noRd
.sinan_validate_disease <- function(disease) {
  if (!is.character(disease) || length(disease) != 1 || is.na(disease)) {
    cli::cli_abort("{.arg disease} must be a single disease code.")
  }
  disease <- toupper(disease)

  if (disease %in% names(sinan_disease_aliases)) {
    alias <- disease
    disease <- sinan_disease_aliases[[alias]]
    cli::cli_inform(c(
      "i" = "Using {.val {disease}}, the code of {.val {alias}} in SINAN."
    ))
  }
  if (disease == "FEAM") {
    cli::cli_abort("DATASUS does not publish a SINAN file for yellow fever.")
  }

  valid_codes <- sinan_valid_diseases$code
  if (!disease %in% valid_codes) {
    cli::cli_abort(c(
      "Invalid disease code: {.val {disease}}.",
      "i" = "Valid codes: {.val {valid_codes}}",
      "i" = "Use {.code sinan_diseases()} to see all available diseases."
    ))
  }

  disease
}


#' Validate SINAN vars parameter (warning only)
#' @noRd
.sinan_validate_vars <- function(vars, disease = "DENG") {
  known_vars <- .type_rows(sinan_all_variables_metadata, disease)$variable
  invalid <- vars[!vars %in% known_vars]

  if (length(invalid) > 0) {
    cli::cli_warn(c(
      "Variable(s) {.val {invalid}} not in known SINAN variables of {disease}.",
      "i" = "Use {.code sinan_variables(\"{disease}\")} to see available variables.",
      "i" = "Proceeding anyway (variables will be dropped if not found)."
    ))
  }
}


# ============================================================================
# internal helper functions
# ============================================================================

#' Is a SINAN year preliminary for a disease?
#' @noRd
.sinan_is_preliminary <- function(year, disease) {
  as.integer(year) %in% sinan_years("preliminary", disease)
}


#' Disease code in the file name
#'
#' The 2024 file of acute flaccid paralysis exists as PFAN and, rewritten
#' later, as PFA. TabNet counts the PFA files from 2024 on.
#' @noRd
.sinan_file_code <- function(year, disease) {
  if (disease == "PFAN" && year >= 2024L) "PFA" else disease
}


#' Build FTP URL for SINAN .dbc file
#' @noRd
.sinan_build_ftp_url <- function(year, disease) {
  year <- as.integer(year)
  disease <- toupper(disease)

  subdir <- if (.sinan_is_preliminary(year, disease)) {
    "PRELIM"
  } else if (year %in% sinan_years("final", disease)) {
    "FINAIS"
  } else {
    cli::cli_abort("Year {.val {year}} not available in SINAN for {disease}.")
  }

  stringr::str_c(
    "ftp://ftp.datasus.gov.br/dissemin/publicos/SINAN/DADOS/",
    subdir,
    "/",
    .sinan_file_code(year, disease),
    "BR",
    sprintf("%02d", year %% 100L),
    ".dbc"
  )
}


#' Cache dataset of a disease
#'
#' One dataset per disease: in a single one, a lazy query would show the
#' columns of every disease in the cache. It also leaves behind the
#' "sinan_data" of version 0.4.0, where preliminary years had no mark.
#' @noRd
.sinan_dataset <- function(disease) {
  stringr::str_c("sinan_", tolower(disease), "_data")
}


#' Get/create SINAN cache directory
#' @noRd
.sinan_cache_dir <- function(cache_dir = NULL) {
  .module_cache_dir("sinan", cache_dir)
}


#' Download and read a SINAN .dbc file for one disease/year
#'
#' Returns a tibble with `year` and `disease` columns already added.
#' Uses partitioned cache (Hive-style) when arrow is available, with
#' flat cache as migration fallback.
#'
#' @noRd
.sinan_download_and_read <- function(
  year,
  disease,
  cache = TRUE,
  cache_dir = NULL
) {
  cache_dir <- .sinan_cache_dir(cache_dir)
  dataset_name <- .sinan_dataset(disease)
  target_year <- as.integer(year)
  target_disease <- disease
  keys <- list(disease = target_disease, year = target_year)

  # 1. check partitioned cache first (preferred path). A partition written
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
  url <- .sinan_build_ftp_url(year, disease)
  temp_dbc <- tempfile(fileext = ".dbc")
  on.exit(if (file.exists(temp_dbc)) file.remove(temp_dbc), add = TRUE)

  cli::cli_inform(c(
    "i" = "Downloading SINAN data: {disease} {year}..."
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
  data$disease <- target_disease
  cols <- names(data)
  data <- data[, c("year", "disease", setdiff(cols, c("year", "disease")))]

  # 4. write to partitioned cache
  if (isTRUE(cache)) {
    .cache_append_partitioned(
      data,
      cache_dir,
      dataset_name,
      c("disease", "year")
    )
    .cache_mark_preliminary(
      cache_dir,
      dataset_name,
      keys,
      .sinan_is_preliminary(target_year, target_disease)
    )
  }

  data
}


#' Rewrite dates stored as text to ISO (yyyy-mm-dd)
#'
#' Most files store dates as DBF dates, read as yyyy-mm-dd. Two layouts do
#' not: hantavirus up to 2006 (yyyymmdd, "0" when empty) and the transfer
#' dates of the 2022-2023 foodborne outbreaks (m/d/yyyy). Other values are
#' left as they are, and become NA when parsed.
#' @noRd
.sinan_iso_dates <- function(data, columns) {
  for (col in intersect(columns, names(data))) {
    x <- data[[col]]
    digits <- grepl("^[0-9]{8}$", x)
    x[digits] <- sub("^(.{4})(.{2})(.{2})$", "\\1-\\2-\\3", x[digits])
    slashes <- grepl("^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$", x)
    x[slashes] <- format(as.Date(x[slashes], format = "%m/%d/%Y"))
    data[[col]] <- x
  }
  data
}


#' Return a lazy query when every requested year is cached as final
#' @noRd
.sinan_try_lazy_cache <- function(
  lazy,
  backend,
  cache_dir,
  filters,
  select_cols,
  parse = FALSE
) {
  dataset_name <- .sinan_dataset(filters$disease)
  if (
    !isTRUE(lazy) || !.cache_has_partitions(cache_dir, dataset_name, filters)
  ) {
    return(NULL)
  }
  .try_lazy_cache(
    lazy,
    backend,
    cache_dir,
    dataset_name,
    filters,
    select_cols,
    parse = parse
  )
}


# ============================================================================
# exported functions
# ============================================================================

#' List Available SINAN Years
#'
#' Returns an integer vector with the years for which microdata of a
#' notifiable disease are available from DATASUS FTP.
#'
#' @param status Character. Filter by data status. One of:
#'   \itemize{
#'     \item \code{"final"}: Definitive data only (default).
#'     \item \code{"preliminary"}: Preliminary data only.
#'     \item \code{"all"}: All available data (definitive + preliminary).
#'   }
#' @param disease Character. Disease code. Default: \code{"DENG"} (dengue).
#'   See [sinan_diseases()].
#'
#' @details
#' Each disease closes its years on its own schedule: in December 2026
#' dengue was final up to 2025 and tuberculosis up to 2019. Some diseases
#' (AIDS, HIV, viral hepatitis, syphilis and others) have only preliminary
#' files, so their final years are an empty vector.
#'
#' @return An integer vector of available years.
#'
#' @export
#' @family sinan
#'
#' @examples
#' sinan_years()
#' sinan_years(status = "all")
#' sinan_years(status = "preliminary", disease = "TUBE")
sinan_years <- function(status = "final", disease = "DENG") {
  status <- match.arg(status, c("final", "preliminary", "all"))
  disease <- .sinan_validate_disease(disease)

  row <- sinan_valid_diseases[sinan_valid_diseases$code == disease, ]
  final <- .sinan_expand_years(row$final)
  preliminary <- .sinan_expand_years(row$preliminary)
  switch(
    status,
    "final" = final,
    "preliminary" = preliminary,
    "all" = sort(c(final, preliminary))
  )
}


#' SINAN Module Information
#'
#' Displays information about the Notifiable Diseases Information System (SINAN),
#' including data sources, available years, diseases, and usage guidance.
#'
#' @return A list with module information (invisibly).
#'
#' @export
#' @family sinan
#'
#' @examples
#' sinan_info()
sinan_info <- function() {
  n_diseases <- nrow(sinan_valid_diseases)
  years <- unlist(lapply(
    c(sinan_valid_diseases$final, sinan_valid_diseases$preliminary),
    .sinan_expand_years
  ))

  cli::cli_h1(
    "SINAN \u2014 Sistema de Informa\u00e7\u00e3o de Agravos de Notifica\u00e7\u00e3o"
  )

  cli::cli_text("")
  cli::cli_text("Fonte:          Minist\u00e9rio da Sa\u00fade / DATASUS")
  cli::cli_text("Acesso:         FTP DATASUS")
  cli::cli_text("Cobertura:      Nacional (um arquivo por agravo por ano)")
  cli::cli_text(
    "Agravos:        {n_diseases} doen\u00e7as e agravos de notifica\u00e7\u00e3o"
  )

  cli::cli_h2("Dados dispon\u00edveis")
  cli::cli_bullets(c(
    "*" = "{.fun sinan_data}: Microdados de agravos notific\u00e1veis",
    " " = "  Anos: {min(years)}\u2013{max(years)}, conforme o agravo",
    "*" = "{.fun sinan_years}: Anos definitivos e preliminares de cada agravo",
    "*" = "{.fun sinan_diseases}: Lista de agravos dispon\u00edveis",
    "*" = "{.fun sinan_variables}: Lista de vari\u00e1veis dispon\u00edveis",
    "*" = "{.fun sinan_dictionary}: Dicion\u00e1rio completo com categorias"
  ))

  cli::cli_h2("Agravos mais comuns")
  cli::cli_text("  DENG    Dengue")
  cli::cli_text("  CHIK    Chikungunya")
  cli::cli_text("  ZIKA    Zika")
  cli::cli_text("  TUBE    Tuberculose")
  cli::cli_text("  HANS    Hansen\u00edase")
  cli::cli_text("  HEPA    Hepatites virais")
  cli::cli_text("  SIFA    S\u00edfilis adquirida")

  cli::cli_h2("Vari\u00e1veis-chave")
  cli::cli_text("  DT_NOTIFIC  Data da notifica\u00e7\u00e3o")
  cli::cli_text("  ID_AGRAVO   C\u00f3digo do agravo (CID-10)")
  cli::cli_text("  ID_MUNICIP  Munic\u00edpio de notifica\u00e7\u00e3o (IBGE)")
  cli::cli_text("  CS_SEXO     Sexo")
  cli::cli_text("  NU_IDADE_N  Idade (codificada)")
  cli::cli_text("  CS_RACA     Ra\u00e7a/cor")
  cli::cli_text("  CLASSI_FIN  Classifica\u00e7\u00e3o final")
  cli::cli_text("  EVOLUCAO    Evolu\u00e7\u00e3o do caso")

  cli::cli_text("")
  cli::cli_alert_info(
    "Arquivos s\u00e3o nacionais. Filtre por UF usando SG_UF_NOT ou ID_MUNICIP."
  )

  invisible(list(
    name = "SINAN - Sistema de Informa\u00e7\u00e3o de Agravos de Notifica\u00e7\u00e3o",
    source = "DATASUS FTP",
    final_years = sinan_available_years$final,
    preliminary_years = sinan_available_years$preliminary,
    n_diseases = n_diseases,
    n_variables = length(unique(sinan_all_variables_metadata$variable)),
    url = "ftp://ftp.datasus.gov.br/dissemin/publicos/SINAN/"
  ))
}


#' List Available SINAN Diseases
#'
#' Returns a tibble with all notifiable diseases (agravos) available in SINAN,
#' including codes, names, descriptions and the years of each one.
#'
#' @param search Character. Optional search term to filter diseases by
#'   code, name, or description. Case-insensitive and accent-insensitive.
#'
#' @return A tibble with columns: code, name, description, final and
#'   preliminary (the years with definitive and with preliminary files, such
#'   as \code{"2007-2022"}; empty when there are none).
#'
#' @export
#' @family sinan
#'
#' @examples
#' sinan_diseases()
#' sinan_diseases(search = "dengue")
#' sinan_diseases(search = "sifilis")
sinan_diseases <- function(search = NULL) {
  result <- sinan_valid_diseases

  result <- .search_metadata(result, search, c("code", "name", "description"))

  result
}


#' List SINAN Variables
#'
#' Returns a tibble with the variables in the SINAN files of a disease,
#' including descriptions and value types.
#'
#' @param disease Character. Disease code. Default: \code{"DENG"} (dengue).
#'   See [sinan_diseases()].
#' @param search Character. Optional search term to filter variables by
#'   name or description. Case-insensitive and accent-insensitive.
#'
#' @details
#' Each disease has its own investigation form, so most variables are
#' specific to it. The list covers every year published for the disease:
#' files up to 2006 have other names for several columns (see
#' [sinan_data()]). Descriptions come from the data dictionaries and the
#' TabWin package of the Ministry of Health. The columns that neither
#' describes say so (search for "sem descricao").
#'
#' @return A tibble with columns: variable, description, type, section.
#'
#' @export
#' @family sinan
#'
#' @examples
#' sinan_variables()
#' sinan_variables(search = "sexo")
#' sinan_variables(disease = "TUBE", search = "tratamento")
sinan_variables <- function(disease = "DENG", search = NULL) {
  disease <- .sinan_validate_disease(disease)
  result <- .type_rows(sinan_all_variables_metadata, disease)

  result <- .search_metadata(result, search, c("variable", "description"))

  result
}


#' SINAN Data Dictionary
#'
#' Returns a tibble with the codes and labels of the categorical variables of
#' a disease, from the code tables DATASUS publishes for TabWin.
#'
#' @param variable Character. If provided, returns dictionary for a specific
#'   variable only. Default: NULL (returns all variables).
#' @param disease Character. Disease code. Default: \code{"DENG"} (dengue).
#'   See [sinan_diseases()].
#'
#' @details
#' The same code means different things in different diseases.
#' \code{CLASSI_FIN} \code{"2"} is a discarded case in most of them, but a
#' case confirmed by clinical and epidemiological criteria in viral
#' hepatitis; in dengue and chikungunya, discarded cases are \code{"5"}.
#' Always pass the disease of the data being read.
#'
#' The tables describe the forms in use since 2007. In dengue, confirmed
#' cases are \code{CLASSI_FIN} 10 to 12 since 2014. Until 2013 they are 1 to
#' 4, and some files also have a few 10 to 12, so select both sets.
#' \code{CRITERIO} \code{"3"} meant clinical criterion until 2010.
#' In \code{NU_IDADE_N} the first digit is the unit and the other three the
#' amount: \code{"4025"} is 25 years.
#'
#' @return A tibble with columns: variable, description, code, label.
#'
#' @export
#' @family sinan
#'
#' @examples
#' sinan_dictionary("CLASSI_FIN")
#' sinan_dictionary("CLASSI_FIN", disease = "HEPA")
#' sinan_dictionary(disease = "TUBE")
sinan_dictionary <- function(variable = NULL, disease = "DENG") {
  disease <- .sinan_validate_disease(disease)
  result <- .type_rows(sinan_dictionary_data, disease)

  if (!is.null(variable)) {
    variable <- toupper(variable)
    result <- result[result$variable %in% variable, ]

    if (nrow(result) == 0) {
      cli::cli_warn(c(
        "Variable {.val {variable}} not found in SINAN dictionary of {disease}.",
        "i" = "Use {.code sinan_dictionary(disease = \"{disease}\")} to see \\
               all available variables."
      ))
    }
  }

  result
}


#' Download SINAN Notifiable Disease Microdata
#'
#' Downloads and returns notifiable disease microdata from DATASUS FTP.
#' Each row represents one notification record (Ficha de Notificacao).
#' Data is downloaded as national .dbc files (one file per disease per year),
#' decompressed internally, and returned as a tibble.
#'
#' @param year Integer. Year(s) of the data. Required. See [sinan_years()]
#'   for the years of each disease.
#' @param disease Character. Disease code to download. Default: `"DENG"`
#'   (Dengue). Use [sinan_diseases()] to see all available codes.
#' @param vars Character vector. Variables to keep. If NULL (default),
#'   returns all available variables. Use [sinan_variables()] to see
#'   available variables.
#' @param parse Logical. If TRUE (default), converts columns to
#'   appropriate types (integer, double, Date) based on the variable
#'   metadata. Use [sinan_variables()] to see the target type for each
#'   variable. Set to FALSE for backward-compatible all-character output.
#' @param col_types Named list. Override the default type for specific
#'   columns. Names are column names, values are type strings:
#'   \code{"character"}, \code{"integer"}, \code{"double"},
#'   \code{"date_dmy"}, \code{"date_ymd"}, \code{"date_ym"}, \code{"date"}.
#'   Example: \code{list(DT_NOTIFIC = "character")} to keep DT_NOTIFIC as character.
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
#' @param preliminary Logical. If FALSE (default), only final years are
#'   accepted and asking for a preliminary year is an error. Set to TRUE to
#'   read preliminary years too (see [sinan_years()] with
#'   `status = "preliminary"`).
#'
#' @return A tibble with notifiable disease microdata. Includes columns
#'   `year` and `disease` to identify the source when multiple years are
#'   combined.
#'
#' @details
#' SINAN files are national (not per-state). Each file contains all
#' notifications for a given disease in a given year across all of Brazil.
#' To filter by state, use the `SG_UF_NOT` (IBGE code of the state of
#' notification, such as `"35"`) or `ID_MUNICIP` (municipality code) columns
#' after download.
#'
#' Rows are notifications, not confirmed cases: most files include
#' discarded and inconclusive ones (the dengue files have the inconclusive
#' but not the discarded ones). Use `CLASSI_FIN` with the labels of
#' [sinan_dictionary()] for the same disease to select cases.
#'
#' ## Preliminary years
#' The Ministry of Health closes the years of each disease on its own
#' schedule, and rewrites the preliminary files without notice. Some
#' diseases (AIDS, HIV, viral hepatitis, syphilis, varicella and others)
#' have only preliminary files. Preliminary years are read only with
#' `preliminary = TRUE`; they are always downloaded again (the cache never
#' serves them), and a partition cached while a year was preliminary is
#' downloaded again once the year turns final.
#'
#' ## Files up to 2006
#' Dengue, Chagas disease, hantavirus, both leishmaniases, leptospirosis and
#' malaria have files from before SINAN NET, in another layout, returned as
#' published: several columns have other names (`NU_IDADE`, `CS_ESCOLAR`,
#' `CON_EVOLUC`, `CON_CRITER`, `CON_DT_OBI` instead of `NU_IDADE_N`,
#' `CS_ESCOL_N`, `EVOLUCAO`, `CRITERIO`, `DT_OBITO`) and codes may differ
#' from those in [sinan_dictionary()].
#'
#' Data is downloaded from DATASUS FTP as .dbc files. The .dbc format is
#' decompressed internally using vendored C code from the blast library.
#' No external dependencies are required.
#'
#' ## Parallel downloads
#' When downloading multiple files (e.g., several years or diseases), install
#' \pkg{furrr} and \pkg{future} and set a parallel plan to speed up downloads:
#' `future::plan(future::multisession, workers = 4)`. See
#' `vignette("healthbR")` for details.
#'
#' @export
#' @family sinan
#'
#' @examplesIf interactive()
#' # dengue notifications, 2022
#' dengue_2022 <- sinan_data(year = 2022)
#'
#' # tuberculosis, 2018-2019
#' tb <- sinan_data(year = 2018:2019, disease = "TUBE")
#'
#' # viral hepatitis has only preliminary files
#' hepatitis <- sinan_data(year = 2022, disease = "HEPA", preliminary = TRUE)
#'
#' # only key variables
#' sinan_data(year = 2022, disease = "DENG",
#'            vars = c("DT_NOTIFIC", "CS_SEXO", "NU_IDADE_N",
#'                     "CS_RACA", "ID_MUNICIP", "CLASSI_FIN"))
sinan_data <- function(
  year,
  disease = "DENG",
  vars = NULL,
  parse = TRUE,
  col_types = NULL,
  cache = TRUE,
  cache_dir = NULL,
  lazy = FALSE,
  backend = c("arrow", "duckdb"),
  preliminary = FALSE
) {
  # validate inputs
  disease <- .sinan_validate_disease(disease)
  year <- .sinan_validate_year(year, disease = disease)
  prelim_years <- year[.sinan_is_preliminary(year, disease)]
  if (length(prelim_years) > 0) {
    # plural forms built here: a numeric {.val} would reset cli's quantity
    plural <- length(prelim_years) > 1
    noun <- if (plural) "Years" else "Year"
    verb <- if (plural) "are" else "is"
    pronoun <- if (plural) "them" else "it"
    if (!isTRUE(preliminary)) {
      cli::cli_abort(c(
        "{noun} {.val {prelim_years}} {verb} preliminary in SINAN for {disease}.",
        "i" = "Use {.code preliminary = TRUE} to read preliminary data."
      ))
    }
    cli::cli_inform(c(
      "!" = "{noun} {.val {prelim_years}} {verb} preliminary: the Ministry \\
             of Health may rewrite {pronoun} without notice."
    ))
  }
  if (!is.null(vars)) {
    .sinan_validate_vars(vars, disease)
  }

  # compute lazy args once
  cache_dir_resolved <- .sinan_cache_dir(cache_dir)
  lazy_filters <- list(year = year, disease = disease)
  lazy_select <- if (!is.null(vars)) {
    unique(c("year", "disease", vars))
  } else {
    NULL
  }

  # pre-download lazy check
  ds <- .sinan_try_lazy_cache(
    lazy,
    backend,
    cache_dir_resolved,
    lazy_filters,
    lazy_select,
    parse = parse
  )
  if (!is.null(ds)) {
    return(ds)
  }

  n_years <- length(year)
  if (n_years > 1) {
    cli::cli_inform(c(
      "i" = "Downloading {n_years} file(s) ({disease}, {n_years} year(s))..."
    ))
  }

  # download and read each year
  labels <- paste(disease, year)

  results <- .map_parallel(
    year,
    .delay = 0.5,
    .progress = "Downloading",
    function(yr) {
      tryCatch(
        {
          .sinan_download_and_read(
            yr,
            disease,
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
      "No data could be downloaded for the requested year(s)/disease."
    )
  }

  results <- dplyr::bind_rows(results)

  # parse column types
  if (isTRUE(parse) && !isTRUE(lazy)) {
    type_spec <- .build_type_spec(
      .type_rows(sinan_all_variables_metadata, disease)
    )
    dates <- setdiff(names(type_spec)[type_spec == "date"], names(col_types))
    results <- .sinan_iso_dates(results, dates)
    results <- .parse_columns(results, type_spec, col_types = col_types)
  }

  .data_return(
    results,
    lazy,
    backend,
    cache_dir_resolved,
    .sinan_dataset(disease),
    lazy_filters,
    lazy_select,
    failed_labels,
    "SINAN"
  )
}


#' Show SINAN Cache Status
#'
#' Shows information about cached SINAN data files.
#'
#' @param cache_dir Character. Cache directory path. Default:
#'   `tools::R_user_dir("healthbR", "cache")`.
#'
#' @return A tibble with cache file information (invisibly).
#'
#' @export
#' @family sinan
#'
#' @examples
#' sinan_cache_status()
sinan_cache_status <- function(cache_dir = NULL) {
  .cache_status("sinan", "SINAN", .sinan_cache_dir(cache_dir))
}


#' Clear SINAN Cache
#'
#' Deletes cached SINAN data files.
#'
#' @param cache_dir Character. Cache directory path. Default:
#'   `tools::R_user_dir("healthbR", "cache")`.
#'
#' @return Invisible NULL.
#'
#' @export
#' @family sinan
#'
#' @examplesIf interactive()
#' sinan_clear_cache()
sinan_clear_cache <- function(cache_dir = NULL) {
  .clear_cache("sinan", "SINAN", .sinan_cache_dir(cache_dir))
}
