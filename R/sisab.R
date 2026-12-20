# sisab functions for healthbR package
# functions to access primary care coverage data from SISAB
# (Sistema de Informacao em Saude para a Atencao Basica)
# via the relatorioaps REST API

# ============================================================================
# internal validation functions
# ============================================================================

#' Validate SISAB year parameter
#' @noRd
.sisab_validate_year <- function(year) {
  if (is.null(year) || length(year) == 0) {
    cli::cli_abort("{.arg year} is required.")
  }

  year <- as.integer(year)
  invalid <- year[
    is.na(year) | year < 2007L | year > as.integer(format(Sys.Date(), "%Y"))
  ]

  if (length(invalid) > 0) {
    cli::cli_abort(c(
      "Year(s) {.val {invalid}} not available.",
      "i" = "SISAB coverage data is available from 2007 onwards.",
      "i" = "Availability depends on report type. Use {.code sisab_info()} for details."
    ))
  }

  year
}


#' Validate SISAB type parameter
#' @noRd
.sisab_validate_type <- function(type) {
  type <- tolower(type)
  valid_codes <- sisab_valid_types$code

  if (!type %in% valid_codes) {
    cli::cli_abort(c(
      "Invalid SISAB report type: {.val {type}}.",
      "i" = "Valid types: {.val {valid_codes}}",
      "i" = "Use {.code sisab_info()} to see what each one covers."
    ))
  }

  type
}


#' Validate SISAB level parameter
#' @noRd
.sisab_validate_level <- function(level) {
  level <- tolower(level)
  valid_levels <- names(sisab_valid_levels)

  if (!level %in% valid_levels) {
    cli::cli_abort(c(
      "Invalid geographic level: {.val {level}}.",
      "i" = "Valid levels: {.val {valid_levels}}"
    ))
  }

  level
}


#' Validate SISAB UF parameter
#' @noRd
.sisab_validate_uf <- function(uf) {
  .validate_uf(uf, names(sisab_uf_map))
}


#' Validate SISAB vars parameter (warning only)
#' @noRd
.sisab_validate_vars <- function(vars, type = "aps") {
  meta <- .sisab_get_variables_meta(type)
  known_vars <- meta$variable
  invalid <- vars[!vars %in% known_vars]

  if (length(invalid) > 0) {
    cli::cli_warn(c(
      "Variable(s) {.val {invalid}} not in known SISAB ({type}) variables.",
      "i" = "Use {.code sisab_variables(type = \"{type}\")} to see available variables.",
      "i" = "Proceeding anyway (variables will be dropped if not found)."
    ))
  }
}


#' Get variables metadata for a given type
#' @noRd
.sisab_get_variables_meta <- function(type) {
  switch(
    type,
    "aps" = sisab_variables_aps,
    "sb" = sisab_variables_sb,
    "acs" = sisab_variables_acs,
    "pns" = sisab_variables_pns,
    "ab" = sisab_variables_ab,
    "sb_v1" = sisab_variables_sb_v1,
    sisab_variables_aps
  )
}


# ============================================================================
# internal period functions
# ============================================================================

#' First and last competencia of a report type (YYYYMM)
#'
#' Reports still updated end in the current month: the Ministry publishes
#' with a lag of about two months, and the API returns nothing for the rest.
#' @noRd
.sisab_period <- function(type) {
  row <- sisab_valid_types[sisab_valid_types$code == type, ]
  last <- row$last
  if (is.na(last)) {
    last <- as.integer(format(Sys.Date(), "%Y%m"))
  }
  c(row$first, last)
}


#' Months of a year that fall inside the period of a report type
#' @noRd
.sisab_months_in_period <- function(year, months, type) {
  period <- .sisab_period(type)
  comp <- year * 100L + months
  months[comp >= period[1] & comp <= period[2]]
}


#' Keep the years that have data, abort when none does
#' @noRd
.sisab_filter_period <- function(year, months, type) {
  kept <- lapply(year, .sisab_months_in_period, months = months, type = type)
  if (all(lengths(kept) == length(months))) {
    return(year)
  }

  row <- sisab_valid_types[sisab_valid_types$code == type, ]
  fmt <- function(x) sprintf("%02d/%d", x %% 100L, x %/% 100L)
  covers <- if (is.na(row$last)) {
    stringr::str_c("from ", fmt(row$first), " on")
  } else {
    stringr::str_c("from ", fmt(row$first), " to ", fmt(row$last))
  }

  if (all(lengths(kept) == 0)) {
    older <- c("aps" = "ab", "sb" = "sb_v1")
    hint <- if (type %in% names(older) && max(year) * 100L < row$first) {
      c("i" = "For earlier years use {.code type = \"{older[[type]]}\"}.")
    }
    cli::cli_abort(c(
      "No SISAB {.val {type}} data for the period requested.",
      "i" = "This report covers the months {covers}.",
      hint
    ))
  }

  # months still to come need no message: nobody expects them
  now <- as.integer(format(Sys.Date(), "%Y%m"))
  comp <- as.vector(outer(months, year * 100L, "+"))
  period <- .sisab_period(type)
  if (any(comp <= now & (comp < period[1] | comp > period[2]))) {
    cli::cli_inform(c(
      "i" = "SISAB {.val {type}} covers the months {covers}; the others were left out."
    ))
  }
  year[lengths(kept) > 0]
}


#' Parse the competencia column of any report type into YYYYMM
#'
#' The API writes it in three ways: "202401", "01/2024" and "JAN/2024".
#' @noRd
.sisab_parse_competencia <- function(x) {
  x <- as.character(x)
  out <- rep(NA_integer_, length(x))

  plain <- grepl("^[0-9]{6}$", x)
  out[plain] <- as.integer(x[plain])

  slash <- grepl("^[^/]+/[0-9]{4}$", x)
  prefix <- sub("/.*$", "", x[slash])
  month <- match(toupper(prefix), sisab_month_abb)
  digits <- grepl("^[0-9]{2}$", prefix)
  month[digits] <- as.integer(prefix[digits])
  out[slash] <- as.integer(sub("^.*/", "", x[slash])) * 100L + month

  out
}


#' Competencia of each row, or NULL when the column is absent
#' @noRd
.sisab_row_competencia <- function(data) {
  col <- intersect(c("nuComp", "nuCompetencia"), names(data))
  if (length(col) == 0) {
    return(NULL)
  }
  .sisab_parse_competencia(data[[col[1]]])
}


#' Turn one API response into the rows and types the user asked for
#'
#' The API only takes a range of months, so a request for January and June
#' brings the months in between. Reports "acs" and "ab" send numbers as text
#' with a comma for thousands ("186,770,562").
#' @noRd
.sisab_normalize <- function(data, year, months, type) {
  comp <- .sisab_row_competencia(data)
  if (!is.null(comp)) {
    data$month <- comp %% 100L
    data <- data[comp %in% (year * 100L + months), ]
  }

  meta <- .sisab_get_variables_meta(type)
  numeric_cols <- intersect(
    meta$variable[meta$type == "numeric"],
    names(data)
  )
  for (col in numeric_cols) {
    if (is.character(data[[col]])) {
      data[[col]] <- as.numeric(gsub(",", "", data[[col]], fixed = TRUE))
    }
  }

  data
}


#' Months whose values add up to zero, as "MM/YYYY"
#' @noRd
.sisab_zero_months <- function(data, values) {
  comp <- data$year * 100L + data$month
  sums <- tapply(values, comp, sum, na.rm = TRUE)
  bad <- as.integer(names(sums)[sums == 0])
  sprintf("%02d/%d", bad %% 100L, bad %/% 100L)
}


#' Warn about months that the source publishes incomplete
#'
#' Read from the data, not from a list of months, so that the warning stops
#' when the Ministry fixes the source.
#' @noRd
.sisab_warn_incomplete <- function(data, type) {
  if (!"month" %in% names(data)) {
    return(invisible(NULL))
  }

  # counts that cannot be zero in a whole state
  headline <- c(
    "acs" = "qtAcsAtivoAb",
    "pns" = "qtTotalCadastroApsPaga",
    "sb_v1" = "qtEquipeSb"
  )
  col <- headline[type]
  if (col %in% names(data)) {
    bad <- .sisab_zero_months(data, data[[col]])
    if (length(bad) > 0) {
      cli::cli_warn(c(
        "!" = "{.field {col}} is zero at the source in {.val {bad}}.",
        "i" = "Do not use the coverage of {cli::qty(length(bad))}{?that month/those months}."
      ))
    }
  }

  # teams with no registered people: the coverage leaves those people out
  registered <- c(
    "aps" = "qtCadastroEquipeEsfrEcrEapp",
    "sb" = "qtSisabCadastroEquipeEsfrEcrEapp"
  )
  teams <- list(
    "aps" = c("qtEsfr", "qtEcr", "qtEapp20", "qtEapp30"),
    "sb" = c("qtEquipeEsfr", "qtEquipeEcr", "qtEquipeEapp")
  )
  col <- registered[type]
  team_cols <- intersect(teams[[type]], names(data))
  if (col %in% names(data) && length(team_cols) > 0) {
    bad <- setdiff(
      .sisab_zero_months(data, data[[col]]),
      .sisab_zero_months(data, rowSums(data[team_cols], na.rm = TRUE))
    )
    if (length(bad) > 0) {
      cli::cli_warn(c(
        "!" = "The source has no registered people for the eSFR, eCR and eAPP teams in {.val {bad}}.",
        "i" = "Coverage in {cli::qty(length(bad))}{?that month/those months} leaves them out and is slightly lower (under 1 point nationally)."
      ))
    }
  }

  invisible(NULL)
}


# ============================================================================
# internal API functions
# ============================================================================

#' Build API URL for SISAB endpoint
#' @noRd
.sisab_build_url <- function(type) {
  type_row <- sisab_valid_types[sisab_valid_types$code == type, ]
  stringr::str_c(sisab_api_url, type_row$endpoint)
}


#' Fetch data from SISAB API for a single year/month range
#' @noRd
.sisab_api_fetch <- function(type, level, year, months, uf = NULL) {
  url <- .sisab_build_url(type)
  api_level <- sisab_valid_levels[[level]]

  # build competencia strings (YYYYMM)
  comp_start <- sprintf("%04d%02d", year, min(months))
  comp_end <- sprintf("%04d%02d", year, max(months))

  # build query parameters
  params <- list(
    unidadeGeografica = api_level,
    nuCompInicio = comp_start,
    nuCompFim = comp_end
  )

  # add UF filter if level is UF or municipality and uf is specified
  if (!is.null(uf) && level %in% c("uf", "municipality")) {
    params$coUf <- sisab_uf_map[[uf]]
  }

  # build URL with parameters
  query_str <- paste(
    vapply(
      names(params),
      function(k) {
        stringr::str_c(k, "=", params[[k]])
      },
      character(1)
    ),
    collapse = "&"
  )
  full_url <- stringr::str_c(url, "?", query_str)

  # perform request
  temp_file <- tempfile(fileext = ".json")
  on.exit(if (file.exists(temp_file)) file.remove(temp_file), add = TRUE)

  tryCatch(
    {
      curl::curl_download(
        full_url,
        temp_file,
        handle = curl::new_handle(
          ssl_verifypeer = FALSE,
          followlocation = TRUE,
          timeout = 120
        )
      )
    },
    error = function(e) {
      cli::cli_abort(c(
        "Failed to connect to SISAB API.",
        "x" = "{e$message}",
        "i" = "Check your internet connection and try again."
      ))
    }
  )

  # read and parse JSON
  raw <- readLines(temp_file, warn = FALSE, encoding = "UTF-8")
  content <- paste(raw, collapse = "")

  if (nchar(content) < 3 || content == "[]") {
    return(NULL)
  }

  if (grepl("Falha interna", content, fixed = TRUE)) {
    cli::cli_abort(c(
      "SISAB API returned an internal error.",
      "i" = "The requested combination of type/level/period may not be available.",
      "i" = "Try a different period or geographic level."
    ))
  }

  data <- jsonlite::fromJSON(content, flatten = TRUE)

  if (!is.data.frame(data) || nrow(data) == 0) {
    return(NULL)
  }

  tibble::as_tibble(data)
}


# ============================================================================
# internal cache functions
# ============================================================================

#' Get/create SISAB cache directory
#' @noRd
.sisab_cache_dir <- function(cache_dir = NULL) {
  .module_cache_dir("sisab", cache_dir)
}


#' Should a cached response be used without asking the source again?
#'
#' The Ministry adds months and recalculates past ones without notice, and the
#' API gives no date to compare. A file is read again after 30 days, or after
#' one day when it lacks months that were asked for (not published yet).
#' @noRd
.sisab_cache_is_fresh <- function(cached, cache_dir, cache_base, year, months) {
  files <- file.path(
    cache_dir,
    stringr::str_c(cache_base, c(".parquet", ".rds"))
  )
  saved <- max(file.mtime(files), na.rm = TRUE)
  age <- as.numeric(difftime(Sys.time(), saved, units = "days"))
  complete <- all((year * 100L + months) %in% .sisab_row_competencia(cached))
  age < if (complete) 30 else 1
}


#' Download and read SISAB data for one year (all requested months)
#' @noRd
.sisab_download_and_read <- function(
  year,
  months,
  type,
  level,
  uf = NULL,
  cache = TRUE,
  cache_dir = NULL
) {
  cache_dir <- .sisab_cache_dir(cache_dir)

  # build cache key
  uf_part <- if (!is.null(uf)) uf else "ALL"
  month_part <- if (length(months) == 12) {
    "full"
  } else {
    paste(sprintf("%02d", months), collapse = "-")
  }
  cache_base <- stringr::str_c(
    "sisab_",
    type,
    "_",
    level,
    "_",
    uf_part,
    "_",
    year,
    "_",
    month_part
  )

  # check cache
  cached <- if (isTRUE(cache)) .cache_read(cache_dir, cache_base)
  if (
    !is.null(cached) &&
      .sisab_cache_is_fresh(cached, cache_dir, cache_base, year, months)
  ) {
    return(.sisab_normalize(cached, year, months, type))
  }

  # fetch from API
  cli::cli_inform(c(
    "i" = "Downloading SISAB data: {type} {level} {uf_part} {year} (months {min(months)}-{max(months)})..."
  ))

  data <- tryCatch(
    .sisab_api_fetch(type, level, year, months, uf),
    error = function(e) {
      if (is.null(cached)) {
        stop(e)
      }
      cli::cli_warn(c(
        "!" = "Could not ask SISAB for newer data: using the cached copy.",
        "x" = "{conditionMessage(e)}"
      ))
      NULL
    }
  )

  if (is.null(data) || nrow(data) == 0) {
    if (is.null(cached)) {
      return(NULL)
    }
    return(.sisab_normalize(cached, year, months, type))
  }

  # write to cache
  if (isTRUE(cache)) {
    .cache_write(data, cache_dir, cache_base)
  }

  .sisab_normalize(data, year, months, type)
}


# ============================================================================
# exported functions
# ============================================================================

#' List Available SISAB Years
#'
#' Returns an integer vector with the years for which SISAB coverage data are
#' available from the relatorioaps API.
#'
#' @param type Character. Report type. If NULL (default), returns the years
#'   covered by at least one type. See \code{\link{sisab_info}()} for all types.
#'
#' @return An integer vector of available years.
#'
#' @details
#' Availability by report type:
#' \itemize{
#'   \item \code{aps}: APS potential coverage (2021--present)
#'   \item \code{sb}: Oral health coverage (2023--present)
#'   \item \code{acs}: Community health agents (July 2007--present)
#'   \item \code{pns}: APS coverage in the National Health Plan
#'     (December 2020--May 2024)
#'   \item \code{ab}: Primary care coverage, previous method
#'     (July 2007--December 2020)
#'   \item \code{sb_v1}: Oral health coverage, previous method
#'     (July 2007--December 2024)
#' }
#'
#' The Ministry publishes each month with a lag of two to three months.
#'
#' @export
#' @family sisab
#'
#' @examples
#' sisab_years()
#' sisab_years(type = "aps")
sisab_years <- function(type = NULL) {
  if (is.null(type)) {
    return(2007L:as.integer(format(Sys.Date(), "%Y")))
  }
  period <- .sisab_period(.sisab_validate_type(type))
  (period[1] %/% 100L):(period[2] %/% 100L)
}


#' SISAB Module Information
#'
#' Displays information about the Primary Care Health Information System
#' (SISAB), including data sources, available report types, and usage guidance.
#'
#' @return A list with module information (invisibly).
#'
#' @export
#' @family sisab
#'
#' @examples
#' sisab_info()
sisab_info <- function() {
  cli::cli_h1(
    "SISAB \u2014 Sistema de Informa\u00e7\u00e3o em Sa\u00fade para a Aten\u00e7\u00e3o B\u00e1sica"
  )

  cli::cli_text("")
  cli::cli_text("Fonte:          Minist\u00e9rio da Sa\u00fade / SAPS")
  cli::cli_text("Acesso:         API REST (relatorioaps.saude.gov.br)")
  cli::cli_text(
    "Dados:          Cobertura da Aten\u00e7\u00e3o Prim\u00e1ria (dados agregados)"
  )
  cli::cli_text("Granularidade:  Mensal (por compet\u00eancia CNES)")

  cli::cli_h2("Dados dispon\u00edveis")
  cli::cli_bullets(c(
    "*" = "{.fun sisab_data}: Cobertura da aten\u00e7\u00e3o prim\u00e1ria",
    " " = "  {nrow(sisab_valid_types)} tipos de relat\u00f3rio, 4 n\u00edveis geogr\u00e1ficos",
    "*" = "{.fun sisab_variables}: Lista de vari\u00e1veis dispon\u00edveis"
  ))

  cli::cli_h2("Tipos de relat\u00f3rio")
  for (i in seq_len(nrow(sisab_valid_types))) {
    cli::cli_text(
      "  {sisab_valid_types$code[i]}   {sisab_valid_types$name[i]}"
    )
    cli::cli_text(
      "         {sisab_valid_types$description[i]}"
    )
  }

  cli::cli_h2("N\u00edveis geogr\u00e1ficos")
  cli::cli_text("  brazil        Total nacional")
  cli::cli_text("  region        5 macrorregi\u00f5es")
  cli::cli_text("  uf            27 estados")
  cli::cli_text("  municipality  ~5.570 munic\u00edpios")

  cli::cli_text("")
  cli::cli_alert_info(
    "Dados agregados (cobertura por munic\u00edpio/equipe/per\u00edodo), n\u00e3o microdados."
  )
  cli::cli_alert_info(
    "Dados via API REST p\u00fablica (n\u00e3o requer autentica\u00e7\u00e3o)."
  )
  cli::cli_alert_info(
    "O relat\u00f3rio de produ\u00e7\u00e3o (atendimentos) do portal SISAB est\u00e1 em manuten\u00e7\u00e3o."
  )

  invisible(list(
    name = "SISAB \u2014 Sistema de Informa\u00e7\u00e3o em Sa\u00fade para a Aten\u00e7\u00e3o B\u00e1sica",
    source = "API REST relatorioaps",
    n_types = nrow(sisab_valid_types),
    n_variables_aps = nrow(sisab_variables_aps),
    url = sisab_api_url
  ))
}


#' List SISAB Variables
#'
#' Returns a tibble with available variables in the SISAB coverage data,
#' including descriptions and value types.
#'
#' @param type Character. Report type to show variables for.
#'   \code{"aps"} (default), \code{"sb"}, \code{"acs"}, \code{"pns"},
#'   \code{"ab"}, or \code{"sb_v1"}.
#' @param search Character. Optional search term to filter variables by
#'   name or description. Case-insensitive and accent-insensitive.
#'
#' @return A tibble with columns: variable, description, type, section.
#'
#' @export
#' @family sisab
#'
#' @examples
#' sisab_variables()
#' sisab_variables(type = "sb")
#' sisab_variables(search = "cobertura")
sisab_variables <- function(type = "aps", search = NULL) {
  type <- .sisab_validate_type(type)
  result <- .sisab_get_variables_meta(type)

  result <- .search_metadata(result, search, c("variable", "description"))

  result
}


# -- internal helpers for sisab_data() ------------------------------------

#' Validate and resolve all sisab_data parameters
#' @noRd
.sisab_resolve_params <- function(year, type, level, month, uf, vars) {
  year <- .sisab_validate_year(year)
  type <- .sisab_validate_type(type)
  level <- .sisab_validate_level(level)
  month <- .validate_month(month)
  if (!is.null(uf)) {
    uf <- .sisab_validate_uf(uf)
  }
  if (!is.null(vars)) {
    .sisab_validate_vars(vars, type = type)
  }
  year <- .sisab_filter_period(year, month, type)

  if (level == "municipality" && is.null(uf) && length(month) > 3) {
    cli::cli_warn(c(
      "!" = "Downloading municipality-level data for all UFs may be slow.",
      "i" = "Consider specifying {.arg uf} to filter by state."
    ))
  }

  if (!is.null(uf) && level %in% c("uf", "municipality")) {
    target_ufs <- as.list(uf)
  } else {
    target_ufs <- list(NULL)
  }

  list(
    year = year,
    type = type,
    level = level,
    month = month,
    uf = uf,
    target_ufs = target_ufs
  )
}

#' Download loop for sisab_data: expand grid, download, bind
#' @noRd
.sisab_download_loop <- function(
  year,
  type,
  level,
  month,
  target_ufs,
  cache,
  cache_dir
) {
  combinations <- expand.grid(
    year = year,
    uf_idx = seq_along(target_ufs),
    stringsAsFactors = FALSE
  )

  n_combos <- nrow(combinations)
  if (n_combos > 1 || length(year) > 1) {
    cli::cli_inform(c(
      "i" = "Downloading {n_combos} request(s) ({length(year)} year(s))..."
    ))
  }

  labels <- vapply(
    seq_len(n_combos),
    function(i) {
      uf_val <- target_ufs[[combinations$uf_idx[i]]]
      uf_part <- if (!is.null(uf_val)) uf_val else "ALL"
      paste(type, level, uf_part, combinations$year[i])
    },
    character(1)
  )

  results <- .map_parallel(
    seq_len(n_combos),
    .delay = 0.5,
    .progress = "Downloading",
    function(i) {
      yr <- combinations$year[i]
      uf_val <- target_ufs[[combinations$uf_idx[i]]]
      tryCatch(
        {
          data <- .sisab_download_and_read(
            yr,
            .sisab_months_in_period(yr, month, type),
            type,
            level,
            uf = uf_val,
            cache = cache,
            cache_dir = cache_dir
          )
          if (is.null(data) || nrow(data) == 0) {
            return(NULL)
          }
          data$year <- as.integer(yr)
          data$type <- type
          dplyr::relocate(data, dplyr::any_of(c("year", "month", "type")))
        },
        error = function(e) conditionMessage(e)
      )
    }
  )

  # a failed request leaves its error message, an empty one leaves NULL
  succeeded <- vapply(results, is.data.frame, logical(1))
  failed_labels <- labels[!succeeded]
  errors <- unlist(results[!succeeded])
  results <- results[succeeded]

  if (length(results) == 0) {
    cli::cli_abort(c(
      "No data could be downloaded for the requested parameters.",
      if (length(errors) > 0) {
        c("x" = "{errors[[1]]}")
      } else {
        c("i" = "The source has not published these months.")
      }
    ))
  }

  list(data = dplyr::bind_rows(results), failed_labels = failed_labels)
}

# -- main orchestrator ----------------------------------------------------

#' Download SISAB Coverage Data
#'
#' Downloads and returns primary care coverage data from the SISAB
#' relatorioaps API. Data is aggregated (coverage indicators per
#' geographic unit and period), not individual-level microdata.
#'
#' @param year Integer. Year(s) of the data. Required.
#' @param type Character. Report type to download. Default: \code{"aps"}
#'   (APS coverage). See \code{\link{sisab_info}()} for all types.
#' @param level Character. Geographic aggregation level. Default:
#'   \code{"uf"}. One of: \code{"brazil"}, \code{"region"}, \code{"uf"},
#'   \code{"municipality"}.
#' @param month Integer. Month(s) to download (1--12). If NULL (default),
#'   downloads all the months the source has for the year.
#' @param uf Character. Two-letter state abbreviation to filter by when
#'   \code{level} is \code{"uf"} or \code{"municipality"}.
#'   If NULL (default), returns all states.
#'   Example: \code{"SP"}, \code{c("SP", "RJ")}.
#' @param vars Character vector. Variables to keep. If NULL (default),
#'   returns all available variables. Use \code{\link{sisab_variables}()}
#'   to see available variables.
#' @param cache Logical. If TRUE (default), caches downloaded data for
#'   faster future access.
#' @param cache_dir Character. Directory for caching. Default:
#'   \code{tools::R_user_dir("healthbR", "cache")}.
#'
#' @return A tibble with coverage data. Includes columns \code{year},
#'   \code{month} and \code{type} to identify the source when multiple
#'   years/types are combined. The other column names are preserved from the API
#'   (camelCase).
#'
#' @details
#' Data is fetched from the relatorioaps REST API
#' (\verb{https://relatorioaps.saude.gov.br}), the public reporting portal
#' for primary care in Brazil.
#'
#' Six report types are available:
#' \itemize{
#'   \item \code{"aps"} (default): APS potential coverage -- people the primary
#'     care teams (eSF, eAP, eSFR, eCR, eAPP) can serve, over the population.
#'     From 2021. It can exceed 100\%.
#'   \item \code{"sb"}: Oral health coverage -- dental care teams. From 2023.
#'   \item \code{"acs"}: Community health agents -- 575 people per agent. From
#'     July 2007.
#'   \item \code{"pns"}: APS coverage as monitored in the National Health Plan
#'     (\emph{Plano Nacional de Saude}; it is not the National Health Survey of
#'     \code{\link{pns_data}()}) -- people registered with teams paid by the
#'     Ministry. December 2020 to May 2024.
#'   \item \code{"ab"}: Primary care and family health coverage by the previous
#'     method. July 2007 to December 2020.
#'   \item \code{"sb_v1"}: Oral health coverage by the previous method. July
#'     2007 to December 2024.
#' }
#'
#' ## Comparing types and years
#' Each type has its own method, so do not join them in one series. An eSF team
#' counts as 3,450 people in \code{"ab"}, which stops at 100\%, and as 3,500 in
#' \code{"aps"}, which does not. In December 2023, oral health coverage was
#' 61.2\% in \code{"sb_v1"} and 46.5\% in \code{"sb"}. Within a type, coverage
#' also moves when the Ministry adopts a new population: \code{"aps"} went from
#' 87.8\% in December 2022 to 92.8\% in January 2023, when the population used
#' fell from 213.3 to 203.1 million.
#'
#' ## Months that are incomplete at the source
#' \code{sisab_data()} warns when a month has no teams, agents or registered
#' people at the source. In December 2026 that was the case of July 2007
#' (\code{"acs"}), May 2024 (\code{"pns"}), October 2024 (\code{"sb_v1"}) and
#' several months of 2026 (\code{"aps"} and \code{"sb"}).
#'
#' ## Cache
#' The Ministry recalculates past months without notice. Cached data are read
#' from the source again after 30 days, or after one day when a requested month
#' had not been published.
#'
#' For municipality-level data, it is recommended to filter by UF using the
#' \code{uf} parameter to avoid large downloads.
#'
#' ## Parallel downloads
#' When downloading multiple months, install \pkg{furrr} and \pkg{future} and
#' set a parallel plan to speed up downloads:
#' `future::plan(future::multisession, workers = 4)`. See
#' `vignette("healthbR")` for details.
#'
#' @export
#' @family sisab
#'
#' @seealso \code{\link{sisab_info}()} for report type descriptions,
#'   \code{\link{censo_populacao}()} for population denominators.
#'
#' @examplesIf interactive()
#' # APS coverage by state, January 2024
#' sisab_data(year = 2024, month = 1)
#'
#' # National total, full year 2023
#' sisab_data(year = 2023, level = "brazil")
#'
#' # Oral health coverage by UF
#' sisab_data(year = 2024, type = "sb", month = 6)
#'
#' # Primary care coverage before 2021, by the previous method
#' sisab_data(year = 2019, type = "ab", month = 12)
#'
#' # Municipality level for Sao Paulo
#' sisab_data(year = 2024, level = "municipality", uf = "SP", month = 1)
sisab_data <- function(
  year,
  type = "aps",
  level = "uf",
  month = NULL,
  uf = NULL,
  vars = NULL,
  cache = TRUE,
  cache_dir = NULL
) {
  params <- .sisab_resolve_params(year, type, level, month, uf, vars)

  dl <- .sisab_download_loop(
    year = params$year,
    type = params$type,
    level = params$level,
    month = params$month,
    target_ufs = params$target_ufs,
    cache = cache,
    cache_dir = cache_dir
  )

  .sisab_warn_incomplete(dl$data, params$type)

  lazy_select <- if (!is.null(vars)) {
    unique(c("year", "month", "type", vars))
  }

  .data_return(
    dl$data,
    select_cols = lazy_select,
    failed_labels = dl$failed_labels,
    module_name = "SISAB"
  )
}


#' Show SISAB Cache Status
#'
#' Shows information about cached SISAB data files.
#'
#' @param cache_dir Character. Cache directory path. Default:
#'   \code{tools::R_user_dir("healthbR", "cache")}.
#'
#' @return A tibble with cache file information (invisibly).
#'
#' @export
#' @family sisab
#'
#' @examples
#' sisab_cache_status()
sisab_cache_status <- function(cache_dir = NULL) {
  .cache_status("sisab", "SISAB", .sisab_cache_dir(cache_dir))
}


#' Clear SISAB Cache
#'
#' Deletes cached SISAB data files.
#'
#' @param cache_dir Character. Cache directory path. Default:
#'   \code{tools::R_user_dir("healthbR", "cache")}.
#'
#' @return Invisible NULL.
#'
#' @export
#' @family sisab
#'
#' @examplesIf interactive()
#' sisab_clear_cache()
sisab_clear_cache <- function(cache_dir = NULL) {
  .clear_cache("sisab", "SISAB", .sisab_cache_dir(cache_dir))
}
