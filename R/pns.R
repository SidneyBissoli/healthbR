# pns functions for healthbR package
# functions to download and process PNS (Pesquisa Nacional de Saude) data
# includes microdata access via FTP and tabulated data via SIDRA API

# ============================================================================
# internal constants and data
# ============================================================================

#' PNS URL patterns for FTP access
#' @noRd
pns_url_patterns <- list(
  base_url = "https://ftp.ibge.gov.br/PNS",
  "2013" = list(
    data = "https://ftp.ibge.gov.br/PNS/2013/Microdados/Dados/PNS_2013.zip",
    dict = "https://ftp.ibge.gov.br/PNS/2013/Microdados/Documentacao/Dicionario_e_input_20200930.zip"
  ),
  "2019" = list(
    data = "https://ftp.ibge.gov.br/PNS/2019/Microdados/Dados/PNS_2019_20220525.zip",
    dict = "https://ftp.ibge.gov.br/PNS/2019/Microdados/Documentacao/Dicionario_e_input_20220530.zip"
  )
)

# ============================================================================
# internal helper functions
# ============================================================================

#' Get PNS cache directory
#' @noRd
pns_cache_dir <- function(cache_dir = NULL) {
  .module_cache_dir("pns", cache_dir)
}

#' Validate PNS year parameter
#' @noRd
validate_pns_year <- function(year) {
  available <- c(2013L, 2019L)

  if (is.null(year)) {
    return(available)
  }

  year <- as.integer(year)
  invalid <- year[!year %in% available]

  if (length(invalid) > 0) {
    cli::cli_abort(c(
      "Invalid year{?s}: {.val {invalid}}",
      "i" = "Available years: {.val {available}}"
    ))
  }

  year
}

#' Download PNS microdata file
#' @noRd
pns_download_data <- function(year, cache_dir, refresh = FALSE) {
  year_char <- as.character(year)
  url_info <- pns_url_patterns[[year_char]]

  if (is.null(url_info)) {
    cli::cli_abort("No URL pattern found for year {year}")
  }

  # define file paths
  zip_filename <- basename(url_info$data)
  zip_path <- file.path(cache_dir, zip_filename)

  # check if already downloaded

  if (file.exists(zip_path) && !refresh) {
    cli::cli_alert_info("Using cached file: {.file {zip_path}}")
    return(zip_path)
  }

  # download
  cli::cli_inform("Downloading PNS {year} data from IBGE...")
  cli::cli_inform("URL: {.url {url_info$data}}")
  cli::cli_inform("This may take a few minutes...")

  tryCatch(
    {
      curl::curl_download(url_info$data, zip_path, quiet = FALSE)
      cli::cli_alert_success("Download complete: {.file {zip_path}}")
    },
    error = function(e) {
      if (file.exists(zip_path)) {
        file.remove(zip_path)
      }
      cli::cli_abort("Download failed: {e$message}")
    }
  )

  zip_path
}

#' Parse IBGE's SAS input program for the PNS microdata
#'
#' Each field is a line "@00001 V0001 $2. /*...*/": start position, name and
#' informat. A "$" marks a character field; the others are numeric, with the
#' decimal point written in the data (e.g. "00067.97333333").
#' @param input_path Path to `input_PNS_<year>.txt` (latin1).
#' @return Tibble with `variable`, `start`, `width` and `character`.
#' @noRd
.pns_parse_input <- function(input_path) {
  con <- file(input_path, encoding = "latin1")
  on.exit(close(con))
  lines <- enc2utf8(readLines(con, warn = FALSE))

  fields <- stringr::str_match(
    lines,
    "^\\s*@0*(\\d+)\\s+(\\w+)\\s+(\\$?)(\\d+)\\.(\\d*)"
  )
  fields <- fields[!is.na(fields[, 1]), , drop = FALSE]

  if (nrow(fields) == 0) {
    cli::cli_abort(
      "Could not parse the PNS input program {.file {input_path}}."
    )
  }

  tibble::tibble(
    variable = fields[, 3],
    start = as.integer(fields[, 2]),
    width = as.integer(fields[, 5]),
    character = fields[, 4] == "$"
  )
}

#' Get the PNS reading layout for a year
#'
#' The microdata ZIP holds only the fixed-width text file; the layout comes
#' in IBGE's documentation ZIP (the same one as the dictionary).
#' @return Tibble from `.pns_parse_input()`.
#' @noRd
.pns_input_spec <- function(year, cache_dir, refresh = FALSE) {
  spec_file <- file.path(cache_dir, stringr::str_c("pns_input_", year, ".rds"))
  if (file.exists(spec_file) && !refresh) {
    return(readRDS(spec_file))
  }

  dl <- .pns_download_dictionary(year, cache_dir, refresh)
  on.exit(unlink(dl$temp_dir, recursive = TRUE), add = TRUE)

  input_path <- dl$extracted_files[grepl(
    "^input.*\\.txt$",
    basename(dl$extracted_files),
    ignore.case = TRUE
  )]
  if (length(input_path) == 0) {
    cli::cli_abort(c(
      "Could not find the input program in the PNS {year} documentation.",
      "i" = "Files found: {.val {basename(dl$extracted_files)}}"
    ))
  }

  spec <- .pns_parse_input(input_path[1])
  saveRDS(spec, spec_file)
  spec
}

#' Read PNS microdata from ZIP file
#'
#' All columns are read as character (as cached); see `.pns_type_columns()`.
#' @param zip_path Path to the microdata ZIP.
#' @param year PNS year.
#' @param spec Layout from `.pns_input_spec()`.
#' @noRd
pns_read_microdata <- function(zip_path, year, spec) {
  cli::cli_inform("Reading PNS {year} microdata...")

  contents <- utils::unzip(zip_path, list = TRUE)
  txt <- contents$Name[grepl("\\.txt$", contents$Name, ignore.case = TRUE)]
  if (length(txt) == 0) {
    cli::cli_abort(c(
      "Could not find data files in PNS {year} archive",
      "i" = "Files found: {.val {contents$Name}}"
    ))
  }

  temp_dir <- tempfile("pns_")
  dir.create(temp_dir)
  on.exit(unlink(temp_dir, recursive = TRUE), add = TRUE)
  utils::unzip(zip_path, files = txt[1], exdir = temp_dir)

  data <- readr::read_fwf(
    file.path(temp_dir, txt[1]),
    col_positions = readr::fwf_positions(
      start = spec$start,
      end = spec$start + spec$width - 1L,
      col_names = spec$variable
    ),
    col_types = readr::cols(.default = readr::col_character()),
    # a lone "." is the SAS missing value
    na = c("", "."),
    trim_ws = TRUE,
    progress = FALSE,
    locale = readr::locale(encoding = "latin1")
  )

  # every line must be as long as the layout (1548 bytes in 2019)
  if (ncol(data) != nrow(spec)) {
    cli::cli_abort(
      "PNS {year}: expected {nrow(spec)} columns, read {ncol(data)}."
    )
  }

  data |>
    dplyr::mutate(year = as.integer(year), .before = 1)
}

#' Convert the numeric fields of PNS microdata
#'
#' Uses IBGE's own informats: fields without "$" are numeric. Coded fields
#' (UF, stratum, answers) keep their leading zeros as character. A field the
#' editions read differently (P018: numeric in one, "$" in the other) stays
#' character, so the years can be bound.
#' @param data Microdata, all character.
#' @param specs List of layouts from `.pns_input_spec()`, one per year.
#' @noRd
.pns_type_columns <- function(data, specs) {
  all_specs <- dplyr::bind_rows(specs)
  is_char <- tapply(all_specs$character, all_specs$variable, any)
  numeric_vars <- intersect(names(is_char)[!is_char], names(data))
  data |>
    dplyr::mutate(dplyr::across(
      dplyr::all_of(numeric_vars),
      \(x) as.numeric(x)
    ))
}

# ============================================================================
# public api functions - basic info
# ============================================================================

#' List available PNS survey years
#'
#' Returns a character vector with available PNS survey years.
#'
#' @return A character vector of available years.
#'
#' @export
#'
#' @examples
#' pns_years()
pns_years <- function() {
  c("2013", "2019")
}

#' PNS survey information
#'
#' Displays information about the PNS survey and returns metadata.
#'
#' @param year Numeric. Year to get specific information about.
#'   NULL shows general info.
#'
#' @return Invisibly returns a list with survey metadata.
#'
#' @export
#'
#' @examples
#' pns_info()
#' pns_info(2019)
pns_info <- function(year = NULL) {
  info <- list(
    name = "Pesquisa Nacional de Sa\u00fade (PNS)",
    name_en = "National Health Survey",
    institution = "IBGE - Instituto Brasileiro de Geografia e Estat\u00edstica",
    partner = "Minist\u00e9rio da Sa\u00fade",
    available_years = pns_years(),
    description = paste0(
      "A PNS \u00e9 uma pesquisa domiciliar que investiga as condi\u00e7\u00f5es de ",
      "sa\u00fade da popula\u00e7\u00e3o brasileira, incluindo estilo de vida, ",
      "preval\u00eancia de doen\u00e7as cr\u00f4nicas, acesso a servi\u00e7os de sa\u00fade, ",
      "entre outros temas."
    ),
    url = "https://www.ibge.gov.br/estatisticas/sociais/saude/9160-pesquisa-nacional-de-saude.html",
    ftp_url = "https://ftp.ibge.gov.br/PNS/",
    sidra_url = "https://sidra.ibge.gov.br/pesquisa/pns",
    sidra_tables = nrow(pns_sidra_catalog_internal),
    citation = paste0(
      "IBGE - Instituto Brasileiro de Geografia e Estat\u00edstica. ",
      "Pesquisa Nacional de Sa\u00fade. Rio de Janeiro: IBGE."
    )
  )

  # year-specific information
  # counts measured in the microdata; they match IBGE's publications
  year_info <- list(
    "2013" = list(
      sample_size = "64,348 households interviewed; 60,202 selected residents (18+)",
      reference_period = "August 2013 - February 2014",
      modules = pns_modules(2013)$module,
      notes = "First edition of PNS"
    ),
    "2019" = list(
      sample_size = "94,114 households interviewed; 90,846 selected residents (15+)",
      reference_period = "August 2019 - March 2020",
      modules = pns_modules(2019)$module,
      notes = "Second edition; selected resident aged 15 or more"
    )
  )

  # display information
  cli::cli_h1("Pesquisa Nacional de Sa\u00fade (PNS)")
  cli::cli_text("")
  cli::cli_text(info$description)
  cli::cli_text("")
  cli::cli_alert_info("Institution: {info$institution}")
  cli::cli_alert_info("Partner: {info$partner}")
  cli::cli_alert_info(
    "Available years: {stringr::str_c(info$available_years, collapse = ', ')}"
  )
  cli::cli_alert_info("SIDRA tables: {info$sidra_tables}")
  cli::cli_text("")
  cli::cli_h2("Data access")
  cli::cli_alert("Microdata (individual records): {.fn pns_data}")
  cli::cli_alert("Tabulated indicators (SIDRA API): {.fn pns_sidra_data}")
  cli::cli_text("")
  cli::cli_text("URL: {.url {info$url}}")
  cli::cli_text("FTP: {.url {info$ftp_url}}")
  cli::cli_text("SIDRA: {.url {info$sidra_url}}")

  if (!is.null(year)) {
    year_char <- as.character(year)
    if (year_char %in% names(year_info)) {
      yi <- year_info[[year_char]]
      cli::cli_text("")
      cli::cli_h2("PNS {year}")
      cli::cli_alert_info("Sample size: {yi$sample_size}")
      cli::cli_alert_info("Reference period: {yi$reference_period}")
      cli::cli_alert_info(
        "Modules: {stringr::str_c(yi$modules, collapse = ', ')}"
      )
      if (!is.null(yi$notes)) {
        cli::cli_alert_info("Notes: {yi$notes}")
      }
      info$year_details <- yi
    }
  }

  invisible(info)
}

#' List PNS survey modules
#'
#' Returns the questionnaire modules of each PNS edition, as headed in
#' IBGE's variable dictionaries. Module letters are not stable across
#' editions: medical care is X in 2013 and H in 2019; violence, part of O in
#' 2013, is its own module V in 2019.
#'
#' @param year Numeric. Year to get modules for (2013 or 2019).
#'   NULL returns modules for all years. Default is NULL.
#'
#' @return A tibble with columns `module`, `name`, `name_en`, `year_2013`
#'   and `year_2019` (whether the edition has the module).
#'
#' @export
#'
#' @examples
#' pns_modules()
#' pns_modules(year = 2019)
pns_modules <- function(year = NULL) {
  modules <- tibble::tribble(
    ~module , ~name                                                                                , ~name_en                                                        , ~year_2013 , ~year_2019 ,
    "A"     , "Informa\u00e7\u00f5es do domic\u00edlio"                                            , "Household information"                                         , TRUE       , TRUE       ,
    "B"     , "Visitas domiciliares de equipe de Sa\u00fade da Fam\u00edlia e agentes de endemias" , "Home visits by Family Health teams and endemic disease agents" , TRUE       , TRUE       ,
    "C"     , "Caracter\u00edsticas gerais dos moradores"                                          , "General characteristics of residents"                          , TRUE       , TRUE       ,
    "D"     , "Caracter\u00edsticas de educa\u00e7\u00e3o dos moradores"                           , "Education"                                                     , TRUE       , TRUE       ,
    "E"     , "Trabalho dos moradores"                                                             , "Work"                                                          , TRUE       , TRUE       ,
    "F"     , "Rendimentos"                                                                        , "Income"                                                        , TRUE       , TRUE       ,
    "G"     , "Pessoas com defici\u00eancias"                                                      , "Persons with disabilities"                                     , TRUE       , TRUE       ,
    "H"     , "Atendimento m\u00e9dico"                                                            , "Medical care"                                                  , FALSE      , TRUE       ,
    "I"     , "Cobertura de plano de sa\u00fade"                                                   , "Health insurance coverage"                                     , TRUE       , TRUE       ,
    "J"     , "Utiliza\u00e7\u00e3o de servi\u00e7os de sa\u00fade"                                , "Health services utilization"                                   , TRUE       , TRUE       ,
    "K"     , "Sa\u00fade dos indiv\u00edduos com 60 anos ou mais"                                 , "Health of people aged 60 or more"                              , TRUE       , TRUE       ,
    "L"     , "Crian\u00e7as com menos de 2 anos"                                                  , "Children under 2"                                              , TRUE       , TRUE       ,
    "M"     , "Caracter\u00edsticas do trabalho e apoio social"                                    , "Work characteristics and social support"                       , TRUE       , TRUE       ,
    "N"     , "Percep\u00e7\u00e3o do estado de sa\u00fade"                                        , "Health status perception"                                      , TRUE       , TRUE       ,
    "O"     , "Acidentes (e viol\u00eancias, em 2013)"                                             , "Accidents (and violence, in 2013)"                             , TRUE       , TRUE       ,
    "P"     , "Estilos de vida"                                                                    , "Lifestyles"                                                    , TRUE       , TRUE       ,
    "Q"     , "Doen\u00e7as cr\u00f4nicas"                                                         , "Chronic diseases"                                              , TRUE       , TRUE       ,
    "R"     , "Sa\u00fade da mulher"                                                               , "Women's health"                                                , TRUE       , TRUE       ,
    "S"     , "Atendimento pr\u00e9-natal"                                                         , "Prenatal care"                                                 , TRUE       , TRUE       ,
    "T"     , "Doen\u00e7as transmiss\u00edveis"                                                   , "Communicable diseases"                                         , FALSE      , TRUE       ,
    "U"     , "Sa\u00fade bucal"                                                                   , "Oral health"                                                   , TRUE       , TRUE       ,
    "V"     , "Viol\u00eancia"                                                                     , "Violence"                                                      , FALSE      , TRUE       ,
    "W"     , "Antropometria (e press\u00e3o arterial, em 2013)"                                   , "Anthropometry (and blood pressure, in 2013)"                   , TRUE       , TRUE       ,
    "X"     , "Atendimento m\u00e9dico"                                                            , "Medical care"                                                  , TRUE       , FALSE      ,
    "Y"     , "Atividade sexual"                                                                   , "Sexual activity"                                               , FALSE      , TRUE       ,
    "Z"     , "Paternidade e pr\u00e9-natal do parceiro"                                           , "Paternity and partner's prenatal care"                         , FALSE      , TRUE
  )

  if (!is.null(year)) {
    year <- validate_pns_year(year)
    keep <- (2013L %in% year & modules$year_2013) |
      (2019L %in% year & modules$year_2019)
    modules <- modules[keep, ]
  }

  modules
}

#' Download and extract PNS dictionary ZIP to temp directory
#' @param year Integer. Validated PNS year.
#' @param cache_dir Character. Resolved cache directory path.
#' @param refresh Logical. Force re-download.
#' @return A list with `extracted_files` (character vector of paths).
#' @noRd
.pns_download_dictionary <- function(year, cache_dir, refresh) {
  year_char <- as.character(year)
  url_info <- pns_url_patterns[[year_char]]

  if (is.null(url_info) || is.null(url_info$dict)) {
    cli::cli_abort("No dictionary URL found for year {year}")
  }

  zip_filename <- basename(url_info$dict)
  zip_path <- file.path(cache_dir, zip_filename)

  # download if needed
  if (!file.exists(zip_path) || refresh) {
    cli::cli_inform("Downloading PNS {year} dictionary from IBGE...")
    cli::cli_inform("URL: {.url {url_info$dict}}")

    tryCatch(
      {
        curl::curl_download(url_info$dict, zip_path, quiet = FALSE)
        cli::cli_alert_success("Download complete: {.file {zip_path}}")
      },
      error = function(e) {
        if (file.exists(zip_path)) {
          file.remove(zip_path)
        }
        cli::cli_abort("Download failed: {e$message}")
      }
    )
  }

  # extract
  cli::cli_inform("Extracting dictionary...")
  temp_dir <- file.path(tempdir(), paste0("pns_dict_", year))
  if (dir.exists(temp_dir)) {
    unlink(temp_dir, recursive = TRUE)
  }
  dir.create(temp_dir)
  utils::unzip(zip_path, exdir = temp_dir)

  extracted_files <- list.files(temp_dir, recursive = TRUE, full.names = TRUE)
  list(extracted_files = extracted_files, temp_dir = temp_dir)
}

#' Parse IBGE's PNS dictionary spreadsheet
#'
#' The sheet has one row per variable (start position, width, name, question
#' number, question text) followed by one row per answer category; headings
#' such as "Modulo J - ..." sit in the first column and give the module.
#' @param extracted_files Character vector of extracted file paths.
#' @param year Integer. PNS year (added as column).
#' @return A tibble, one row per variable and category.
#' @noRd
.pns_parse_dictionary <- function(extracted_files, year) {
  xls <- extracted_files[grepl(
    "\\.xlsx?$",
    extracted_files,
    ignore.case = TRUE
  )]
  if (length(xls) == 0) {
    return(NULL)
  }
  rlang::check_installed("readxl", reason = "to read the PNS dictionary")

  sheet <- readxl::read_excel(
    xls[1],
    col_names = FALSE,
    col_types = "text",
    .name_repair = "minimal"
  )
  if (ncol(sheet) < 7) {
    return(NULL)
  }
  sheet <- sheet[, 1:7]
  names(sheet) <- c(
    "position",
    "length",
    "variable",
    "question",
    "description",
    "category",
    "category_label"
  )

  first <- stringr::str_squish(sheet$position)
  is_var <- grepl("^\\d+$", first) & !is.na(sheet$variable)
  # headings: "Parte 3 - ...", "Modulo J - ...", "Variaveis derivadas"
  heading <- .strip_accents(tolower(first))
  is_heading <- !is_var &
    grepl("^(modulo|parte|variaveis)\\b", heading)

  section <- ifelse(is_heading, first, NA_character_)
  section <- .pns_fill_down(section)
  module <- stringr::str_match(
    .pns_fill_down(ifelse(is_heading, heading, NA_character_)),
    "^modulo\\s+([a-z])\\b"
  )[, 2]

  var_id <- cumsum(is_var)
  # category rows: below a variable, with a code or a label
  is_cat <- !is_var &
    !is_heading &
    var_id > 0 &
    (!is.na(sheet$category) | !is.na(sheet$category_label))

  vars <- tibble::tibble(
    id = var_id[is_var],
    year = as.integer(year),
    module = toupper(module[is_var]),
    section = section[is_var],
    # the sheet writes "k055" for the K055 of the data
    variable = toupper(stringr::str_squish(sheet$variable[is_var])),
    position = as.integer(first[is_var]),
    length = as.integer(sheet$length[is_var]),
    question = stringr::str_squish(sheet$question[is_var]),
    description = stringr::str_squish(sheet$description[is_var])
  )
  # a variable row may carry its first category on the same line
  cats <- tibble::tibble(
    id = var_id[is_cat | is_var],
    category = stringr::str_squish(sheet$category[is_cat | is_var]),
    category_label = stringr::str_squish(
      sheet$category_label[is_cat | is_var]
    )
  )
  cats <- cats[!is.na(cats$category) | !is.na(cats$category_label), ]

  dict <- dplyr::left_join(vars, cats, by = "id", relationship = "one-to-many")
  dict$id <- NULL
  dict
}

#' Fill NA values with the last non-NA value above
#' @noRd
.pns_fill_down <- function(x) {
  idx <- cumsum(!is.na(x))
  c(NA, x[!is.na(x)])[idx + 1]
}

#' Download PNS variable dictionary
#'
#' Downloads and returns IBGE's variable dictionary for the PNS microdata,
#' one row per variable and answer category.
#'
#' @param year Numeric. Year to get dictionary for (2013 or 2019).
#'   Default is 2019.
#' @param cache_dir Character. Directory for caching downloaded files.
#'   Default uses `tools::R_user_dir("healthbR", "cache")`.
#' @param refresh Logical. If TRUE, re-download even if file exists in cache.
#'   Default is FALSE.
#'
#' @return A tibble with columns `year`, `module` (questionnaire module
#'   letter; `NA` for identification, sampling and derived variables),
#'   `section` (IBGE's heading), `variable`, `position`, `length`,
#'   `question` (number in the questionnaire), `description`, `category`
#'   (answer code) and `category_label`. Variables without listed answers
#'   (ages, weights) have one row with `NA` category.
#'
#' @section Data source:
#' Dictionaries are downloaded from the IBGE FTP server:
#' \verb{https://ftp.ibge.gov.br/PNS/}
#'
#' @export
#'
#' @examplesIf interactive()
#' # get dictionary for 2019
#' dict <- pns_dictionary(year = 2019, cache_dir = tempdir())
#'
#' # get dictionary for 2013
#' dict_2013 <- pns_dictionary(year = 2013, cache_dir = tempdir())
pns_dictionary <- function(year = 2019, cache_dir = NULL, refresh = FALSE) {
  year <- validate_pns_year(year)
  if (length(year) > 1) {
    year <- year[1]
    cli::cli_inform(
      "Using year {year} for dictionary (only one year at a time)."
    )
  }

  cache_dir <- pns_cache_dir(cache_dir)

  # "v2": caches written before 0.4.1 hold the unparsed sheet
  dict_cache_file <- file.path(
    cache_dir,
    stringr::str_c("pns_dictionary_v2_", year, ".rds")
  )
  if (file.exists(dict_cache_file) && !refresh) {
    return(readRDS(dict_cache_file))
  }

  dl <- .pns_download_dictionary(year, cache_dir, refresh)
  on.exit(unlink(dl$temp_dir, recursive = TRUE), add = TRUE)

  dict_df <- .pns_parse_dictionary(dl$extracted_files, year)

  if (is.null(dict_df) || nrow(dict_df) == 0) {
    cli::cli_abort(c(
      "Could not find or read dictionary file for PNS {year}",
      "i" = "Files found: {.val {basename(dl$extracted_files)}}"
    ))
  }

  saveRDS(dict_df, dict_cache_file)
  dict_df
}

#' List PNS variables
#'
#' Returns the variables of the PNS microdata, one row each, from
#' \code{\link{pns_dictionary}}.
#'
#' @param year Numeric. Year to get variables for (2013 or 2019).
#'   Default is 2019.
#' @param module Character. Filter by questionnaire module (e.g., "J", "K",
#'   "Q"); see \code{\link{pns_modules}}. NULL returns all. Default is NULL.
#' @param cache_dir Character. Directory for caching downloaded files.
#'   Default uses `tools::R_user_dir("healthbR", "cache")`.
#' @param refresh Logical. If TRUE, re-download even if file exists in cache.
#'   Default is FALSE.
#'
#' @return A tibble with columns `year`, `module`, `variable`, `question`
#'   and `description`.
#'
#' @export
#'
#' @examplesIf interactive()
#' # list all variables for 2019
#' pns_variables(year = 2019, cache_dir = tempdir())
#'
#' # list variables for a specific module
#' pns_variables(year = 2019, module = "J", cache_dir = tempdir())
pns_variables <- function(
  year = 2019,
  module = NULL,
  cache_dir = NULL,
  refresh = FALSE
) {
  dict <- pns_dictionary(
    year = year,
    cache_dir = cache_dir,
    refresh = refresh
  )

  result <- dict[
    !duplicated(dict$variable),
    c("year", "module", "variable", "question", "description")
  ]

  if (!is.null(module)) {
    wanted <- toupper(module)
    result <- result[!is.na(result$module) & result$module %in% wanted, ]
  }

  result
}

# ============================================================================
# public api functions - microdata
# ============================================================================

#' Try lazy evaluation for PNS data
#' @param year Integer vector. Validated PNS years.
#' @param vars Character vector or NULL. Variable selection.
#' @param lazy Logical. Whether lazy mode is requested.
#' @param backend Character. "arrow" or "duckdb".
#' @param cache_dir Character. Resolved cache directory.
#' @return Lazy query object or NULL.
#' @noRd
.pns_try_lazy <- function(
  year,
  vars,
  lazy,
  backend,
  cache_dir,
  complete = FALSE
) {
  if (!isTRUE(lazy)) {
    return(NULL)
  }
  cache_dir_resolved <- .module_cache_dir("pns", cache_dir)
  year_filter <- if (!is.null(year)) as.integer(year) else NULL
  select_cols <- if (!is.null(vars)) unique(c("year", vars)) else NULL
  .lazy_return(
    cache_dir_resolved,
    "pns_microdata",
    backend,
    filters = if (!is.null(year_filter)) list(year = year_filter) else list(),
    select_cols = select_cols,
    complete = complete
  )
}

#' Download/cache loop for PNS microdata years
#' @param year Integer vector. Years to download.
#' @param cache_dir Character. Resolved cache directory.
#' @param refresh Logical. Force re-download.
#' @param dataset_name Character. Partitioned dataset name.
#' @return List of tibbles, one per year.
#' @noRd
.pns_download_loop <- function(year, cache_dir, refresh, dataset_name) {
  .map_parallel(year, .progress = "Downloading", function(y) {
    target_year <- as.integer(y)

    # check partitioned cache first
    if (
      !refresh &&
        .has_arrow() &&
        .has_partitioned_cache(cache_dir, dataset_name)
    ) {
      cached <- .cache_read_partition(
        cache_dir,
        dataset_name,
        list(year = target_year)
      )
      if (!is.null(cached)) {
        cli::cli_inform("Loading PNS {y} from cache...")
        return(cached)
      }
    }

    # download and read (all character, as cached)
    zip_path <- pns_download_data(y, cache_dir, refresh)
    spec <- .pns_input_spec(target_year, cache_dir, refresh)
    data <- pns_read_microdata(zip_path, y, spec)

    # write to partitioned cache
    .cache_append_partitioned(data, cache_dir, dataset_name, c("year"))

    data
  })
}

#' Select variables from combined PNS data
#' @param combined_data Tibble. Combined PNS microdata.
#' @param vars Character vector or NULL. Variables to select.
#' @return Filtered tibble.
#' @noRd
.pns_select_vars <- function(combined_data, vars) {
  if (is.null(vars)) {
    return(combined_data)
  }

  vars <- toupper(vars)
  vars_to_select <- unique(c("year", vars))
  available_vars <- names(combined_data)
  missing_vars <- setdiff(vars_to_select, available_vars)
  if (length(missing_vars) > 0) {
    cli::cli_warn("Variable{?s} not found: {.val {missing_vars}}")
  }
  vars_to_select <- intersect(vars_to_select, available_vars)
  combined_data |>
    dplyr::select(dplyr::all_of(vars_to_select))
}

#' Download PNS microdata
#'
#' Downloads and returns PNS microdata for specified years from the IBGE FTP.
#' Data is cached locally to avoid repeated downloads. When the `arrow` package
#' is installed, data is cached in parquet format for faster subsequent reads.
#'
#' @param year Numeric or vector. Year(s) to download (2013, 2019).
#'   Use NULL to download all available years. Default is NULL.
#' @param vars Character vector. Variables to select. Use NULL for all variables.
#'   Default is NULL.
#' @param cache_dir Character. Directory for caching downloaded files.
#'   Default uses `tools::R_user_dir("healthbR", "cache")`.
#' @param refresh Logical. If TRUE, re-download even if file exists in cache.
#'   Default is FALSE.
#'
#' @param lazy Logical. If TRUE, returns a lazy query object instead of a
#'   tibble. Requires the \pkg{arrow} package. The lazy object supports
#'   dplyr verbs (filter, select, mutate, etc.) which are pushed down
#'   to the query engine before collecting into memory. Call
#'   \code{dplyr::collect()} to materialize the result. Default: FALSE.
#' @param backend Character. Backend for lazy evaluation: \code{"arrow"}
#'   (default) or \code{"duckdb"}. Only used when \code{lazy = TRUE}.
#'   DuckDB backend requires the \pkg{duckdb} package.
#'
#' @return A tibble with PNS microdata.
#'
#' @details
#' The PNS (Pesquisa Nacional de Saude) is a household survey conducted by IBGE
#' in partnership with the Ministry of Health. It provides comprehensive data on
#' health conditions, lifestyle, and healthcare access of the Brazilian population.
#'
#' ## Reading
#'
#' IBGE publishes each edition as one fixed-width file; the layout comes
#' from IBGE's SAS input program in the documentation ZIP, which is also
#' downloaded. Fields IBGE reads as numeric (weights, counts, measures) are
#' returned as numbers; coded fields (UF, stratum, answers) stay character,
#' with their leading zeros. A lone "." (the SAS missing value) becomes `NA`.
#' With `lazy = TRUE` every column is character, as cached.
#'
#' ## Survey design variables
#'
#' The design has strata `V0024` and primary sampling units `UPA_PNS`. The
#' weights IBGE uses for its own indicators are the calibrated ones:
#' - `V00281`: households and all residents.
#' - `V00291`: the selected resident (the individual questionnaire).
#' - `V00301` (2019 only): the selected resident in the anthropometry
#'   subsample.
#'
#' `V0028`, `V0029` and `V0030` are the same weights before calibration;
#' `V00282`, `V00292` and `V00302` are the population projections and
#' `V00283`, `V00293` and `V00303` the projection domains used to calibrate.
#'
#' ## Parallel downloads
#' When downloading multiple years, install \pkg{furrr} and \pkg{future} and
#' set a parallel plan to speed up downloads:
#' `future::plan(future::multisession, workers = 4)`. See
#' `vignette("healthbR")` for details.
#'
#' @section Data source:
#' Data is downloaded from the IBGE FTP server:
#' \verb{https://ftp.ibge.gov.br/PNS/}
#'
#' @export
#'
#' @examplesIf interactive()
#' # download PNS 2019 data
#' df <- pns_data(year = 2019, cache_dir = tempdir())
#'
#' # download all years
#' df_all <- pns_data(cache_dir = tempdir())
#'
#' # select specific variables
#' df_subset <- pns_data(
#'   year = 2019,
#'   vars = c("V0001", "C006", "C008", "V0028"),
#'   cache_dir = tempdir()
#' )
pns_data <- function(
  year = NULL,
  vars = NULL,
  cache_dir = NULL,
  refresh = FALSE,
  lazy = FALSE,
  backend = c("arrow", "duckdb")
) {
  # validate inputs
  year <- validate_pns_year(year)
  cache_dir <- pns_cache_dir(cache_dir)
  backend <- match.arg(backend)

  # lazy evaluation: return from partitioned cache if available
  ds <- .pns_try_lazy(year, vars, lazy, backend, cache_dir, complete = TRUE)
  if (!is.null(ds)) {
    return(ds)
  }

  # download and load data for each year
  dataset_name <- "pns_microdata"
  data_list <- .pns_download_loop(year, cache_dir, refresh, dataset_name)
  combined_data <- dplyr::bind_rows(data_list)
  specs <- lapply(year, .pns_input_spec, cache_dir = cache_dir)
  combined_data <- .pns_type_columns(combined_data, specs)

  # if lazy was requested, return from cache after download
  ds <- .pns_try_lazy(year, vars, lazy, backend, cache_dir)
  if (!is.null(ds)) {
    return(ds)
  }

  # select variables if specified
  combined_data <- .pns_select_vars(combined_data, vars)

  # report
  years_in_data <- unique(combined_data$year)
  cli::cli_alert_success(
    "Loaded {.val {nrow(combined_data)}} observations from {.val {length(years_in_data)}} year{?s}: {.val {years_in_data}}"
  )

  combined_data
}

# ============================================================================
# public api functions - SIDRA
# ============================================================================

#' Shape the internal SIDRA catalog for users
#' @noRd
.pns_sidra_catalog <- function() {
  cat_ <- pns_sidra_catalog_internal
  editions <- as.integer(pns_years())
  tibble::tibble(
    table_code = cat_$table_code,
    table_name = cat_$table_name,
    theme = cat_$subject,
    years = purrr::map2(
      cat_$first_year,
      cat_$last_year,
      \(a, b) as.character(editions[editions >= a & editions <= b])
    ),
    territorial_levels = strsplit(cat_$levels, ",", fixed = TRUE)
  )
}

#' Theme names of healthbR 0.4.0 and the IBGE subject that replaces each
#'
#' Used only to point users of the old names to the new ones; the old
#' catalog these names belonged to listed tables under wrong names.
#' @noRd
pns_old_themes <- c(
  health_perception = "Percepcao do estado de saude",
  chronic_diseases = "Doencas cronicas",
  tobacco = "Tabagismo",
  alcohol = "Uso de alcool",
  physical_activity = "Atividade fisica",
  nutrition = "Alimentacao",
  health_services = "Uso de servico de saude",
  health_insurance = "Cobertura de plano de saude",
  womens_health = "Saude da mulher",
  oral_health = "Higiene e saude bucal",
  accidents_violence = "Acidentes\", \"Violencia",
  disability = "Deficiencia",
  elderly = "Idosos",
  anthropometry = "Antropometria",
  child_health = "Criancas com menos de 2 anos",
  housing = "Caracteristicas do domicilio e servicos domiciliares de saude",
  work_health = "Caracteristicas do trabalho e apoio social",
  social_capital = "Caracteristicas do trabalho e apoio social",
  mental_health = NA,
  medications = NA,
  lifestyle = NA
)

#' Match theme names against IBGE's subjects
#'
#' A theme must name a whole IBGE subject; case, accents and extra spaces
#' are ignored (the 23 subjects stay distinct that way). Any theme that
#' names no subject aborts, pointing old English names to the new subject.
#' @param theme Character vector given by the user.
#' @param subjects Character vector of IBGE's subjects (`assunto`), e.g.
#'   "Doen\u00e7as cr\u00f4nicas", "Uso de \u00e1lcool".
#' @return Character vector: the subjects to keep.
#' @noRd
.pns_match_theme <- function(theme, subjects) {
  norm <- \(x) .strip_accents(tolower(stringr::str_squish(x)))
  hit <- match(norm(theme), norm(subjects))
  bad <- theme[is.na(hit)]
  if (length(bad) > 0) {
    # cli cuts vectors at 20 items by default; there are 23 subjects
    all_subjects <- cli::cli_vec(sort(subjects), list("vec-trunc" = Inf))
    old <- intersect(tolower(bad), names(pns_old_themes))
    hints <- pns_old_themes[old]
    hints <- hints[!is.na(hints)]
    cli::cli_abort(c(
      "Invalid theme{?s}: {.val {bad}}",
      "i" = if (length(old) > 0) {
        "Themes are now IBGE's subjects; the English names of healthbR 0.4.0 were removed."
      },
      stats::setNames(
        stringr::str_c(
          "Use \"",
          hints,
          "\" instead of {.val ",
          names(hints),
          "}."
        ),
        rep("i", length(hints))
      ),
      "i" = "Available themes: {.val {all_subjects}}"
    ))
  }
  subjects[unique(hit)]
}

#' List PNS SIDRA tables
#'
#' Returns every PNS table published on SIDRA (2,222), with the name, subject,
#' editions and territorial levels IBGE gives for it. The catalog is built
#' from IBGE's aggregates API by `data-raw/pns-sidra-catalog.R`.
#'
#' @param theme Character. Filter by IBGE subject, e.g.
#'   "Doencas cronicas" (case and accents ignored). NULL returns all.
#'   See `unique(pns_sidra_tables()$theme)`.
#' @param year Numeric. Filter tables that contain data for this year.
#'   NULL returns tables for all years.
#'
#' @return A tibble with columns: `table_code`, `table_name`, `theme` (IBGE's
#'   subject), `years` (list of editions) and `territorial_levels` (list of
#'   SIDRA level codes: "1" Brazil, "2" region, "3" state, "6" municipality
#'   -- in the PNS, the state capitals only -- and "22" the capitals together).
#'
#' @export
#'
#' @examples
#' # list all tables
#' pns_sidra_tables()
#'
#' # filter by theme
#' pns_sidra_tables(theme = "Doencas cronicas")
#'
#' # tables with 2013 data
#' pns_sidra_tables(year = 2013)
pns_sidra_tables <- function(theme = NULL, year = NULL) {
  catalog <- .pns_sidra_catalog()

  if (!is.null(theme)) {
    keep <- .pns_match_theme(theme, unique(catalog$theme))
    catalog <- catalog[catalog$theme %in% keep, ]
  }

  if (!is.null(year)) {
    year_char <- as.character(year)
    catalog <- catalog[
      purrr::map_lgl(catalog$years, \(x) any(year_char %in% x)),
    ]
  }

  catalog
}

#' Search PNS SIDRA tables
#'
#' Searches PNS SIDRA tables by keyword in the table name (case- and
#' accent-insensitive). Every word of `keyword` must appear in the name.
#'
#' @param keyword Character. Search term (minimum 2 characters).
#' @param year Numeric. Filter tables containing data for this year.
#'   NULL returns all.
#'
#' @return A tibble with matching tables (same structure as pns_sidra_tables()).
#'
#' @export
#'
#' @examples
#' pns_sidra_search("diabetes")
#' pns_sidra_search("hipertensao sexo")
#' pns_sidra_search("fumantes")
pns_sidra_search <- function(keyword, year = NULL) {
  if (missing(keyword) || is.null(keyword) || nchar(keyword) < 2) {
    cli::cli_abort("Please provide a keyword with at least 2 characters.")
  }

  catalog <- pns_sidra_tables(year = year)

  words <- strsplit(
    .strip_accents(tolower(stringr::str_squish(keyword))),
    " "
  )[[
    1
  ]]
  names_norm <- .strip_accents(tolower(catalog$table_name))
  matches <- Reduce(
    `&`,
    lapply(words, \(w) grepl(w, names_norm, fixed = TRUE))
  )
  catalog <- catalog[matches, ]

  if (nrow(catalog) == 0) {
    cli::cli_alert_warning("No tables found for keyword: '{keyword}'")
  } else {
    cli::cli_alert_info("Found {nrow(catalog)} table(s) matching '{keyword}'")
  }

  catalog
}

#' Build SIDRA API URL for PNS query
#' @param table Character. SIDRA table code.
#' @param territorial_level Character. Geographic level name.
#' @param geo_code Character. IBGE geo code(s).
#' @param variable Numeric/character or NULL. Variable ID(s).
#' @param year Numeric or NULL. Year(s).
#' @param classifications Named list or NULL. Classification filters.
#' @return Character URL string.
#' @noRd
.pns_sidra_build_url <- function(
  table,
  territorial_level,
  geo_code,
  variable,
  year,
  classifications
) {
  # validate territorial level
  if (!territorial_level %in% names(sidra_level_map)) {
    cli::cli_abort(c(
      "Invalid territorial_level: {.val {territorial_level}}",
      "i" = "Available: {.val {names(sidra_level_map)}}"
    ))
  }
  level_code <- sidra_level_map[[territorial_level]]

  base_url <- "https://apisidra.ibge.gov.br/values"
  url <- stringr::str_c(base_url, "/t/", table)
  url <- stringr::str_c(url, "/n", level_code, "/", geo_code)

  if (!is.null(variable)) {
    url <- stringr::str_c(url, "/v/", stringr::str_c(variable, collapse = ","))
  } else {
    url <- stringr::str_c(url, "/v/allxp")
  }

  if (!is.null(year)) {
    url <- stringr::str_c(url, "/p/", stringr::str_c(year, collapse = ","))
  } else {
    url <- stringr::str_c(url, "/p/all")
  }

  if (!is.null(classifications)) {
    for (class_id in names(classifications)) {
      class_values <- classifications[[class_id]]
      url <- stringr::str_c(
        url,
        "/c",
        class_id,
        "/",
        stringr::str_c(class_values, collapse = ",")
      )
    }
  }

  url
}

#' Get PNS tabulated data from SIDRA API
#'
#' Queries the IBGE SIDRA API to retrieve tabulated PNS indicators.
#' Returns pre-aggregated data (prevalences, means, proportions) with
#' confidence intervals and coefficients of variation.
#'
#' @param table Numeric or character. SIDRA table code.
#'   Use \code{pns_sidra_tables()} or \code{pns_sidra_search()} to find codes.
#' @param territorial_level Character. Geographic level:
#'   "brazil" (N1), "region" (N2), "state" (N3), "municipality" (N6).
#'   Default "brazil".
#' @param geo_code Character. IBGE code(s) for specific localities.
#'   "all" returns all localities at the chosen level. Default "all".
#' @param year Numeric. Year(s) to query. NULL returns all available periods.
#' @param variable Numeric or character. SIDRA variable ID(s).
#'   NULL returns all variables excluding metadata. Default NULL.
#' @param classifications Named list. SIDRA classification filters.
#'   Example: list("2" = "6794") for sex = total.
#'   NULL returns default aggregation. Default NULL.
#' @param raw Logical. If TRUE, returns raw API output without cleaning.
#'   Default FALSE.
#'
#' @return A tibble with queried indicators.
#'
#' @export
#'
#' @examplesIf interactive()
#' # self-rated health by state, 2019
#' pns_sidra_data(
#'   table = 4751,
#'   territorial_level = "state",
#'   year = 2019
#' )
#'
#' # same table, Brazil-level, both years
#' pns_sidra_data(
#'   table = 4751,
#'   territorial_level = "brazil",
#'   year = c(2013, 2019)
#' )
#'
#' # hypertension data
#' pns_sidra_data(
#'   table = 4416,
#'   territorial_level = "brazil"
#' )
pns_sidra_data <- function(
  table,
  territorial_level = "brazil",
  geo_code = "all",
  year = NULL,
  variable = NULL,
  classifications = NULL,
  raw = FALSE
) {
  # validate table
  table <- as.character(table)

  # check if table exists in catalog (soft warning)
  if (!table %in% pns_sidra_catalog_internal$table_code) {
    cli::cli_warn(
      "Table {.val {table}} not found in internal catalog. Proceeding with API call."
    )
  }

  # build SIDRA API URL
  url <- .pns_sidra_build_url(
    table,
    territorial_level,
    geo_code,
    variable,
    year,
    classifications
  )

  # make API request
  cli::cli_alert_info("Querying SIDRA API for table {.val {table}}...")

  response <- tryCatch(
    {
      curl::curl_fetch_memory(url, handle = curl::new_handle(timeout = 60))
    },
    error = function(e) {
      cli::cli_abort(c(
        "SIDRA API request failed",
        "i" = "Error: {e$message}",
        "i" = "Check your internet connection and try again."
      ))
    }
  )

  if (response$status_code != 200) {
    cli::cli_abort(c(
      "SIDRA API request failed with status {.val {response$status_code}}",
      "i" = "URL: {.url {url}}",
      "i" = "Check table code and parameters with {.fn pns_sidra_tables}"
    ))
  }

  # parse JSON response
  content <- rawToChar(response$content)
  Encoding(content) <- "UTF-8"
  data_raw <- jsonlite::fromJSON(content)

  if (is.null(data_raw) || length(data_raw) == 0) {
    cli::cli_alert_warning("No data returned for the specified parameters.")
    return(tibble::tibble())
  }

  data_raw <- tibble::as_tibble(data_raw)

  if (raw) {
    return(data_raw)
  }

  # clean and format
  result <- clean_sidra_response(data_raw, table)

  cli::cli_alert_success(
    "Retrieved {.val {nrow(result)}} rows from SIDRA table {.val {table}}"
  )

  result
}

# ============================================================================
# cache management functions
# ============================================================================

#' Clear PNS cache
#'
#' Removes all cached PNS data files.
#'
#' @param cache_dir Character. Optional custom cache directory. If NULL (default),
#'   uses the standard user cache directory.
#'
#' @return NULL (invisibly)
#'
#' @export
#'
#' @examples
#' pns_clear_cache()
pns_clear_cache <- function(cache_dir = NULL) {
  cache_dir <- pns_cache_dir(cache_dir)

  # list all files
  files <- list.files(cache_dir, full.names = TRUE, recursive = TRUE)

  if (length(files) == 0) {
    cli::cli_alert_info("Cache is already empty")
    return(invisible(NULL))
  }

  # remove all files
  unlink(cache_dir, recursive = TRUE)
  dir.create(cache_dir, recursive = TRUE)

  cli::cli_alert_success("PNS cache cleared")

  invisible(NULL)
}

#' Get PNS cache status
#'
#' Shows cache status including downloaded files and their sizes.
#'
#' @param cache_dir Character. Optional custom cache directory. If NULL (default),
#'   uses the standard user cache directory.
#'
#' @return A tibble with cache information
#'
#' @export
#'
#' @examples
#' pns_cache_status()
pns_cache_status <- function(cache_dir = NULL) {
  cache_dir <- pns_cache_dir(cache_dir)

  # list all files
  files <- list.files(cache_dir, full.names = TRUE, recursive = FALSE)

  if (length(files) == 0) {
    cli::cli_alert_info("Cache is empty")
    return(tibble::tibble(
      file = character(),
      size_mb = numeric(),
      modified = as.POSIXct(character())
    ))
  }

  # get file info
  file_info <- file.info(files)

  tibble::tibble(
    file = basename(files),
    size_mb = round(file_info$size / 1024^2, 1),
    modified = file_info$mtime
  )
}
