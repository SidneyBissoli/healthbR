# pof functions for healthbR package
# functions to download and process POF (Pesquisa de Orcamentos Familiares) data
# includes microdata access via FTP from IBGE

# ============================================================================
# internal constants and data
# ============================================================================

#' POF URL patterns for FTP access
#' @noRd
pof_url_patterns <- list(
  base_url = "https://ftp.ibge.gov.br/Orcamentos_Familiares/",
  # IBGE renames these files: until 2026-12-16 they had no date in the name.
  # When one is gone, .pof_fetch_zip() looks for its new name in the folder
  "2024-2025" = list(
    data = "https://ftp.ibge.gov.br/Orcamentos_Familiares/Pesquisa_de_Orcamentos_Familiares_2024_2025/Microdados/Dados_20261127.zip",
    doc = "https://ftp.ibge.gov.br/Orcamentos_Familiares/Pesquisa_de_Orcamentos_Familiares_2024_2025/Microdados/Documentacao_20261127.zip"
  ),
  "2017-2018" = list(
    data = "https://ftp.ibge.gov.br/Orcamentos_Familiares/Pesquisa_de_Orcamentos_Familiares_2017_2018/Microdados/Dados_20230713.zip",
    doc = "https://ftp.ibge.gov.br/Orcamentos_Familiares/Pesquisa_de_Orcamentos_Familiares_2017_2018/Microdados/Documentacao_20230713.zip"
  ),
  "2008-2009" = list(
    data = "https://ftp.ibge.gov.br/Orcamentos_Familiares/Pesquisa_de_Orcamentos_Familiares_2008_2009/Microdados/Dados_20231009.zip",
    doc = "https://ftp.ibge.gov.br/Orcamentos_Familiares/Pesquisa_de_Orcamentos_Familiares_2008_2009/Microdados/Documentacao_20231009.zip"
  ),
  "2002-2003" = list(
    data = "https://ftp.ibge.gov.br/Orcamentos_Familiares/Pesquisa_de_Orcamentos_Familiares_2002_2003/Microdados/Dados.zip",
    doc = "https://ftp.ibge.gov.br/Orcamentos_Familiares/Pesquisa_de_Orcamentos_Familiares_2002_2003/Microdados/Documentacao.zip"
  )
)

#' POF register file mapping
#' @noRd
pof_register_files <- list(
  "2024-2025" = list(
    morador = "MORADOR.txt",
    caderneta_coletiva = "CADERNETA_COLETIVA.txt",
    despesa_individual = "DESPESA_INDIVIDUAL.txt",
    rendimento = "RENDIMENTO_TRABALHO.txt",
    despesa_coletiva = "DESPESA_COLETIVA.txt",
    aluguel_estimado = "ALUGUEL_ESTIMADO.txt",
    outros_rendimentos = "OUTROS_RENDIMENTOS.txt",
    pesos_replicacao = "PESOS_REPLICACAO.txt"
  ),
  "2017-2018" = list(
    domicilio = "DOMICILIO.txt",
    morador = "MORADOR.txt",
    caderneta_coletiva = "CADERNETA_COLETIVA.txt",
    despesa_individual = "DESPESA_INDIVIDUAL.txt",
    consumo_alimentar = "CONSUMO_ALIMENTAR.txt",
    rendimento = "RENDIMENTO_TRABALHO.txt",
    inventario = "INVENTARIO.txt",
    despesa_coletiva = "DESPESA_COLETIVA.txt",
    aluguel_estimado = "ALUGUEL_ESTIMADO.txt",
    outros_rendimentos = "OUTROS_RENDIMENTOS.txt",
    morador_qualidade_vida = "MORADOR_QUALI_VIDA.txt",
    condicoes_vida = "CONDICOES_VIDA.txt",
    restricao_saude = "RESTRICAO_PRODUTOS_SERVICOS_SAUDE.txt",
    caracteristicas_dieta = "CARACTERISTICAS_DIETA.txt",
    servico_nao_monetario_pof2 = "SERVICO_NAO_MONETARIO_POF2.txt",
    servico_nao_monetario_pof4 = "SERVICO_NAO_MONETARIO_POF4.txt"
  ),
  "2008-2009" = list(
    domicilio = "T_DOMICILIO_S.txt",
    morador = "T_MORADOR_S.txt",
    caderneta_coletiva = "T_CADERNETA_DESPESA_S.txt",
    despesa_individual = "T_DESPESA_INDIVIDUAL_S.txt",
    consumo_alimentar = "T_CONSUMO_S.txt",
    rendimento = "T_RENDIMENTOS_S.txt",
    inventario = "T_INVENTARIO_S.txt",
    despesa_90dias = "T_DESPESA_90DIAS_S.txt",
    despesa_12meses = "T_DESPESA_12MESES_S.txt",
    morador_imputado = "T_MORADOR_IMPUT_S.txt",
    morador_qualidade_vida = "T_MORADOR_QUALI_VIDA_S.txt",
    condicoes_vida = "T_CONDICOES_DE_VIDA_S.txt",
    outras_despesas = "T_OUTRAS_DESPESAS_S.txt",
    servico_domestico = "T_SERVICO_DOMS_S.txt",
    despesa_veiculo = "T_DESPESA_VEICULO_S.txt",
    aluguel_estimado = "T_ALUGUEL_ESTIMADO_S.txt",
    outros_rendimentos = "T_OUTROS_RECI_S.txt"
  ),
  # in the order of IBGE's record types (1 to 14)
  "2002-2003" = list(
    domicilio = "T_DOMICILIO.TXT",
    morador = "T_MORADOR.TXT",
    condicoes_vida = "T_CONDICOES_DE_VIDA.TXT",
    inventario = "T_INVENTARIO.TXT",
    despesa_90dias = "T_DESPESA_90DIAS.TXT",
    despesa_12meses = "T_DESPESA_12MESES.TXT",
    outras_despesas = "T_OUTRAS_DESPESAS.TXT",
    servico_domestico = "T_SERVICO_DOMS.TXT",
    caderneta_coletiva = "T_CADERNETA_DESPESA.TXT",
    despesa_individual = "T_DESPESA.TXT",
    despesa_veiculo = "T_DESPESA_VEICULO.TXT",
    rendimento = "T_RENDIMENTOS1.txt",
    outros_rendimentos = "T_OUTROS_RECI.TXT",
    despesa_saude = "T_DESPESA_ESP.TXT"
  )
)

#' POF valid registers per year
#' @noRd
pof_valid_registers <- list(
  "2024-2025" = c(
    "morador",
    "caderneta_coletiva",
    "despesa_individual",
    "rendimento",
    "despesa_coletiva",
    "aluguel_estimado",
    "outros_rendimentos",
    "pesos_replicacao"
  ),
  "2017-2018" = c(
    "domicilio",
    "morador",
    "caderneta_coletiva",
    "despesa_individual",
    "consumo_alimentar",
    "rendimento",
    "inventario",
    "despesa_coletiva",
    "aluguel_estimado",
    "outros_rendimentos",
    "morador_qualidade_vida",
    "condicoes_vida",
    "restricao_saude",
    "caracteristicas_dieta",
    "servico_nao_monetario_pof2",
    "servico_nao_monetario_pof4"
  ),
  "2008-2009" = c(
    "domicilio",
    "morador",
    "caderneta_coletiva",
    "despesa_individual",
    "consumo_alimentar",
    "rendimento",
    "inventario",
    "despesa_90dias",
    "despesa_12meses",
    "morador_imputado",
    "morador_qualidade_vida",
    "condicoes_vida",
    "outras_despesas",
    "servico_domestico",
    "despesa_veiculo",
    "aluguel_estimado",
    "outros_rendimentos"
  ),
  "2002-2003" = c(
    "domicilio",
    "morador",
    "condicoes_vida",
    "inventario",
    "despesa_90dias",
    "despesa_12meses",
    "outras_despesas",
    "servico_domestico",
    "caderneta_coletiva",
    "despesa_individual",
    "despesa_veiculo",
    "rendimento",
    "outros_rendimentos",
    "despesa_saude"
  )
)

#' Health-related registers in POF
#' @noRd
pof_health_registers <- c(
  "domicilio",
  "morador",
  "consumo_alimentar",
  "despesa_individual"
)

#' Registers of other editions absent from IBGE's first 2024-2025 release
#' @noRd
pof_unreleased_registers <- list(
  "2024-2025" = c("domicilio", "consumo_alimentar", "inventario")
)

#' Survey design variables per edition
#' @noRd
pof_design_vars <- list(
  "2024-2025" = c(
    weight = "PESO_FINAL",
    strata = "ESTRATO_POF",
    psu = "COD_UPA",
    uf = "UF",
    household = "NUM_DOM"
  ),
  "2017-2018" = c(
    weight = "PESO_FINAL",
    strata = "ESTRATO_POF",
    psu = "COD_UPA",
    uf = "UF"
  ),
  "2008-2009" = c(
    weight = "PESO_FINAL",
    strata = "ESTRATO_POF",
    psu = "COD_UPA",
    uf = "COD_UF"
  ),
  "2002-2003" = c(
    weight = "fator",
    strata = "estrato",
    psu = "controle",
    uf = "uf"
  )
)

#' Editions whose stratum codes restart in every state
#' @noRd
pof_strata_within_uf <- c("2002-2003", "2008-2009")

#' Editions whose variance IBGE computes with bootstrap replicate weights
#' @noRd
pof_replicate_years <- "2024-2025"

# ============================================================================
# internal helper functions
# ============================================================================

#' Get POF cache directory
#' @noRd
pof_cache_dir <- function(cache_dir = NULL) {
  .module_cache_dir("pof", cache_dir)
}

#' Validate POF year parameter
#' @noRd
.pof_validate_year <- function(year) {
  valid_years <- pof_years()

  if (!year %in% valid_years) {
    cli::cli_abort(c(
      "Year {.val {year}} is not available.",
      "i" = "Available years: {.val {valid_years}}"
    ))
  }

  invisible(NULL)
}

#' Validate POF register parameter
#' @noRd
.pof_validate_register <- function(register, year = "2017-2018") {
  valid_registers <- pof_valid_registers[[year]]

  if (is.null(valid_registers)) {
    valid_registers <- c(
      "domicilio",
      "morador",
      "caderneta_coletiva",
      "despesa_individual",
      "consumo_alimentar",
      "rendimento",
      "inventario"
    )
  }

  if (!tolower(register) %in% valid_registers) {
    unreleased <- tolower(register) %in% pof_unreleased_registers[[year]]
    cli::cli_abort(c(
      "Register {.val {register}} is not available for year {.val {year}}.",
      "i" = if (unreleased) {
        "IBGE's first release of this edition (November 2026) does not include it."
      },
      "i" = "Available registers: {.val {valid_registers}}"
    ))
  }

  invisible(NULL)
}

#' Build FTP URL for POF data
#' @noRd
.pof_build_url <- function(year, type = "data") {
  url_info <- pof_url_patterns[[year]]

  if (is.null(url_info)) {
    cli::cli_abort("Year {.val {year}} not configured.")
  }

  if (type == "data") {
    url_info$data
  } else {
    url_info$doc
  }
}

#' Run code that downloads a ZIP, ignoring the cached copy
#'
#' The cached copy is set aside and comes back if the download fails.
#' @param zip_file Path of the cached ZIP.
#' @param code Code that downloads `zip_file` when it does not exist.
#' @return The value of `code`.
#' @noRd
.pof_with_fresh_zip <- function(zip_file, code) {
  backup <- stringr::str_c(zip_file, ".bak")
  if (file.exists(zip_file)) {
    file.rename(zip_file, backup)
    on.exit(
      if (file.exists(zip_file)) {
        unlink(backup)
      } else {
        file.rename(backup, zip_file)
      }
    )
  }
  force(code)
}

#' Download a ZIP of the POF, following IBGE when it renames the file
#' @noRd
.pof_fetch_zip <- function(url, zip_file) {
  tryCatch(
    curl::curl_download(url, zip_file, quiet = FALSE),
    error = function(e) {
      renamed <- .pof_renamed_url(url)
      if (is.null(renamed)) {
        stop(e)
      }
      cli::cli_inform("IBGE renamed the file. Trying {.url {renamed}}...")
      curl::curl_download(renamed, zip_file, quiet = FALSE)
    }
  )
}

#' Find the current name of a ZIP that is no longer in its folder
#'
#' The undated name is the current version when both exist; otherwise, the
#' newest date.
#' @return The URL, or NULL when the file is still there under the same name
#'   (the failure has another cause) or the folder cannot be read.
#' @noRd
.pof_renamed_url <- function(url) {
  folder <- stringr::str_c(dirname(url), "/")
  page <- tryCatch(
    {
      response <- curl::curl_fetch_memory(
        folder,
        handle = curl::new_handle(timeout = 30)
      )
      if (response$status_code == 200) rawToChar(response$content) else ""
    },
    error = function(e) ""
  )
  stem <- sub("(_[0-9]{8})?\\.zip$", "", basename(url))
  pattern <- stringr::str_c('href="', stem, '(_[0-9]{8})?\\.zip"')
  files <- regmatches(page, gregexpr(pattern, page, useBytes = TRUE))[[1]]
  files <- unique(gsub('^href="|"$', "", files))
  if (length(files) == 0 || basename(url) %in% files) {
    return(NULL)
  }
  undated <- stringr::str_c(stem, ".zip")
  current <- if (undated %in% files) undated else max(files)
  stringr::str_c(folder, current)
}

#' Download POF data ZIP file
#' @noRd
.pof_download_data <- function(year, cache_dir) {
  # build destination path
  zip_file <- file.path(cache_dir, stringr::str_c("pof_", year, "_dados.zip"))

  # check if already downloaded
  if (file.exists(zip_file)) {
    cli::cli_inform("Using cached data file...")
    return(zip_file)
  }

  # build URL
  url <- .pof_build_url(year, "data")

  # download with progress
  cli::cli_inform("Downloading from {.url {url}}...")
  cli::cli_inform(
    "This may take several minutes depending on your connection..."
  )

  tryCatch(
    {
      .pof_fetch_zip(url, zip_file)
      cli::cli_alert_success("Download complete: {.path {zip_file}}")
    },
    error = function(e) {
      if (file.exists(zip_file)) {
        file.remove(zip_file)
      }
      cli::cli_abort(c(
        "Failed to download POF data.",
        "x" = "URL: {.url {url}}",
        "i" = "Check your internet connection.",
        "i" = "The IBGE FTP server may be temporarily unavailable.",
        "i" = "If this persists, the URL structure may have changed. Please open an issue."
      ))
    }
  )

  zip_file
}

#' Download POF documentation ZIP file
#' @noRd
.pof_download_documentation <- function(year, cache_dir) {
  # build destination path
  zip_file <- file.path(cache_dir, stringr::str_c("pof_", year, "_doc.zip"))

  # check if already downloaded
  if (file.exists(zip_file)) {
    cli::cli_inform("Using cached documentation file...")
    return(zip_file)
  }

  # build URL
  url <- .pof_build_url(year, "doc")

  # download
  cli::cli_inform("Downloading documentation from {.url {url}}...")

  tryCatch(
    {
      .pof_fetch_zip(url, zip_file)
      cli::cli_alert_success("Documentation downloaded: {.path {zip_file}}")
    },
    error = function(e) {
      if (file.exists(zip_file)) {
        file.remove(zip_file)
      }
      cli::cli_abort(c(
        "Failed to download POF documentation.",
        "x" = "URL: {.url {url}}",
        "i" = "Check your internet connection."
      ))
    }
  )

  zip_file
}

#' Find dictionary file by direct grep pattern matching
#' @param xls_files Character vector of .xls file paths.
#' @param patterns Character vector of patterns to try.
#' @return Matched file path or NULL.
#' @noRd
.pof_match_xls_by_pattern <- function(xls_files, patterns) {
  for (pattern in patterns) {
    for (f in xls_files) {
      if (grepl(pattern, f, ignore.case = TRUE, useBytes = TRUE)) {
        return(f)
      }
    }
  }
  NULL
}

#' Find dictionary file by raw byte comparison for "Dicion"
#' @param xls_files Character vector of .xls file paths.
#' @return Matched file path or NULL.
#' @noRd
.pof_match_xls_by_bytes <- function(xls_files) {
  dicion_raw <- charToRaw("Dicion")
  for (f in xls_files) {
    bn <- basename(f)
    if (nchar(bn, type = "bytes") >= 6) {
      first_bytes <- charToRaw(substr(bn, 1, 6))
      if (length(first_bytes) >= 6 && all(first_bytes == dicion_raw)) {
        return(f)
      }
    }
  }
  NULL
}

#' Find dictionary file by accent-stripped name matching
#' @param xls_files Character vector of .xls file paths.
#' @return Matched file path or NULL.
#' @noRd
.pof_match_xls_by_stripped <- function(xls_files) {
  for (f in xls_files) {
    bn_ascii <- .strip_accents(basename(f))
    if (grepl("dicion|variav", bn_ascii, ignore.case = TRUE, useBytes = TRUE)) {
      return(f)
    }
  }
  NULL
}

#' Find dictionary file in extracted documentation
#' @noRd
.pof_find_dictionary_file <- function(extracted_files, year) {
  # look for dictionary Excel file
  # use flexible patterns to handle encoding issues with Portuguese characters
  xls_files <- extracted_files[grepl(
    "\\.xls",
    extracted_files,
    ignore.case = TRUE,
    useBytes = TRUE
  )]

  # approach 1: direct pattern matching
  result <- .pof_match_xls_by_pattern(
    xls_files,
    c("dicion", "variav", "variaveis")
  )
  if (!is.null(result)) {
    return(result)
  }

  # approach 2: check raw bytes for "Dicion" (handles encoding issues)
  result <- .pof_match_xls_by_bytes(xls_files)
  if (!is.null(result)) {
    return(result)
  }

  # approach 3: look for files with "dicion" or "variav" in accent-stripped name
  .pof_match_xls_by_stripped(xls_files)
}

#' Standardize dictionary column names to canonical format
#'
#' Renames columns from the raw Excel dictionary to standard names:
#' position, length, variable, description, decimals, categories.
#' @param df Data frame with raw column names from readxl.
#' @return The same data frame with standardized column names.
#' @noRd
.pof_standardize_dict_columns <- function(df) {
  col_names <- names(df)

  # mapping: standard_name -> grep pattern
  rename_map <- list(
    position = "posicao|inicio|start|pos",
    length = "tamanho|length|tam|size",
    variable = "codigo|variavel|variable|var|nome",
    description = "descricao|description|desc|rotulo|label",
    decimals = "decimais|decimal|dec",
    categories = "categor|categ"
  )

  for (std_name in names(rename_map)) {
    matched <- col_names[grepl(
      rename_map[[std_name]],
      col_names,
      ignore.case = TRUE
    )]
    if (length(matched) > 0) {
      names(df)[names(df) == matched[1]] <- std_name
    }
  }

  df
}

#' Map an accent-stripped sheet name to a standard register name
#'
#' Uses a fixed register_map with more-specific patterns first to avoid
#' partial matches (e.g. "outros rendimentos" before "rendimento").
#' @param sheet_ascii Lowercase, accent-stripped sheet name.
#' @return Matched register name (character) or NULL.
#' @noRd
.pof_match_register_name <- function(sheet_ascii) {
  register_map <- list(
    # files of their own, before the generic "morador" and "despesa"
    "qualidade" = "morador_qualidade_vida",
    "imput" = "morador_imputado",
    "pof 2" = "servico_nao_monetario_pof2",
    "pof 4" = "servico_nao_monetario_pof4",
    "restricao" = "restricao_saude",
    "condicoes de vida" = "condicoes_vida",
    "dieta" = "caracteristicas_dieta",
    "outras despesas" = "outras_despesas",
    "servicos domesticos" = "servico_domestico",
    "veiculo" = "despesa_veiculo",
    "outros rendimentos" = "outros_rendimentos",
    "rendimento" = "rendimento",
    "consumo alimentar" = "consumo_alimentar",
    "consumo" = "consumo_alimentar",
    "despesa individual" = "despesa_individual",
    "despesas de 90 dias" = "despesa_90dias",
    "despesas de 12 meses" = "despesa_12meses",
    "despesa coletiva" = "despesa_coletiva",
    "aluguel estimado" = "aluguel_estimado",
    "caderneta" = "caderneta_coletiva",
    "inventario" = "inventario",
    "replicacao" = "pesos_replicacao",
    "domicilio" = "domicilio",
    "morador" = "morador"
  )

  for (pattern in names(register_map)) {
    if (grepl(pattern, sheet_ascii, ignore.case = TRUE)) {
      return(register_map[[pattern]])
    }
  }
  NULL
}

#' Parse POF dictionary from Excel file
#' @noRd
.pof_parse_dictionary <- function(dict_path, year) {
  rlang::check_installed(
    "readxl",
    reason = "to read POF dictionary Excel files"
  )
  # read all sheets from Excel file
  sheets <- readxl::excel_sheets(dict_path)

  all_dicts <- purrr::map(sheets, function(sheet) {
    # strip accents and lowercase for matching
    sheet_ascii <- tolower(.strip_accents(sheet))
    matched_register <- .pof_match_register_name(sheet_ascii)

    # skip sheets that are not a register (cadastros, notes)
    if (is.null(matched_register)) {
      return(NULL)
    }

    tryCatch(
      {
        # the POF dictionary Excel has a specific structure:
        # row 1: register title (e.g. "REGISTRO - DOMICILIO")
        # row 2: blank
        # row 3: column headers (Posicao Inicial, Tamanho, Decimais, Codigo, Descricao, Categorias)
        # row 4+: data

        # first detect the header row by scanning for "Posi" pattern
        raw_df <- readxl::read_excel(
          dict_path,
          sheet = sheet,
          col_names = FALSE
        )
        header_row <- NULL
        for (i in seq_len(min(10, nrow(raw_df)))) {
          row_vals <- as.character(raw_df[i, ])
          if (any(grepl("Posi", row_vals, ignore.case = TRUE), na.rm = TRUE)) {
            header_row <- i
            break
          }
        }

        if (is.null(header_row)) {
          # fallback: try reading with default headers
          df <- readxl::read_excel(dict_path, sheet = sheet)
          names(df) <- .clean_names(names(df))
        } else {
          # read skipping rows before the header so the header row becomes col names
          df <- readxl::read_excel(
            dict_path,
            sheet = sheet,
            skip = header_row - 1
          )
          names(df) <- .clean_names(names(df))
        }

        # remove completely empty rows
        df <- df |> dplyr::filter(!dplyr::if_all(dplyr::everything(), is.na))

        # standardize column names to expected format
        df <- .pof_standardize_dict_columns(df)

        df <- df |>
          dplyr::mutate(register = matched_register)

        # select only standard columns and convert to character for safe binding
        standard_cols <- c(
          "position",
          "length",
          "decimals",
          "variable",
          "description",
          "categories",
          "register"
        )
        available_cols <- intersect(standard_cols, names(df))
        df <- df |>
          dplyr::select(dplyr::all_of(available_cols)) |>
          dplyr::mutate(dplyr::across(dplyr::everything(), as.character))

        df
      },
      error = function(e) {
        cli::cli_warn("Could not parse sheet {.val {sheet}}: {e$message}")
        NULL
      }
    )
  })

  # remove NULLs and combine
  all_dicts <- purrr::compact(all_dicts)

  if (length(all_dicts) == 0) {
    cli::cli_abort("Could not parse any sheets from dictionary file.")
  }

  result <- dplyr::bind_rows(all_dicts) |>
    dplyr::mutate(year = year, .before = 1) |>
    tibble::as_tibble()

  # convert position and length back to numeric
  if ("position" %in% names(result)) {
    result <- result |>
      dplyr::mutate(position = as.integer(.data$position))
  }
  if ("length" %in% names(result)) {
    result <- result |>
      dplyr::mutate(length = as.integer(.data$length))
  }

  result
}

#' Parse POF dictionary from IBGE's SAS reading program
#'
#' Each data step tests the record type ("if reg=2 then do;") and lists its
#' variables as "@3 uf 2. /*CODIGO DA UF*/" (position, name, informat,
#' description).
#' @param dict_path Path to the program, encoded in latin1.
#' @param year POF edition.
#' @return Tibble with the same columns as `.pof_parse_dictionary()`.
#' @noRd
.pof_parse_sas_dictionary <- function(dict_path, year) {
  con <- file(dict_path, encoding = "latin1")
  on.exit(close(con))
  lines <- enc2utf8(readLines(con, warn = FALSE))

  # record type in force at each line
  type <- stringr::str_match(lines, "^\\s*if\\s+reg\\s*=\\s*(\\d+)")[, 2]
  step <- cumsum(stringr::str_detect(lines, "^\\s*data\\s"))
  type <- as.integer(type[!is.na(type)])[match(
    step,
    unique(step[!is.na(type)])
  )]

  fields <- stringr::str_match(
    lines,
    "@(\\d+)\\s+(\\w+)\\s+(?:\\$char)?(\\d+)\\.(\\d*)[^/]*(?:/\\*(.*?)\\*/)?"
  )
  registers <- names(pof_register_files[[year]])
  keep <- !is.na(fields[, 1]) & !is.na(type)

  dict <- tibble::tibble(
    year = year,
    position = as.integer(fields[keep, 2]),
    length = as.integer(fields[keep, 4]),
    decimals = dplyr::na_if(fields[keep, 5], ""),
    variable = fields[keep, 3],
    description = stringr::str_squish(fields[keep, 6]),
    register = registers[type[keep]]
  )

  if (!all(registers %in% dict$register)) {
    cli::cli_abort("Could not parse the SAS program of POF {year}.")
  }
  dict
}

#' Download and parse POF dictionary
#' @noRd
.pof_download_and_parse_dictionary <- function(year, cache_dir) {
  # download documentation ZIP
  doc_zip <- .pof_download_documentation(year, cache_dir)

  # IBGE's ZIPs carry accented file names in CP850, which utils::unzip() cannot
  # write to disk in a UTF-8 session: match on an ASCII rendering of the names
  # and read the dictionary straight from the archive
  contents <- tryCatch(
    utils::unzip(doc_zip, list = TRUE),
    error = function(e) {
      cli::cli_abort("Could not extract documentation ZIP file.", parent = e)
    }
  )
  file_names <- iconv(contents$Name, "CP850", "ASCII", sub = "?")
  index <- if (year == "2002-2003") {
    # the spreadsheet of this edition has no variable names; IBGE's SAS
    # program has them, with the same positions
    grep("^LEITURA.*\\.txt$", file_names)[1]
  } else {
    match(.pof_find_dictionary_file(file_names, year), file_names)
  }

  if (length(index) == 0 || is.na(index)) {
    cli::cli_abort(c(
      "Could not find dictionary file in the documentation ZIP.",
      "i" = "Files found: {.val {file_names}}"
    ))
  }

  dict_file <- file.path(
    tempdir(),
    stringr::str_c(
      "dictionary_",
      year,
      ".",
      tools::file_ext(file_names[index])
    )
  )
  con <- unz(doc_zip, contents$Name[index], open = "rb")
  writeBin(readBin(con, "raw", n = contents$Length[index]), dict_file)
  close(con)

  cli::cli_inform("Parsing dictionary from {.file {basename(dict_file)}}...")

  # parse dictionary
  dict <- if (year == "2002-2003") {
    .pof_parse_sas_dictionary(dict_file, year)
  } else {
    .pof_parse_dictionary(dict_file, year)
  }

  # cleanup
  unlink(dict_file)

  dict
}

#' Read POF fixed-width file using dictionary
#' @noRd
.pof_read_fwf <- function(zip_path, register, dictionary, year) {
  # get file name for this register
  file_map <- pof_register_files[[year]]

  if (is.null(file_map)) {
    cli::cli_abort("No file mapping for year {.val {year}}")
  }

  file_name <- file_map[[tolower(register)]]
  if (is.null(file_name)) {
    cli::cli_abort("Unknown register: {.val {register}}")
  }

  # list files in ZIP to find the correct one (whole name: MORADOR.txt is
  # also the end of other names)
  zip_contents <- utils::unzip(zip_path, list = TRUE)
  matching_files <- zip_contents$Name[
    toupper(basename(zip_contents$Name)) == toupper(file_name)
  ]

  if (length(matching_files) == 0) {
    cli::cli_abort(c(
      "Could not find file {.val {file_name}} in ZIP archive.",
      "i" = "Available files: {.val {basename(zip_contents$Name)}}"
    ))
  }

  # extract file from ZIP to temp location
  temp_dir <- tempdir()
  utils::unzip(
    zip_path,
    files = matching_files[1],
    exdir = temp_dir,
    overwrite = TRUE
  )
  txt_path <- file.path(temp_dir, matching_files[1])

  # filter dictionary for this register (use base R to avoid dplyr data masking)
  dict_filtered <- dictionary[
    tolower(dictionary$register) == tolower(register),
  ]
  dict_filtered <- dict_filtered[
    !is.na(dict_filtered$position) &
      !is.na(dict_filtered$length) &
      !is.na(dict_filtered$variable),
  ]

  if (nrow(dict_filtered) == 0) {
    # cleanup
    unlink(txt_path)
    cli::cli_abort(c(
      "No column specifications found in dictionary for register {.val {register}}.",
      "i" = "Check if the dictionary was parsed correctly."
    ))
  }

  # get unique column specifications (deduplicate by variable name,
  # keeping first occurrence to avoid duplicate columns from merged sheets)
  dict_unique <- dict_filtered |>
    dplyr::mutate(
      position = as.integer(.data$position),
      length = as.integer(.data$length)
    ) |>
    dplyr::filter(!is.na(.data$position), !is.na(.data$length)) |>
    dplyr::distinct(.data$variable, .keep_all = TRUE) |>
    dplyr::arrange(.data$position)

  # create fwf_positions
  col_positions <- readr::fwf_positions(
    start = dict_unique$position,
    end = dict_unique$position + dict_unique$length - 1,
    col_names = dict_unique$variable
  )

  # read fixed-width file
  cli::cli_inform("Reading {.file {basename(matching_files[1])}}...")

  df <- readr::read_fwf(
    txt_path,
    col_positions = col_positions,
    col_types = readr::cols(.default = readr::col_character()),
    # 2024-2025 marks missing values with a lone "." (SAS convention)
    na = c("", "NA", "."),
    progress = TRUE,
    locale = readr::locale(encoding = "latin1")
  )

  # convert numeric columns
  df <- df |>
    dplyr::mutate(
      dplyr::across(
        dplyr::where(\(x) {
          !any(stringr::str_detect(x, "[^0-9.\\-]"), na.rm = TRUE)
        }),
        as.numeric
      )
    )

  # cleanup temp file
  unlink(txt_path)

  tibble::as_tibble(df)
}

#' Download post-stratification totals
#' @noRd
.pof_download_post_strat <- function(year, cache_dir) {
  # download documentation if not already cached
  doc_zip <- .pof_download_documentation(year, cache_dir)

  # create temp dir for extraction
  temp_dir <- file.path(tempdir(), stringr::str_c("pof_posstrat_", year))
  if (dir.exists(temp_dir)) {
    unlink(temp_dir, recursive = TRUE)
  }
  dir.create(temp_dir)

  # list files in ZIP first
  zip_contents <- tryCatch(
    utils::unzip(doc_zip, list = TRUE),
    error = function(e) {
      cli::cli_warn(
        "Could not read ZIP contents for post-stratification: {e$message}"
      )
      return(NULL)
    }
  )

  if (is.null(zip_contents)) {
    unlink(temp_dir, recursive = TRUE)
    return(NULL)
  }

  # find post-stratification file in ZIP
  pos_strat_patterns <- c(
    "pos.*estrat.*\\.xls",
    "calibra.*\\.xls",
    "pos.*estrat.*\\.txt"
  )
  pos_strat_in_zip <- NULL

  for (pattern in pos_strat_patterns) {
    matches <- zip_contents$Name[grepl(
      pattern,
      zip_contents$Name,
      ignore.case = TRUE,
      useBytes = TRUE
    )]
    if (length(matches) > 0) {
      pos_strat_in_zip <- matches[1]
      break
    }
  }

  if (is.null(pos_strat_in_zip)) {
    # cleanup
    unlink(temp_dir, recursive = TRUE)
    cli::cli_warn(
      "Could not find post-stratification file. Survey weights may not be fully calibrated."
    )
    return(NULL)
  }

  # extract only the post-stratification file
  tryCatch(
    utils::unzip(
      doc_zip,
      files = pos_strat_in_zip,
      exdir = temp_dir,
      junkpaths = TRUE
    ),
    error = function(e) {
      cli::cli_warn("Could not extract post-stratification file: {e$message}")
      return(NULL)
    }
  )

  # list extracted files
  extracted_files <- list.files(temp_dir, recursive = TRUE, full.names = TRUE)
  pos_strat_file <- extracted_files[1]

  if (length(extracted_files) == 0) {
    unlink(temp_dir, recursive = TRUE)
    cli::cli_warn("Could not find post-stratification file after extraction.")
    return(NULL)
  }

  # read post-stratification file
  pos_strat <- tryCatch(
    {
      if (grepl("\\.xlsx?$", pos_strat_file, ignore.case = TRUE)) {
        rlang::check_installed(
          "readxl",
          reason = "to read POF post-stratification files"
        )
        readxl::read_excel(pos_strat_file)
      } else {
        readr::read_delim(pos_strat_file, delim = ";", show_col_types = FALSE)
      }
    },
    error = function(e) {
      cli::cli_warn("Could not read post-stratification file: {e$message}")
      NULL
    }
  )

  # cleanup
  unlink(temp_dir, recursive = TRUE)

  if (!is.null(pos_strat)) {
    names(pos_strat) <- .clean_names(names(pos_strat))
    pos_strat <- tibble::as_tibble(pos_strat)
  }

  pos_strat
}

#' Find a design variable in data by matching column name patterns
#' @param data Data frame.
#' @param patterns Character vector of candidate column names (uppercase).
#' @return The original column name (preserving case) or NULL if not found.
#' @noRd
.pof_find_design_var <- function(data, patterns) {
  col_names <- toupper(names(data))
  for (pattern in patterns) {
    if (pattern %in% col_names) {
      return(names(data)[col_names == pattern])
    }
  }
  NULL
}

#' Create survey design from the bootstrap replicate weights
#'
#' Same recipe IBGE uses in its PNADcIBGE package: type "bootstrap",
#' mse = TRUE. Replicate weights are per household (COD_UPA + NUM_DOM).
#' @noRd
.pof_create_replicate_design <- function(data, year, cache_dir) {
  keys <- c("COD_UPA", "NUM_DOM")
  missing <- setdiff(c("PESO_FINAL", keys), names(data))
  if (length(missing) > 0) {
    cli::cli_abort(c(
      "Missing required variables for survey design.",
      "x" = "Could not identify: {.val {missing}}"
    ))
  }

  cli::cli_inform("Loading bootstrap replicate weights...")
  replicates <- pof_data(year, "pesos_replicacao", cache_dir = cache_dir)
  rep_cols <- grep("^REP_POF_[0-9]+$", names(replicates), value = TRUE)

  household <- function(df) {
    stringr::str_c(df[["COD_UPA"]], df[["NUM_DOM"]], sep = "-")
  }
  row <- match(household(data), household(replicates))
  if (anyNA(row)) {
    cli::cli_abort(
      "{sum(is.na(row))} record{?s} without replicate weights in POF {year}."
    )
  }

  size_gb <- length(row) * length(rep_cols) * 8 / 1024^3
  if (size_gb > 1) {
    cli::cli_warn(c(
      "The survey design of this register needs about {round(size_gb, 1)} GB of memory.",
      "i" = "Sum the expenses by consumption unit first; see {.code vignette(\"pof-health-data\")}."
    ))
  }

  cli::cli_inform(
    "Creating survey design with: weight={.val PESO_FINAL}, {length(rep_cols)} bootstrap replicate weights"
  )
  design <- survey::svrepdesign(
    data = data,
    weights = ~PESO_FINAL,
    repweights = as.matrix(replicates[rep_cols])[row, , drop = FALSE],
    type = "bootstrap",
    combined.weights = TRUE,
    degf = length(rep_cols) - 1,
    mse = TRUE
  )

  srvyr::as_survey_rep(design)
}

#' Create survey design for editions with state-specific stratum codes
#'
#' Stratum 1 of one state and stratum 1 of another are different strata, so
#' the design crosses the stratum with the state.
#' @noRd
.pof_create_uf_strata_design <- function(data, year) {
  vars <- pof_design_vars[[year]]
  # consumo_alimentar (2008-2009) has only the parts of the PSU code
  if (
    !"COD_UPA" %in% names(data) &&
      all(c("COD_UF", "NUM_SEQ", "NUM_DV") %in% names(data))
  ) {
    data$COD_UPA <- data$COD_UF * 10000 + data$NUM_SEQ * 10 + data$NUM_DV
  }
  # morador_qualidade_vida (2008-2009) follows the 2017-2018 layout: UF
  if (!vars[["uf"]] %in% names(data) && "UF" %in% names(data)) {
    vars[["uf"]] <- "UF"
  }
  missing <- setdiff(vars, names(data))
  if (length(missing) > 0) {
    cli::cli_abort(c(
      "Missing required variables for survey design.",
      "x" = "Could not identify: {.val {missing}}"
    ))
  }

  cli::cli_inform(
    "Creating survey design with: weight={.val {vars[['weight']]}}, strata={.val {vars[['uf']]}} x {.val {vars[['strata']]}}, psu={.val {vars[['psu']]}}"
  )
  design <- survey::svydesign(
    id = stats::reformulate(vars[["psu"]]),
    strata = stats::reformulate(stringr::str_c(
      "interaction(",
      vars[["uf"]],
      ", ",
      vars[["strata"]],
      ", drop = TRUE)"
    )),
    weights = stats::reformulate(vars[["weight"]]),
    data = data
  )

  srvyr::as_survey_design(design)
}

#' Create survey design object with post-stratification
#' @noRd
.pof_create_survey_design <- function(data, year, cache_dir) {
  # check required packages
  if (!requireNamespace("survey", quietly = TRUE)) {
    cli::cli_abort(
      "Package {.pkg survey} is required. Install with: {.code install.packages('survey')}"
    )
  }
  if (!requireNamespace("srvyr", quietly = TRUE)) {
    cli::cli_abort(
      "Package {.pkg srvyr} is required. Install with: {.code install.packages('srvyr')}"
    )
  }

  if (year %in% pof_replicate_years) {
    return(.pof_create_replicate_design(data, year, cache_dir))
  }
  if (year %in% pof_strata_within_uf) {
    return(.pof_create_uf_strata_design(data, year))
  }

  # identify design variables in data
  # POF uses different variable names across years
  weight_var <- .pof_find_design_var(
    data,
    c("PESO_FINAL", "PESO", "FATOR_ANUALIZACAO", "V9001")
  )
  strata_var <- .pof_find_design_var(data, c("ESTRATO_POF", "ESTRATO", "V0024"))
  psu_var <- .pof_find_design_var(data, c("COD_UPA", "UPA", "V0001"))

  # check if required variables are found
  if (is.null(weight_var) || is.null(strata_var) || is.null(psu_var)) {
    missing <- c(
      if (is.null(weight_var)) "weight" else NULL,
      if (is.null(strata_var)) "stratum" else NULL,
      if (is.null(psu_var)) "PSU" else NULL
    )
    cli::cli_abort(c(
      "Missing required variables for survey design.",
      "x" = "Could not identify: {.val {missing}}",
      "i" = "Make sure you're using the 'morador' or 'domicilio' register."
    ))
  }

  cli::cli_inform(
    "Creating survey design with: weight={.val {weight_var}}, strata={.val {strata_var}}, psu={.val {psu_var}}"
  )

  # create formula objects
  weight_formula <- stats::as.formula(paste0("~", weight_var))
  strata_formula <- stats::as.formula(paste0("~", strata_var))
  psu_formula <- stats::as.formula(paste0("~", psu_var))

  # create survey design
  pof_design <- survey::svydesign(
    id = psu_formula,
    strata = strata_formula,
    weights = weight_formula,
    data = data,
    nest = TRUE
  )

  # try to apply post-stratification if available
  pos_strat <- .pof_download_post_strat(year, cache_dir)

  if (!is.null(pos_strat)) {
    # note: post-stratification requires matching variables
    # this is a simplified implementation
    cli::cli_inform(
      "Post-stratification totals available but not automatically applied."
    )
    cli::cli_inform("For full calibration, see POF documentation.")
  }

  # convert to srvyr
  srvyr::as_survey_design(pof_design)
}

# ============================================================================
# public api functions - basic info
# ============================================================================

#' List available POF survey years
#'
#' Returns a character vector with available POF survey years.
#'
#' @return A character vector of available years in "YYYY-YYYY" format.
#'
#' @export
#'
#' @family pof
#'
#' @examples
#' pof_years()
pof_years <- function() {
  c("2002-2003", "2008-2009", "2017-2018", "2024-2025")
}

#' Get POF survey information
#'
#' Returns metadata about the POF survey edition including available
#' health modules and sampling design information.
#'
#' @param year Character. POF edition (e.g., "2017-2018"). Default is "2017-2018".
#'
#' @return A list with survey metadata (invisibly).
#'
#' @export
#'
#' @family pof
#'
#' @seealso \code{\link{pof_years}}, \code{\link{pof_data}}
#'
#' @examples
#' pof_info()
#' pof_info("2024-2025")
#' pof_info("2008-2009")
pof_info <- function(year = "2017-2018") {
  # validate year
  .pof_validate_year(year)

  info <- list(
    name = "Pesquisa de Or\u00e7amentos Familiares",
    name_en = "Household Budget Survey",
    acronym = "POF",
    source = "IBGE",
    year = year,
    description = "Pesquisa sobre or\u00e7amentos dom\u00e9sticos, condi\u00e7\u00f5es de vida e perfil nutricional",
    url = "https://www.ibge.gov.br/estatisticas/sociais/saude/24786-pesquisa-de-orcamentos-familiares-2.html",
    ftp_url = "https://ftp.ibge.gov.br/Orcamentos_Familiares/",
    available_registers = pof_valid_registers[[year]],
    health_modules = list(
      ebia = list(
        available = year == "2017-2018",
        register = "domicilio",
        variable = "V6199",
        description = "Escala Brasileira de Inseguran\u00e7a Alimentar"
      ),
      antropometria = list(
        available = year %in% c("2002-2003", "2008-2009"),
        register = "morador",
        description = "Peso, altura e estado nutricional"
      ),
      consumo_alimentar = list(
        available = year %in% c("2008-2009", "2017-2018"),
        register = "consumo_alimentar",
        description = "Consumo alimentar pessoal detalhado (subamostra)"
      ),
      despesas_saude = list(
        available = TRUE,
        register = "despesa_individual",
        description = "Gastos com medicamentos, planos de sa\u00fade, consultas"
      )
    ),
    sample_design = list(
      type = "Amostragem conglomerada em dois est\u00e1gios com estratifica\u00e7\u00e3o",
      weight_var = pof_design_vars[[year]][["weight"]],
      strata_var = pof_design_vars[[year]][["strata"]],
      psu_var = pof_design_vars[[year]][["psu"]],
      post_stratification = TRUE,
      replicate_weights = if (year %in% pof_replicate_years) {
        "pesos_replicacao"
      }
    )
  )

  # year-specific information
  year_details <- list(
    "2024-2025" = list(
      sample_size = "77,231 households",
      reference_period = "2024-2025 (weights adjusted to the May 2025 population)",
      notes = stringr::str_c(
        "First release (November 2026): expenses, income, and age and sex of ",
        "residents. EBIA and personal food consumption were surveyed but are ",
        "not in it"
      )
    ),
    "2017-2018" = list(
      sample_size = "approximately 58,000 households",
      reference_period = "July 2017 - July 2018",
      notes = "Latest released edition with EBIA and detailed food consumption"
    ),
    "2008-2009" = list(
      sample_size = "approximately 56,000 households",
      reference_period = "May 2008 - May 2009",
      notes = "Includes anthropometry module"
    ),
    "2002-2003" = list(
      sample_size = "48,470 households",
      reference_period = "July 2002 - June 2003",
      notes = stringr::str_c(
        "Includes weight and height. Register despesa_saude has every ",
        "acquisition of medicines and health care, paid or not, and those ",
        "missed for lack of money"
      )
    )
  )

  info$year_details <- year_details[[year]]

  # print summary
  cli::cli_h1("POF {year}")
  cli::cli_text("{info$description}")
  cli::cli_text("")
  cli::cli_text("Registros dispon\u00edveis: {.val {info$available_registers}}")
  cli::cli_text("")
  cli::cli_h2("M\u00f3dulos de sa\u00fade")

  for (mod_name in names(info$health_modules)) {
    mod <- info$health_modules[[mod_name]]
    status <- if (mod$available) {
      cli::col_green("\u2713")
    } else {
      cli::col_red("\u2717")
    }
    cli::cli_text("{status} {mod_name}: {mod$description}")
  }

  if (!is.null(info$year_details)) {
    cli::cli_text("")
    cli::cli_h2("Detalhes da edi\u00e7\u00e3o")
    cli::cli_alert_info("Sample size: {info$year_details$sample_size}")
    cli::cli_alert_info(
      "Reference period: {info$year_details$reference_period}"
    )
    if (!is.null(info$year_details$notes)) {
      cli::cli_alert_info("Notes: {info$year_details$notes}")
    }
  }

  cli::cli_text("")
  cli::cli_text("URL: {.url {info$url}}")
  cli::cli_text("FTP: {.url {info$ftp_url}}")

  invisible(info)
}

#' List POF registers
#'
#' Returns information about the data registers available in the POF.
#'
#' @param year Character. POF edition (e.g., "2017-2018").
#'   Default is "2017-2018".
#' @param health_only Logical. If TRUE, returns only health-related registers.
#'   Default is FALSE.
#'
#' @return A tibble with register names and descriptions.
#'
#' @export
#'
#' @family pof
#'
#' @examples
#' pof_registers()
#' pof_registers("2017-2018", health_only = TRUE)
pof_registers <- function(year = "2017-2018", health_only = FALSE) {
  .pof_validate_year(year)

  # register descriptions
  register_info <- tibble::tibble(
    register = c(
      "domicilio",
      "morador",
      "caderneta_coletiva",
      "despesa_individual",
      "consumo_alimentar",
      "rendimento",
      "inventario",
      "despesa_coletiva",
      "aluguel_estimado",
      "outros_rendimentos",
      "despesa_90dias",
      "despesa_12meses",
      "pesos_replicacao",
      "condicoes_vida",
      "outras_despesas",
      "servico_domestico",
      "despesa_veiculo",
      "despesa_saude",
      "restricao_saude",
      "caracteristicas_dieta",
      "morador_qualidade_vida",
      "morador_imputado",
      "servico_nao_monetario_pof2",
      "servico_nao_monetario_pof4"
    ),
    description = c(
      "Caracter\u00edsticas do domic\u00edlio, saneamento, EBIA (2017-2018)",
      "Dados dos moradores, demografia, pesos amostrais",
      "Aquisi\u00e7\u00e3o alimentar domiciliar",
      "Despesas individuais (inclui sa\u00fade)",
      "Consumo alimentar pessoal detalhado (subamostra)",
      "Rendimentos dos moradores",
      "Bens dur\u00e1veis do domic\u00edlio",
      "Despesas coletivas do domic\u00edlio",
      "Aluguel estimado para domic\u00edlios pr\u00f3prios",
      "Outros rendimentos n\u00e3o monet\u00e1rios",
      "Despesas com per\u00edodo de refer\u00eancia de 90 dias",
      "Despesas com per\u00edodo de refer\u00eancia de 12 meses",
      "Pesos de replica\u00e7\u00e3o bootstrap para c\u00e1lculo da vari\u00e2ncia",
      "Avalia\u00e7\u00e3o das condi\u00e7\u00f5es de vida e da alimenta\u00e7\u00e3o da fam\u00edlia",
      "Outras despesas coletivas do domic\u00edlio",
      "Despesas com servi\u00e7os dom\u00e9sticos",
      "Despesas com ve\u00edculos",
      "Medicamentos e assist\u00eancia \u00e0 sa\u00fade, inclusive aquisi\u00e7\u00f5es n\u00e3o monet\u00e1rias",
      "Produtos e servi\u00e7os de sa\u00fade que a fam\u00edlia deixou de adquirir e o motivo",
      "Dietas e restri\u00e7\u00f5es alimentares dos moradores",
      "Avalia\u00e7\u00e3o da qualidade de vida pelos moradores",
      "Moradores com rendimentos imputados pelo IBGE",
      "Servi\u00e7os n\u00e3o monet\u00e1rios declarados na caderneta coletiva (POF 2)",
      "Servi\u00e7os n\u00e3o monet\u00e1rios declarados nas despesas individuais (POF 4)"
    ),
    health_related = c(
      TRUE,
      TRUE,
      TRUE,
      TRUE,
      TRUE,
      FALSE,
      FALSE,
      FALSE,
      FALSE,
      FALSE,
      FALSE,
      FALSE,
      FALSE,
      TRUE,
      FALSE,
      FALSE,
      FALSE,
      TRUE,
      TRUE,
      TRUE,
      TRUE,
      FALSE,
      FALSE,
      FALSE
    )
  )

  # filter by year availability
  available <- pof_valid_registers[[year]]
  result <- register_info |>
    dplyr::filter(.data$register %in% available)

  # filter by health relevance
  if (health_only) {
    result <- result |>
      dplyr::filter(.data$health_related)
  }

  result
}

# ============================================================================
# public api functions - dictionary
# ============================================================================

#' Get POF variable dictionary
#'
#' Downloads and returns the variable dictionary for POF microdata.
#' The dictionary is cached locally to avoid repeated downloads.
#'
#' @param year Character. POF edition (e.g., "2017-2018"). Default is "2017-2018".
#' @param register Character. Register name. If NULL, returns all registers.
#'   Default is NULL.
#' @param cache_dir Character. Directory for caching downloaded files.
#'   Default uses `tools::R_user_dir("healthbR", "cache")`.
#' @param refresh Logical. If TRUE, re-download even if file exists in cache.
#'   Default is FALSE.
#'
#' @return A tibble with variable definitions including: variable, description,
#'   position, length, decimals, register.
#'
#' @export
#'
#' @family pof
#'
#' @seealso \code{\link{pof_variables}}, \code{\link{pof_data}}
#'
#' @examplesIf interactive()
#' pof_dictionary("2017-2018", "morador", cache_dir = tempdir())
pof_dictionary <- function(
  year = "2017-2018",
  register = NULL,
  cache_dir = NULL,
  refresh = FALSE
) {
  # validate year
  .pof_validate_year(year)

  # validate register early (before download)
  if (!is.null(register)) {
    .pof_validate_register(register, year)
  }

  # set cache directory
  cache_dir <- pof_cache_dir(cache_dir)

  # check cache first
  cache_file <- file.path(
    cache_dir,
    stringr::str_c("pof_dictionary_", year, ".rds")
  )

  if (file.exists(cache_file) && !refresh) {
    cli::cli_inform("Loading dictionary from cache...")
    dict <- readRDS(cache_file)
  } else {
    # download and parse dictionary
    cli::cli_inform("Downloading POF dictionary...")
    dict <- if (refresh) {
      .pof_with_fresh_zip(
        file.path(cache_dir, stringr::str_c("pof_", year, "_doc.zip")),
        .pof_download_and_parse_dictionary(year, cache_dir)
      )
    } else {
      .pof_download_and_parse_dictionary(year, cache_dir)
    }

    # save to cache
    saveRDS(dict, cache_file)
    cli::cli_alert_success("Dictionary cached: {.file {cache_file}}")
  }

  # filter by register if specified (use base R to avoid dplyr data masking)
  if (!is.null(register)) {
    dict <- dict[tolower(dict$register) == tolower(register), ]
  }

  dict
}

#' List POF variables
#'
#' Returns a list of available variables in the POF microdata with their labels.
#' This is a convenience wrapper around \code{\link{pof_dictionary}} that
#' returns a simplified view.
#'
#' @param year Character. POF edition (e.g., "2017-2018"). Default is "2017-2018".
#' @param register Character. Register name (e.g., "morador", "domicilio").
#'   If NULL, returns variables from all registers. Default is NULL.
#' @param search Character. Optional search term to filter variables by name
#'   or description. Default is NULL.
#' @param cache_dir Character. Directory for caching downloaded files.
#'   Default uses `tools::R_user_dir("healthbR", "cache")`.
#' @param refresh Logical. If TRUE, re-download even if file exists in cache.
#'   Default is FALSE.
#'
#' @return A tibble with columns: variable, description, position, length, register.
#'
#' @export
#'
#' @family pof
#'
#' @seealso \code{\link{pof_dictionary}}, \code{\link{pof_data}}
#'
#' @examplesIf interactive()
#' pof_variables("2017-2018", "morador", cache_dir = tempdir())
#' pof_variables("2017-2018", "domicilio", search = "ebia", cache_dir = tempdir())
pof_variables <- function(
  year = "2017-2018",
  register = NULL,
  search = NULL,
  cache_dir = NULL,
  refresh = FALSE
) {
  # validate parameters
  .pof_validate_year(year)
  if (!is.null(register)) {
    .pof_validate_register(register, year)
  }

  # load dictionary
  dict <- pof_dictionary(year, register, cache_dir, refresh)

  # filter by search term if provided
  if (!is.null(search)) {
    search_lower <- tolower(search)
    dict <- dict |>
      dplyr::filter(
        stringr::str_detect(tolower(.data$variable), search_lower) |
          stringr::str_detect(tolower(.data$description), search_lower)
      )

    if (nrow(dict) == 0) {
      cli::cli_alert_warning("No variables found matching '{search}'")
    } else {
      cli::cli_alert_info("Found {nrow(dict)} variable(s) matching '{search}'")
    }
  }

  # return simplified view
  cols_to_select <- intersect(
    c("variable", "description", "position", "length", "register"),
    names(dict)
  )

  dict |>
    dplyr::select(dplyr::all_of(cols_to_select)) |>
    dplyr::distinct()
}

# ============================================================================
# public api functions - data
# ============================================================================

# --------------------------------------------------------------------------
# internal helpers for pof_data() (extracted to reduce cyclomatic complexity)
# --------------------------------------------------------------------------

#' Try lazy return for POF data
#' @noRd
.pof_try_lazy_return <- function(
  lazy,
  backend,
  register,
  vars,
  year,
  cache_dir,
  complete = FALSE
) {
  if (!isTRUE(lazy)) {
    return(NULL)
  }
  backend <- match.arg(backend, c("arrow", "duckdb"))
  cache_dir_resolved <- .module_cache_dir("pof", cache_dir)
  ds_name <- stringr::str_c("pof_", register, "_data")
  select_cols <- if (!is.null(vars)) unique(c("year", vars)) else NULL
  .lazy_return(
    cache_dir_resolved,
    ds_name,
    backend,
    filters = list(year = year),
    select_cols = select_cols,
    complete = complete
  )
}

#' Check partitioned cache for POF data
#' @noRd
.pof_check_cache <- function(cache_dir, dataset_name, year, register, refresh) {
  if (
    refresh || !.has_arrow() || !.has_partitioned_cache(cache_dir, dataset_name)
  ) {
    return(NULL)
  }
  cached <- .cache_read_partition(cache_dir, dataset_name, list(year = year))
  if (is.null(cached)) {
    return(NULL)
  }
  cli::cli_inform("Loading {register} data from cache...")
  cached
}

#' Download, read, and cache a POF register
#' @noRd
.pof_download_register <- function(
  year,
  register,
  cache_dir,
  dataset_name,
  refresh = FALSE
) {
  cli::cli_inform("Downloading POF {year} {register} data...")
  zip_path <- if (refresh) {
    .pof_with_fresh_zip(
      file.path(cache_dir, stringr::str_c("pof_", year, "_dados.zip")),
      .pof_download_data(year, cache_dir)
    )
  } else {
    .pof_download_data(year, cache_dir)
  }
  dict <- pof_dictionary(year, register, cache_dir, refresh = refresh)
  df <- .pof_read_fwf(zip_path, register, dict, year)
  df <- df |> dplyr::mutate(year = year, .before = 1)
  .cache_append_partitioned(df, cache_dir, dataset_name, c("year"))
  df
}

#' Select variables from POF data (case-insensitive, always keeps design vars)
#' @noRd
.pof_select_vars <- function(
  df,
  vars,
  design_vars = c("COD_UPA", "ESTRATO_POF", "PESO_FINAL", "UF")
) {
  if (is.null(vars)) {
    return(df)
  }
  all_vars <- unique(toupper(c(design_vars, vars)))
  year_col <- if ("year" %in% names(df)) "year" else NULL

  col_names_upper <- toupper(names(df))
  available_vars <- names(df)[col_names_upper %in% all_vars]

  missing <- setdiff(all_vars, col_names_upper)
  if (length(missing) > 0) {
    cli::cli_warn("Variables not found: {.val {missing}}")
  }

  available_vars <- unique(c(year_col, available_vars))
  df |> dplyr::select(dplyr::all_of(available_vars))
}

#' Download and import POF microdata
#'
#' Downloads POF microdata from IBGE FTP and returns as a tibble.
#' Data is cached locally to avoid repeated downloads.
#'
#' @param year Character. POF edition (e.g., "2017-2018"). Default is "2017-2018".
#' @param register Character. Which register to download.
#'   Use \code{pof_registers()} to see available options.
#'   Default is "morador".
#' @param vars Character vector. Optional: specific variables to select.
#'   If NULL, returns all variables from the register. Default is NULL.
#' @param cache_dir Character. Directory for caching downloaded files.
#'   Default uses `tools::R_user_dir("healthbR", "cache")`.
#' @param as_survey Logical. If TRUE, returns survey design object.
#'   Requires srvyr package. Default is FALSE.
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
#' @return A tibble with microdata, or tbl_svy if as_survey = TRUE.
#'
#' @details
#' The POF (Pesquisa de Orcamentos Familiares) is a household survey conducted
#' by IBGE that investigates household budgets, living conditions, and
#' nutritional profiles of the Brazilian population.
#'
#' ## Health-related data
#'
#' The POF contains several health-related modules:
#' - **EBIA** (Food Security Scale): Available in 2017-2018, variable V6199
#'   in the domicilio register
#' - **Food Consumption**: Detailed food consumption data in the
#'   consumo_alimentar register (2008-2009, 2017-2018)
#' - **Health Expenses**: Expenses with medications, health insurance,
#'   consultations in the despesa_individual register
#' - **Anthropometry**: Weight, height, BMI in morador register (2008-2009 only)
#' - **Health care the family went without**, and why: restricao_saude
#'   register (2017-2018)
#' - **Diets** and food restrictions: caracteristicas_dieta register
#'   (2017-2018)
#' - **Quality of life** as rated by residents, the basis of IBGE's quality of
#'   life loss index: morador_qualidade_vida register (2008-2009, 2017-2018)
#'
#' ## The 2024-2025 edition
#'
#' IBGE's first release (November 2026) covers expenses, income, and the age
#' and sex of residents. It has no `domicilio`, `consumo_alimentar` or
#' `inventario` register, so EBIA and food consumption are not available for
#' this edition yet. Variable codes changed: age, for example, is `V010303`
#' (`V0403` in 2017-2018).
#'
#' ## The 2002-2003 edition
#'
#' Variable names are lower case and come from IBGE's SAS program. Register
#' `despesa_saude` holds every acquisition of medicines (`quadro` 29) and health
#' care (`quadro` 42), paid or not, and those the family missed for lack of
#' money (`obtencao` 0). The paid ones are also in `despesa_individual`: do not
#' add the two.
#'
#' ## Survey design
#'
#' For 2024-2025, `as_survey = TRUE` returns a replicate-weights design with
#' the 200 bootstrap weights that IBGE publishes for variance estimation
#' (register `pesos_replicacao`).
#'
#' For the previous editions, it creates a survey design object (in 2002-2003
#' and 2008-2009 the stratum codes restart in every state, so the strata are
#' crossed with the state). In 2017-2018 the variables are:
#' - Weight variable: PESO_FINAL
#' - Stratum variable: ESTRATO_POF
#' - PSU variable: COD_UPA
#'
#' In 2002-2003 they are `fator`, `estrato` and `controle`. The coefficients of
#' variation IBGE printed for that edition can be larger than the ones this
#' design gives (2.3% against 1.7% for mean family income).
#'
#' @section Data source:
#' Data is downloaded from the IBGE FTP server:
#' \verb{https://ftp.ibge.gov.br/Orcamentos_Familiares/}
#'
#' @export
#'
#' @family pof
#'
#' @seealso \code{\link{pof_years}}, \code{\link{pof_info}},
#'   \code{\link{pof_registers}}, \code{\link{pof_variables}}
#'
#' @examplesIf interactive()
#' # basic usage - download morador register
#' morador <- pof_data("2017-2018", "morador", cache_dir = tempdir())
#'
#' # download domicilio register (includes EBIA)
#' domicilio <- pof_data("2017-2018", "domicilio", cache_dir = tempdir())
#'
#' # select specific variables
#' df <- pof_data(
#'   "2017-2018", "morador",
#'   vars = c("COD_UPA", "ESTRATO_POF", "PESO_FINAL", "V0403"),
#'   cache_dir = tempdir()
#' )
#'
#' # 2024-2025 edition: income of consumption units
#' morador_2024 <- pof_data("2024-2025", "morador", cache_dir = tempdir())
#'
#' # with survey design (requires srvyr package)
#' morador_svy <- pof_data("2017-2018", "morador", as_survey = TRUE,
#'                          cache_dir = tempdir())
pof_data <- function(
  year = "2017-2018",
  register = "morador",
  vars = NULL,
  cache_dir = NULL,
  as_survey = FALSE,
  refresh = FALSE,
  lazy = FALSE,
  backend = c("arrow", "duckdb")
) {
  # 1. validate parameters
  .pof_validate_year(year)
  .pof_validate_register(register, year)

  # 2. check if srvyr is available when as_survey = TRUE
  if (as_survey && !requireNamespace("srvyr", quietly = TRUE)) {
    cli::cli_abort(c(
      "Package {.pkg srvyr} is required for survey analysis.",
      "i" = "Install with: {.code install.packages('srvyr')}"
    ))
  }

  # 3. set cache directory and dataset name
  cache_dir <- pof_cache_dir(cache_dir)
  dataset_name <- stringr::str_c("pof_", register, "_data")

  # 4. pre-download lazy return (if cache already exists)
  ds <- .pof_try_lazy_return(
    lazy,
    backend,
    register,
    vars,
    year,
    cache_dir,
    complete = TRUE
  )
  if (!is.null(ds)) {
    return(ds)
  }

  # 5. check partitioned cache
  df <- .pof_check_cache(cache_dir, dataset_name, year, register, refresh)

  # 6. download if not cached
  if (is.null(df)) {
    df <- .pof_download_register(
      year,
      register,
      cache_dir,
      dataset_name,
      refresh = refresh
    )
  }

  # 7. post-download lazy return
  ds <- .pof_try_lazy_return(lazy, backend, register, vars, year, cache_dir)
  if (!is.null(ds)) {
    return(ds)
  }

  # 8. select variables
  df <- if (register == "pesos_replicacao") {
    .pof_select_vars(df, vars, c("COD_UPA", "NUM_DOM"))
  } else {
    .pof_select_vars(df, vars, unname(pof_design_vars[[year]]))
  }

  # 9. report
  cli::cli_alert_success(
    "Loaded {.val {nrow(df)}} observations from POF {year} {register}"
  )

  # 10. apply survey design if requested
  if (as_survey) {
    df <- .pof_create_survey_design(df, year, cache_dir)
  }

  df
}

# ============================================================================
# cache management functions
# ============================================================================

#' Clear POF cache
#'
#' Removes all cached POF data files.
#'
#' @param cache_dir Character. Optional custom cache directory. If NULL (default),
#'   uses the standard user cache directory.
#'
#' @return NULL (invisibly)
#'
#' @export
#'
#' @family pof
#'
#' @examples
#' pof_clear_cache()
pof_clear_cache <- function(cache_dir = NULL) {
  cache_dir <- pof_cache_dir(cache_dir)

  # list all files
  files <- list.files(cache_dir, full.names = TRUE, recursive = TRUE)

  if (length(files) == 0) {
    cli::cli_alert_info("Cache is already empty")
    return(invisible(NULL))
  }

  # remove all files
  unlink(cache_dir, recursive = TRUE)
  dir.create(cache_dir, recursive = TRUE)

  cli::cli_alert_success("POF cache cleared")

  invisible(NULL)
}

#' Get POF cache status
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
#' @family pof
#'
#' @examples
#' pof_cache_status()
pof_cache_status <- function(cache_dir = NULL) {
  cache_dir <- pof_cache_dir(cache_dir)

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

  result <- tibble::tibble(
    file = basename(files),
    size_mb = round(file_info$size / 1024^2, 1),
    modified = file_info$mtime
  )

  # print summary
  total_size <- sum(result$size_mb)
  cli::cli_alert_info(
    "POF cache: {nrow(result)} file(s), {round(total_size, 1)} MB total"
  )

  result
}
