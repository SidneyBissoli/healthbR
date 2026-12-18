# sia functions for healthbR package
# functions to access outpatient production microdata from the SIA (Sistema de
# Informacoes Ambulatoriais) via DATASUS FTP

# ============================================================================
# internal validation functions
# ============================================================================

#' Validate SIA year parameter
#' @noRd
.sia_validate_year <- function(year, status = "all") {
  .validate_year(
    year,
    sia_years(status = status),
    years_fn_hint = "sia_years(status = 'all')"
  )
}

#' Validate SIA UF parameter
#' @noRd
.sia_validate_uf <- function(uf) {
  .validate_uf(uf, sia_uf_list)
}


#' Validate SIA type parameter
#' @noRd
.sia_validate_type <- function(type) {
  type <- toupper(type)
  valid_codes <- sia_valid_types$code

  if (!type %in% valid_codes) {
    cli::cli_abort(c(
      "Invalid SIA type: {.val {type}}.",
      "i" = "Valid types: {.val {valid_codes}}",
      "i" = "Use {.code sia_info()} to see type descriptions."
    ))
  }

  type
}


#' Validate that a file type has files in the years asked
#'
#' Before 2008 the folder has PA files only.
#' @noRd
.sia_validate_type_year <- function(type, year) {
  if (type != "PA" && any(year < 2008L)) {
    cli::cli_abort(c(
      "SIA type {.val {type}} has no files before 2008.",
      "i" = "Only {.val PA} is available from July 1994 to December 2007."
    ))
  }
}


#' Validate the procedure filter against the years asked
#'
#' The codes changed in 1999-11 and again in 2008 (SIGTAP), so one pattern
#' does not select the same procedures on both sides.
#' @noRd
.sia_validate_procedure <- function(procedure, year) {
  if (is.null(procedure) || all(year >= 2008L)) {
    return(invisible(NULL))
  }
  if (any(year >= 2008L)) {
    cli::cli_abort(c(
      "{.arg procedure} cannot filter years before and after 2008 together.",
      "x" = "The codes are SIGTAP from 2008 on and another table before it.",
      "i" = "Call {.fun sia_data} once for each period."
    ))
  }
  if (any(year <= 1999L)) {
    cli::cli_inform(c(
      "i" = "Procedure codes have 3 digits until October 1999 and 7 digits \\
             from November 1999 to 2007: {.arg procedure} is matched as \\
             given in each month.",
      "i" = "See {.code sia_dictionary(\"PA_CODPRO\", year = 2007)}."
    ))
  }
  invisible(NULL)
}


#' Validate SIA vars parameter (warning only)
#' @noRd
.sia_validate_vars <- function(vars, type = "PA", year = 2008L) {
  layouts <- unique(.sia_layout(type, year))
  known_vars <- unlist(lapply(layouts, function(x) {
    .type_rows(sia_variables_metadata, x)$variable
  }))
  invalid <- vars[!vars %in% known_vars]

  if (length(invalid) > 0) {
    cli::cli_warn(c(
      "Variable(s) {.val {invalid}} not in known SIA variables of type {type}.",
      "i" = "Use {.code sia_variables(type = \"{type}\")} to see available variables.",
      "i" = "Proceeding anyway (variables will be dropped if not found)."
    ))
  }
}


# types whose main diagnosis is never filled: 0000 in every record of the files
# checked from 2008 to 2026, and no CID-10 for the same APACs in type PA either
sia_no_diagnosis <- c("AB", "ABO", "ACF", "AMP", "ATD")

#' Validate the diagnosis filter against the file type
#' @noRd
.sia_validate_diagnosis <- function(
  diagnosis,
  type,
  year = 2008L,
  month = 1L:12L
) {
  if (is.null(diagnosis)) {
    return(invisible(NULL))
  }
  # the column of the PA files starts in 1999-07 and is filled in every state
  # from 1999-11 on (none in 1999-07, six states in 1999-10)
  months <- outer(year * 100L, month, "+")
  if (all(months < 199907L)) {
    cli::cli_abort(c(
      "The SIA files have no diagnosis before July 1999.",
      "i" = "Filter by {.arg procedure}, or ask for later months."
    ))
  }
  if (any(months < 199911L)) {
    cli::cli_warn(c(
      "The SIA files have the diagnosis of every state from November 1999 on.",
      "i" = "Months before it have few rows in the result, or none."
    ))
  }
  if (type %in% sia_no_diagnosis) {
    cli::cli_abort(c(
      "SIA type {type} cannot be filtered by {.arg diagnosis}.",
      "x" = "DATASUS does not fill the main diagnosis in {.val {sia_no_diagnosis}}.",
      "i" = "Filter by {.arg procedure}, or use another {.arg type}."
    ))
  }
}


#' Layout of a SIA file type in each year
#'
#' The PA files until 2007 have other columns and codes: their rows in the
#' metadata tables are under the key "PA_1994".
#' @return Character vector with one key per year.
#' @noRd
.sia_layout <- function(type, year) {
  ifelse(type == "PA" & year < 2008L, "PA_1994", type)
}


#' Layout asked by the `year` of `sia_variables()` and `sia_dictionary()`
#' @noRd
.sia_single_layout <- function(type, year) {
  if (is.null(year)) {
    return(type)
  }
  year <- .sia_validate_year(year)
  .sia_validate_type_year(type, year)
  layout <- unique(.sia_layout(type, year))
  if (length(layout) > 1) {
    cli::cli_abort(c(
      "{.arg year} covers two layouts of the PA files.",
      "i" = "Ask for years until 2007 or from 2008 on."
    ))
  }
  layout
}


#' Columns that hold the procedure and the main diagnosis in a layout
#' @noRd
.sia_filter_columns <- function(type) {
  apac <- c("AD", "AM", "AN", "AQ", "AR", "AB", "ACF", "ATD", "AMP")
  if (type %in% apac) {
    return(list(procedure = "AP_PRIPAL", diagnosis = "AP_CIDPRI"))
  }
  switch(
    type,
    ABO = list(procedure = "AP_PRIPAL", diagnosis = "CO_CIDPRIM"),
    BI = list(procedure = "PROC_ID", diagnosis = "CIDPRI"),
    SAD = ,
    PS = list(procedure = "PA_PROC_ID", diagnosis = "CIDPRI"),
    PA_1994 = list(procedure = "PA_CODPRO", diagnosis = "PA_CIDPRI"),
    list(procedure = "PA_PROC_ID", diagnosis = "PA_CIDPRI")
  )
}


#' Dictionary rows of a SIA file type
#'
#' Columns that share a code table (AQ_MED01 to AQ_MED10) are stored in one
#' row per code and expanded here.
#' @noRd
.sia_type_dictionary <- function(type) {
  dict <- .type_rows(sia_dictionary_data, type)
  variables <- strsplit(dict$variable, " ", fixed = TRUE)
  row <- rep(seq_len(nrow(dict)), lengths(variables))
  dict <- dict[row, ]
  dict$variable <- unlist(variables)
  dict[order(match(dict$variable, unique(dict$variable))), ]
}


# ============================================================================
# internal helper functions
# ============================================================================

#' Folder of the SIA files of a year on the DATASUS FTP
#' @noRd
.sia_ftp_dir <- function(year) {
  stringr::str_c(
    "ftp://ftp.datasus.gov.br/dissemin/publicos/SIASUS/",
    if (year < 2008L) "199407_200712" else "200801_",
    "/Dados/"
  )
}

# listings of the folders, kept for one hour: 55 thousand names in one second
.sia_env <- new.env(parent = emptyenv())

#' Names of the files in a SIA folder of the FTP
#' @noRd
.sia_ftp_listing <- function(dir) {
  known <- .sia_env[[dir]]
  if (
    !is.null(known) &&
      difftime(Sys.time(), known$listed_at, units = "mins") < 60
  ) {
    return(known$files)
  }

  temp <- tempfile(fileext = ".txt")
  on.exit(unlink(temp), add = TRUE)
  .datasus_download(dir, temp, dirlistonly = TRUE)
  files <- trimws(readLines(temp, warn = FALSE))
  .sia_env[[dir]] <- list(files = files, listed_at = Sys.time())
  files
}


#' File names of one SIA type/UF/month, in the order of their parts
#'
#' DATASUS splits the large files: PA with a letter (`PASP2401a.dbc`, `b`,
#' ...) and BI with a number (`BIMG2402_1.dbc`, `_2`, ...). The parts are
#' one file cut in pieces, so all of them are needed. When an unsplit file
#' exists too (BI of MG, RJ and SP, 2023-05 to 2024-02) it is an older
#' edition, with fewer rows, and is left out.
#'
#' @param listing Character vector of file names.
#' @return Character vector of file names, empty when nothing is published.
#' @noRd
.sia_match_files <- function(listing, year, month, uf, type) {
  stem <- stringr::str_c(
    type,
    uf,
    sprintf("%02d%02d", as.integer(year) %% 100L, as.integer(month))
  )
  # the suffix is matched whole: PASP2401 must not reach other types or months
  pattern <- stringr::str_c("^", stem, "(_[0-9]+|[a-z])?\\.dbc$")
  files <- listing[grepl(pattern, listing, ignore.case = TRUE)]
  suffix <- tolower(sub("\\.dbc$", "", files, ignore.case = TRUE))
  suffix <- substring(suffix, nchar(stem) + 1L)
  if (!any(nzchar(suffix))) {
    return(files)
  }

  files <- files[nzchar(suffix)]
  suffix <- suffix[nzchar(suffix)]
  part <- ifelse(
    startsWith(suffix, "_"),
    suppressWarnings(as.integer(sub("_", "", suffix))),
    match(suffix, letters)
  )
  if (!setequal(part, seq_along(part)) || anyDuplicated(part)) {
    cli::cli_abort(c(
      "Parts missing on the DATASUS FTP for {.file {stem}}.",
      "i" = "Found: {.file {files}}"
    ))
  }
  files[order(part)]
}


#' URLs of the files of one SIA type/UF/month
#' @noRd
.sia_file_urls <- function(year, month, uf, type = "PA") {
  dir <- .sia_ftp_dir(year)
  files <- .sia_match_files(.sia_ftp_listing(dir), year, month, uf, type)
  if (length(files) == 0) {
    cli::cli_abort(
      "DATASUS has no {type} file for {uf} {year}/{sprintf('%02d', month)}.",
      class = "healthbR_not_published"
    )
  }
  stringr::str_c(dir, files)
}


#' Download and read one SIA .dbc file
#' @noRd
.sia_read_url <- function(url) {
  temp_dbc <- tempfile(fileext = ".dbc")
  on.exit(if (file.exists(temp_dbc)) file.remove(temp_dbc), add = TRUE)

  # the largest files pass 200 MB
  .datasus_download(url, temp_dbc, timeout = 1800L)

  if (file.size(temp_dbc) < 100) {
    cli::cli_abort(c(
      "Downloaded file appears corrupted (too small).",
      "x" = "File size: {file.size(temp_dbc)} bytes",
      "i" = "The DATASUS FTP may be experiencing issues. Try again later."
    ))
  }

  .sia_clean_columns(.read_dbc(temp_dbc))
}


#' Fix the column names that DATASUS wrote wrong
#'
#' The PS files have a column "TIPPRE  " (trailing spaces, read as
#' `TIPPRE..`) and the ABO files have empty columns without a name (read as
#' `X.`, `X..1`...).
#' @noRd
.sia_clean_columns <- function(data) {
  names(data) <- sub("[. ]+$", "", names(data))
  unnamed <- grepl("^(X?[. ]*[0-9]*)$", names(data))
  data[, !unnamed, drop = FALSE]
}


#' Write the months of the files until 1999-10 as AAAAMM
#'
#' They have the year in two digits ("9407"), and the later ones in four
#' ("199911"): one format in the cache, so that a lazy query can compare them.
#' @noRd
.sia_full_months <- function(data) {
  for (col in intersect(c("PA_DATREF", "PA_DATPR"), names(data))) {
    short <- grepl("^[0-9]{2}(0[1-9]|1[0-2])$", data[[col]])
    data[[col]][short] <- stringr::str_c("19", data[[col]][short])
  }
  data
}


#' Get/create SIA cache directory
#' @noRd
.sia_cache_dir <- function(cache_dir = NULL) {
  .module_cache_dir("sia", cache_dir)
}


# DATASUS rewrites the SIA files for 13 to 14 months after their competence
# (dates of the FTP listing of 2026-12-18, every file type): the same window
# as the SIH.
sia_open_months <- 14L

#' Name of the cached dataset of a file type
#'
#' Change the suffix when the columns or the meaning of the cached data change:
#' what earlier versions wrote is then ignored and downloaded again.
#' @noRd
.sia_dataset <- function(type) stringr::str_c("sia_", type, "_v2")


#' Partition keys of one SIA file in the cache (order of the partitioning)
#' @noRd
.sia_cache_keys <- function(uf, year, month) {
  list(uf_source = uf, year = as.integer(year), month = as.integer(month))
}


#' Download and read the SIA file(s) of one UF/year/month/type
#'
#' Returns a tibble with `year`, `month`, and `uf_source` columns already added.
#' Uses partitioned cache (Hive-style) when arrow is available, with
#' flat cache as migration fallback.
#'
#' @noRd
.sia_download_and_read <- function(
  year,
  month,
  uf,
  type = "PA",
  cache = TRUE,
  cache_dir = NULL
) {
  cache_dir <- .sia_cache_dir(cache_dir)
  # one dataset per file type: the types share UF, year and month
  dataset_name <- .sia_dataset(type)
  target_year <- as.integer(year)
  target_month <- as.integer(month)
  target_uf <- uf

  keys <- .sia_cache_keys(target_uf, target_year, target_month)

  # 1. check partitioned cache first (preferred path); a partition written
  # while its competence was open is stale, so it is downloaded again
  if (
    isTRUE(cache) &&
      .has_arrow() &&
      .has_partitioned_cache(cache_dir, dataset_name) &&
      !.cache_is_preliminary(cache_dir, dataset_name, keys)
  ) {
    cached <- .cache_read_partition(cache_dir, dataset_name, keys)
    if (!is.null(cached)) return(cached)
  }

  # 2. download from FTP: one file, or all the parts of a split one. An
  # error in any part fails the whole month, so it is never returned short
  urls <- .sia_file_urls(year, month, uf, type)
  parts <- if (length(urls) > 1) " ({length(urls)} parts)" else ""
  cli::cli_inform(c(
    "i" = stringr::str_c(
      "Downloading SIA data: {type} {uf} {year}/{sprintf('%02d', month)}",
      parts,
      "..."
    )
  ))
  data <- dplyr::bind_rows(lapply(urls, .sia_read_url))
  data <- .sia_restore_layout(data, type)
  if (target_year < 2000L) {
    data <- .sia_full_months(data)
  }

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

  # 3. write to partitioned cache
  if (isTRUE(cache)) {
    .cache_append_partitioned(
      data,
      cache_dir,
      dataset_name,
      c("uf_source", "year", "month")
    )
    .cache_mark_preliminary(
      cache_dir,
      dataset_name,
      keys,
      .competence_open(target_year, target_month, sia_open_months)
    )
  }

  data
}


# ============================================================================
# exported functions
# ============================================================================

#' List Available SIA Years
#'
#' Returns an integer vector with years for which outpatient production
#' microdata are available from DATASUS FTP.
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
#' @family sia
#'
#' @examples
#' sia_years()
#' sia_years(status = "all")
sia_years <- function(status = "final") {
  status <- match.arg(status, c("final", "preliminary", "all"))

  switch(
    status,
    "final" = sia_available_years$final,
    "preliminary" = sia_available_years$preliminary,
    "all" = sort(c(sia_available_years$final, sia_available_years$preliminary))
  )
}


#' SIA Module Information
#'
#' Displays information about the Outpatient Information System (SIA),
#' including data sources, available years, file types, and usage guidance.
#'
#' @return A list with module information (invisibly).
#'
#' @export
#' @family sia
#'
#' @examples
#' sia_info()
sia_info <- function() {
  final_range <- range(sia_available_years$final)
  prelim_range <- sia_available_years$preliminary

  cli::cli_h1("SIA \u2014 Sistema de Informa\u00e7\u00f5es Ambulatoriais")

  cli::cli_text("")
  cli::cli_text("Fonte:          Minist\u00e9rio da Sa\u00fade / DATASUS")
  cli::cli_text("Acesso:         FTP DATASUS")
  cli::cli_text(
    "Documento base: Boletim de Produ\u00e7\u00e3o Ambulatorial (BPA), APAC e RAAS"
  )
  cli::cli_text("Granularidade:  Mensal (um arquivo por tipo/UF/m\u00eas)")

  cli::cli_h2("Dados dispon\u00edveis")
  cli::cli_bullets(c(
    "*" = "{.fun sia_data}: Microdados de produ\u00e7\u00e3o ambulatorial",
    " " = "  Anos definitivos:   {final_range[1]}\u2013{final_range[2]}",
    " " = "  (de julho de 1994 a 2007, s\u00f3 PA e com outras colunas)",
    " " = "  Anos preliminares:  {prelim_range}",
    "*" = "{.fun sia_variables}: Lista de vari\u00e1veis dispon\u00edveis",
    "*" = "{.fun sia_dictionary}: Dicion\u00e1rio completo com categorias"
  ))

  cli::cli_h2("Tipos de arquivo")
  for (i in seq_len(nrow(sia_valid_types))) {
    cli::cli_text(
      "  {sia_valid_types$code[i]}   {sia_valid_types$name[i]} \u2014 {sia_valid_types$description[i]}"
    )
  }

  cli::cli_h2("Vari\u00e1veis-chave (PA, desde 2008)")
  cli::cli_text("  PA_PROC_ID  Procedimento (c\u00f3digo SIGTAP)")
  cli::cli_text("  PA_CIDPRI   Diagn\u00f3stico principal (CID-10)")
  cli::cli_text("  PA_SEXO     Sexo (M=Masc, F=Fem)")
  cli::cli_text("  PA_IDADE    Idade do paciente")
  cli::cli_text("  PA_VALAPR   Valor aprovado (R$)")

  cli::cli_text("")
  cli::cli_alert_info(
    "Dados mensais: use {.arg month} em {.fun sia_data} para selecionar meses."
  )
  cli::cli_alert_info(
    "Use {.arg type} em {.fun sia_data} para selecionar o tipo (padr\u00e3o: PA)."
  )

  invisible(list(
    name = "SIA - Sistema de Informa\u00e7\u00f5es Ambulatoriais",
    source = "DATASUS FTP",
    final_years = sia_available_years$final,
    preliminary_years = sia_available_years$preliminary,
    n_variables = nrow(.type_rows(sia_variables_metadata, "PA")),
    n_types = nrow(sia_valid_types),
    url = "ftp://ftp.datasus.gov.br/dissemin/publicos/SIASUS/"
  ))
}


#' List SIA Variables
#'
#' Returns a tibble with the columns of a SIA file type, including
#' descriptions and value types.
#'
#' @param type Character. File type, one of the 14 types listed by
#'   \code{\link{sia_info}()}. Default: \code{"PA"}.
#' @param search Character. Optional search term to filter variables by
#'   name or description. Case-insensitive and accent-insensitive.
#'
#' @param year Integer. A year of the files to describe. The PA files until
#'   2007 have other columns: use \code{year = 2007} (or any year from 1994) to
#'   list them. If NULL (default), describes the files from 2008 on.
#'
#' @return A tibble with columns: variable, description, type, section.
#'
#' @export
#' @family sia
#'
#' @examples
#' sia_variables()
#' sia_variables(year = 2000)
#' sia_variables(search = "sexo")
#' sia_variables(type = "AQ")
#' sia_variables(type = "BI", search = "valor")
sia_variables <- function(type = "PA", search = NULL, year = NULL) {
  type <- .sia_validate_type(type)
  layout <- .sia_single_layout(type, year)
  result <- .type_rows(sia_variables_metadata, layout)

  result <- .search_metadata(result, search, c("variable", "description"))

  result
}


#' SIA Data Dictionary
#'
#' Returns a tibble with the codes and labels of the categorical variables of
#' a SIA file type, from the code tables DATASUS publishes for TabWin.
#'
#' @param variable Character. If provided, returns dictionary for a specific
#'   variable only. Default: NULL (returns all variables).
#' @param type Character. File type, one of the 14 types listed by
#'   \code{\link{sia_info}()}. Default: \code{"PA"}.
#' @param year Integer. A year of the files. The same column can have other
#'   codes in the PA files until 2007: use \code{year = 2007} (or any year from
#'   1994) for them. If NULL (default), describes the files from 2008 on.
#'
#' @details
#' Three codes are only unique together with another column, and the dictionary
#' lists them joined: \code{PA_SUBFIN} as \code{PA_TPFIN} followed by
#' \code{PA_SUBFIN} (\code{TPFIN} and \code{SUBFIN} in type \code{"BI"}),
#' \code{PA_CODOCO} as \code{PA_CODOCO} followed by \code{PA_FLQT}, and
#' \code{PA_CLASS_S} (types \code{"SAD"} and \code{"PS"}) as \code{PA_SRV}
#' followed by \code{PA_CLASS_S}. Procedures from 2008 on (SIGTAP), diagnoses
#' (CID-10), occupations (CBO) and municipalities are not included. The
#' procedures until 2007 are (\code{PA_CODPRO}), because their codes have no
#' other public table. The table of
#' indigenous ethnic groups stops at code 0264; newer codes have no label.
#'
#' @return A tibble with columns: variable, description, code, label.
#'
#' @export
#' @family sia
#'
#' @examples
#' sia_dictionary()
#' sia_dictionary("PA_SEXO")
#' sia_dictionary("AR_FINALI", type = "AR")
#' sia_dictionary("PA_TIPPRO", year = 2000)
sia_dictionary <- function(variable = NULL, type = "PA", year = NULL) {
  type <- .sia_validate_type(type)
  layout <- .sia_single_layout(type, year)
  result <- .sia_type_dictionary(layout)

  if (!is.null(variable)) {
    variable <- toupper(variable)
    result <- result[result$variable %in% variable, ]

    if (nrow(result) == 0) {
      # the variable may be labeled in the other layout of the PA files, or
      # in another file type
      other_layout <- if (layout == "PA") "PA_1994" else "PA"
      in_other_layout <- type == "PA" &&
        any(variable %in% .sia_type_dictionary(other_layout)$variable)
      others <- Filter(
        function(x) any(variable %in% .sia_type_dictionary(x)$variable),
        sia_valid_types$code
      )
      hint <- if (in_other_layout && layout == "PA") {
        "It is in the files until 2007: use {.code year = 2007}."
      } else if (in_other_layout) {
        "It is in the files from 2008 on: leave {.arg year} out."
      } else if (length(others) > 0) {
        "It is in the dictionary of {.val {others}}: use {.arg type}."
      } else {
        "Use {.code sia_dictionary(type = \"{type}\")} to see all available variables."
      }
      cli::cli_warn(c(
        "Variable {.val {variable}} not found in SIA dictionary of type {type}.",
        "i" = hint
      ))
    }
  }

  result
}


#' @noRd
.sia_download_loop <- function(
  year,
  month,
  target_ufs,
  type,
  cache,
  cache_dir
) {
  combinations <- expand.grid(
    year = year,
    month = month,
    uf = target_ufs,
    stringsAsFactors = FALSE
  )
  # the series starts in 1994-07: the months before it are not a failure
  # unless nothing else was asked
  early <- combinations$year == 1994L & combinations$month < 7L
  if (!all(early)) {
    combinations <- combinations[!early, ]
  }

  n_combos <- nrow(combinations)
  if (n_combos > 1) {
    cli::cli_inform(c(
      "i" = "Downloading {n_combos} file(s) ({length(unique(combinations$uf))} UF(s) x {length(unique(combinations$year))} year(s) x {length(unique(combinations$month))} month(s))..."
    ))
  }

  labels <- paste(
    type,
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
          .sia_download_and_read(
            yr,
            mo,
            st,
            type = type,
            cache = cache,
            cache_dir = cache_dir
          )
        },
        healthbR_not_published = function(e) "not published",
        error = function(e) NULL
      )
    }
  )

  succeeded <- vapply(results, is.data.frame, logical(1))
  absent <- vapply(results, is.character, logical(1))
  labels[absent] <- stringr::str_c(labels[absent], " (not published)")
  failed_labels <- labels[!succeeded]
  results <- results[succeeded]

  if (length(results) == 0) {
    cli::cli_abort(c(
      "No data could be downloaded for the requested year(s)/month(s)/UF(s).",
      "i" = if (all(absent)) {
        "DATASUS has no {type} file for them. See {.code sia_info()}."
      }
    ))
  }

  list(data = dplyr::bind_rows(results), failed_labels = failed_labels)
}


#' Apply procedure and diagnosis filters to SIA data
#' @noRd
.sia_apply_filters <- function(results, procedure, diagnosis, type = "PA") {
  # `type` is a layout of .sia_layout()
  columns <- .sia_filter_columns(type)
  codes <- list(procedure = procedure, diagnosis = diagnosis)

  for (what in names(codes)) {
    column <- columns[[what]]
    if (is.null(codes[[what]])) {
      next
    }
    if (column %in% names(results)) {
      pattern <- .code_prefix_pattern(codes[[what]])
      results <- results[grepl(pattern, results[[column]]), ]
    } else {
      cli::cli_warn(
        "Column {.var {column}} not found in data. Cannot filter by {what}."
      )
    }
  }

  results
}


#' Download SIA Outpatient Production Microdata
#'
#' Downloads and returns outpatient production microdata from DATASUS FTP.
#' Each row represents one outpatient production record.
#' Data is organized monthly -- one .dbc file per type, state (UF), and month.
#'
#' @param year Integer. Year(s) of the data. Required.
#' @param type Character. File type to download. Default: \code{"PA"}
#'   (outpatient production), the only one before 2008. See
#'   \code{\link{sia_info}()} for all 14 types.
#' @param month Integer. Month(s) of the data (1-12). If NULL (default),
#'   downloads all 12 months. Example: \code{1} (January), \code{1:6}
#'   (first semester).
#' @param vars Character vector. Variables to keep. If NULL (default),
#'   returns all available variables. Use \code{\link{sia_variables}()} with
#'   the same \code{type} to see available variables.
#' @param uf Character. Two-letter state abbreviation(s) to download.
#'   If NULL (default), downloads all 27 states.
#'   Example: \code{"SP"}, \code{c("SP", "RJ")}.
#' @param procedure Character. SIGTAP procedure code pattern(s) to filter by:
#'   \code{PA_PROC_ID} in types PA, PS and SAD, \code{PROC_ID} in BI and the
#'   main procedure \code{AP_PRIPAL} in the APAC types. Supports partial
#'   matching (prefix). Until 2007 the codes are not SIGTAP: see the section
#'   on 1994-2007.
#'   If NULL (default), returns all procedures.
#'   Example: \code{"0301"} (consultations).
#' @param diagnosis Character. CID-10 code pattern(s) to filter by principal
#'   diagnosis: \code{PA_CIDPRI} in type PA, \code{CIDPRI} in BI, PS and SAD,
#'   \code{AP_CIDPRI} in types AD, AM, AN, AQ and AR. An error in types AB, ABO,
#'   ACF, AMP and ATD, in which DATASUS does not fill the diagnosis, and
#'   before July 1999, when the files do not have it. Until October 1999 it is
#'   missing in most states, with a warning.
#'   Supports partial matching (prefix).
#'   If NULL (default), returns all diagnoses.
#'   Example: \code{"J"} (respiratory diseases).
#' @param parse Logical. If TRUE (default), converts columns to
#'   appropriate types (integer, double, Date) based on the variable
#'   metadata. Use \code{\link{sia_variables}()} to see the target type for each
#'   variable. Set to FALSE for backward-compatible all-character output.
#' @param col_types Named list. Override the default type for specific
#'   columns. Names are column names, values are type strings:
#'   \code{"character"}, \code{"integer"}, \code{"double"},
#'   \code{"date_dmy"}, \code{"date_ymd"}, \code{"date_ym"}, \code{"date"}.
#'   Example: \code{list(PA_VALAPR = "character")} to keep PA_VALAPR as character.
#' @param cache Logical. If TRUE (default), caches downloaded data for
#'   faster future access.
#' @param cache_dir Character. Directory for caching. Default:
#'   \code{tools::R_user_dir("healthbR", "cache")}.
#' @param lazy Logical. If TRUE, returns a lazy query object instead of a
#'   tibble. Requires the \pkg{arrow} package. The lazy object supports
#'   dplyr verbs (filter, select, mutate, etc.) which are pushed down
#'   to the query engine before collecting into memory. Call
#'   \code{dplyr::collect()} to materialize the result. Default: FALSE.
#' @param backend Character. Backend for lazy evaluation: \code{"arrow"}
#'   (default) or \code{"duckdb"}. Only used when \code{lazy = TRUE}.
#'   DuckDB backend requires the \pkg{duckdb} package.
#'
#' @return A tibble with outpatient production microdata. Includes columns
#'   \code{year}, \code{month}, and \code{uf_source} to identify the source
#'   when multiple years/months/states are combined.
#'
#' @details
#' Data is downloaded from DATASUS FTP as .dbc files (one per type/state/month).
#' The .dbc format is decompressed internally using vendored C code from the
#' blast library. No external dependencies are required.
#'
#' SIA data is monthly, so downloading an entire year for all states requires
#' 324 files (27 UFs x 12 months) per type. Use \code{uf} and \code{month}
#' to limit downloads.
#'
#' The SIA has 14 file types. The default \code{"PA"} (outpatient production)
#' has the whole production; the others detail part of it. Not every type
#' exists for every state and month. Use \code{\link{sia_info}()} to see all
#' types.
#'
#' ## July 1994 to December 2007
#' Before 2008 DATASUS publishes type PA only, in another layout, returned
#' with its own column names: use \code{sia_variables(year = 2007)} and
#' \code{sia_dictionary(year = 2007)}. What changes:
#' \itemize{
#'   \item The procedure is \code{PA_CODPRO}, in tables older than SIGTAP: 3
#'     digits until October 1999 and 7 digits after it. \code{procedure}
#'     filters by it and cannot mix years before and after 2008. The labels are
#'     in \code{sia_dictionary("PA_CODPRO", year = 2007)}.
#'   \item There is no sex, race, exact age or municipality of residence. The
#'     age group is in \code{PA_FXETAR} from November 1999 on and, before it,
#'     in part of the codes of \code{PA_TIPATE}.
#'   \item Diagnoses (CID-10) are in APAC records only. The columns start in
#'     July 1999 and are filled in every state from November 1999 on.
#'   \item \code{PA_MORFOL} has the morphology of the tumor until December 2006.
#'     From July 2007 on it has a few CID-10 codes instead.
#'   \item In 2006 many states have \code{"A"} (APAC) in \code{PA_DOCORIG} for
#'     BPA records too. The records of APAC are the ones with a number, not
#'     zeros, in \code{PA_NUMAPA}.
#'   \item The facility (\code{PA_CODUNI}) has a code of the SIA until July 2003
#'     and then the CNES without its last digit (6 digits, not 7). Compare it
#'     with the first 6 digits of the CNES.
#'   \item The months are \code{PA_DATPR} (processing) and \code{PA_DATREF}
#'     (care), returned as AAAAMM in every year; the files until October 1999
#'     have the year in two digits.
#'   \item Columns with the same name can have other codes: \code{PA_CONDIC},
#'     \code{PA_TIPPRE} and \code{PA_DOCORIG}, for example.
#'   \item The type of management (\code{PA_CONDIC}) is missing in 13 files of
#'     SP and RR, from 1995 to 1997.
#' }
#' A few rows have codes or dates with typing errors, kept as they are in the
#' files. In July 1994 \code{PA_INDICA} also has codes 1, 2 and 3, without a
#' table, in rows with nothing approved. Every value is in reais, the currency introduced in the first month of
#' the series.
#' The APAC files of 2001 to 2007, with one row per patient, are in another
#' folder of the FTP and are not read.
#'
#' ## Files split in parts
#' DATASUS splits the largest files: PA of SP since December 2011, of MG and
#' RJ since 2021 and of RS and PR in some months of 2025 and 2026, and BI of
#' MG, RJ and SP since May 2023. The parts are downloaded and returned
#' together, and if one of them fails the month is reported as failed. These
#' months have millions of rows: use \code{lazy = TRUE} or few months at a
#' time.
#'
#' ## Recent months
#' DATASUS rewrites each file for about 14 months after its competence. The
#' cached copy of a month inside this window is downloaded again on the next
#' call; after it, the cache is used.
#'
#' ## Counting like TabNet
#' Sum \code{PA_QTDAPR} (approved) or \code{PA_QTDPRO} (presented) for
#' quantities and \code{PA_VALAPR} or \code{PA_VALPRO} for values: rows are
#' not procedures. The month is the one of processing (\code{PA_MVM}), not the
#' one of care (\code{PA_CMP}). The same four columns exist since 1994, with
#' the month in \code{PA_DATPR}: group by it, because a few files of 1995 also
#' have rows processed in other months. In three of the files checked (MS
#' 2001-05, MT 2002-03 and PB 2002-03) TabNet counts up to 8% more basic care
#' procedures than the public file has.
#'
#' ## Columns put back in place
#' DATASUS writes two file types with the values in the wrong columns, and
#' \code{sia_data()} puts them back, following the layout of the APAC records:
#' \itemize{
#'   \item \strong{AB}, since April 2013: the records are the follow-up after
#'     bariatric surgery, under the columns of the older report. The result has
#'     the columns of type ABO, plus the weight loss (\code{AB_PESOPER},
#'     \code{AB_KGPERD}). From January 2014 to July 2025, the last month of AB,
#'     both types have the same records and AB is more complete: ABO has no
#'     body mass index and only the first digit of \code{AB_ANOACOM}. After
#'     it, only ABO is published.
#'   \item \strong{AMP}: the records are the multiprofessional follow-up of
#'     kidney disease, under the columns of the dialysis report. The start date
#'     of the treatment and the hemoglobin are not in the files (of the latter,
#'     only the first digit) and are not returned.
#' }
#' A warning tells when a file does not have the layout expected.
#'
#' ## Known problems of the source
#' The main diagnosis is not filled in types AB, ABO, ACF, AMP and ATD. The
#' provider type (\code{PA_TIPPRE} and equivalents) was last filled in 2015: use
#' the legal nature (\code{PA_NAT_JUR}). Measures typed by the facilities (body
#' mass index, weight, laboratory results) come as text, without a consistent
#' unit or decimal separator. The DATASUS layout gives \code{AP_POLIVIT} and
#' \code{AP_ATV_FIS} (multivitamin and physical activity) in the opposite order
#' to the ABO files; healthbR follows the ABO files.
#'
#' ## Parallel downloads
#' When downloading multiple files (e.g., several months or states), install
#' \pkg{furrr} and \pkg{future} and set a parallel plan to speed up downloads:
#' `future::plan(future::multisession, workers = 4)`. See
#' `vignette("healthbR")` for details.
#'
#' @export
#' @family sia
#'
#' @seealso \code{\link{sia_info}()} for file type descriptions,
#'   \code{\link{censo_populacao}()} for population denominators.
#'
#' @examplesIf interactive()
#' # all outpatient production in Acre, January 2022
#' ac_jan <- sia_data(year = 2022, month = 1, uf = "AC")
#'
#' # filter by procedure code
#' consult <- sia_data(year = 2022, month = 1, uf = "AC",
#'                     procedure = "0301")
#'
#' # filter by diagnosis (CID-10)
#' resp <- sia_data(year = 2022, month = 1, uf = "AC",
#'                  diagnosis = "J")
#'
#' # only key variables
#' sia_data(year = 2022, month = 1, uf = "AC",
#'          vars = c("PA_PROC_ID", "PA_CIDPRI", "PA_SEXO",
#'                   "PA_IDADE", "PA_VALAPR"))
#'
#' # different file type (APAC Medicamentos)
#' med <- sia_data(year = 2022, month = 1, uf = "AC", type = "AM")
#'
#' # before 2008 the columns and the procedure codes are others
#' old <- sia_data(year = 2000, month = 1, uf = "AC", procedure = "0201")
#'
#' # a large state: query the cached parquet instead of loading it
#' sp <- sia_data(year = 2024, month = 1, uf = "SP", lazy = TRUE)
sia_data <- function(
  year,
  type = "PA",
  month = NULL,
  vars = NULL,
  uf = NULL,
  procedure = NULL,
  diagnosis = NULL,
  parse = TRUE,
  col_types = NULL,
  cache = TRUE,
  cache_dir = NULL,
  lazy = FALSE,
  backend = c("arrow", "duckdb")
) {
  # validate inputs
  year <- .sia_validate_year(year)
  type <- .sia_validate_type(type)
  .sia_validate_type_year(type, year)
  month <- .validate_month(month)
  if (!is.null(uf)) {
    uf <- .sia_validate_uf(uf)
  }
  if (!is.null(vars)) {
    .sia_validate_vars(vars, type, year)
  }

  .sia_validate_diagnosis(diagnosis, type, year, month)
  .sia_validate_procedure(procedure, year)

  # determine UFs to download
  target_ufs <- if (!is.null(uf)) toupper(uf) else sia_uf_list

  # compute lazy args once
  cache_dir_resolved <- .sia_cache_dir(cache_dir)
  lazy_filters <- list(year = year, uf_source = target_ufs)
  if (!is.null(month)) {
    lazy_filters$month <- as.integer(month)
  }
  lazy_select <- if (!is.null(vars)) {
    unique(c("year", "month", "uf_source", vars))
  } else {
    NULL
  }

  # the code filters must reach the lazy query too: it reads the cache
  # (with years on both sides of 2008 there is no `procedure`, and the column
  # of the diagnosis is the same)
  layouts <- unique(.sia_layout(type, year))
  filter_columns <- .sia_filter_columns(layouts[1])
  lazy_rows <- list(procedure, diagnosis)
  names(lazy_rows) <- c(filter_columns$procedure, filter_columns$diagnosis)

  # pre-download lazy check
  ds <- .try_lazy_cache(
    lazy,
    backend,
    cache_dir_resolved,
    .sia_dataset(type),
    lazy_filters,
    lazy_select,
    parse = parse,
    row_filters = lazy_rows
  )
  if (!is.null(ds)) {
    return(ds)
  }

  # download, bind, and collect failures
  dl <- .sia_download_loop(year, month, target_ufs, type, cache, cache_dir)
  results <- dl$data
  failed_labels <- dl$failed_labels

  # parse column types
  if (isTRUE(parse) && !isTRUE(lazy)) {
    type_spec <- unlist(lapply(layouts, function(x) {
      .build_type_spec(.type_rows(sia_variables_metadata, x))
    }))
    results <- .parse_columns(results, type_spec, col_types = col_types)
  }

  # apply procedure/diagnosis filters
  results <- .sia_apply_filters(results, procedure, diagnosis, layouts[1])

  .data_return(
    results,
    lazy,
    backend,
    cache_dir_resolved,
    .sia_dataset(type),
    lazy_filters,
    lazy_select,
    failed_labels,
    "SIA",
    row_filters = lazy_rows
  )
}


#' Show SIA Cache Status
#'
#' Shows information about cached SIA data files.
#'
#' @param cache_dir Character. Cache directory path. Default:
#'   \code{tools::R_user_dir("healthbR", "cache")}.
#'
#' @return A tibble with cache file information (invisibly).
#'
#' @export
#' @family sia
#'
#' @examples
#' sia_cache_status()
sia_cache_status <- function(cache_dir = NULL) {
  .cache_status("sia", "SIA", .sia_cache_dir(cache_dir))
}


#' Clear SIA Cache
#'
#' Deletes cached SIA data files.
#'
#' @param cache_dir Character. Cache directory path. Default:
#'   \code{tools::R_user_dir("healthbR", "cache")}.
#'
#' @return Invisible NULL.
#'
#' @export
#' @family sia
#'
#' @examplesIf interactive()
#' sia_clear_cache()
sia_clear_cache <- function(cache_dir = NULL) {
  .clear_cache("sia", "SIA", .sia_cache_dir(cache_dir))
}
