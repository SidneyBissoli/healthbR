# sinan internal data definitions for healthbR package
# constants for the SINAN module. The variables and the dictionary of each
# disease are in sinan_variables_data.R and sinan_dictionary_data.R

# ============================================================================
# diseases (agravos) and their years
# ============================================================================

#' SINAN disease (agravo) codes, with the years published for each
#'
#' Codes and years are those of the files on the DATASUS FTP (FINAIS and
#' PRELIM, listed on 2026-12-18). Each disease closes its years on its own
#' schedule, and several were never moved out of PRELIM.
#' @noRd
# fmt: skip
sinan_valid_diseases <- tibble::tribble(
  ~code, ~name, ~description, ~final, ~preliminary,
  "ACBI", "Acidente Biologico", "Acidente de trabalho com exposi\u00e7\u00e3o a material biol\u00f3gico", "2006-2022", "2023-2026",
  "ACGR", "Acidente Grave", "Acidente de trabalho (grave, at\u00e9 2022)", "2006-2022", "2023-2026",
  "AIDA", "Aids Adulto", "Aids em adultos (13 anos ou mais)", "", "2007-2024",
  "AIDC", "Aids Crianca", "Aids em crian\u00e7as (menores de 13 anos)", "", "2007-2024",
  "ANIM", "Animais Peconhentos", "Acidentes por animais pe\u00e7onhentos", "2007-2022", "2023-2026",
  "ANTR", "Atendimento Antirrabico", "Atendimento antirr\u00e1bico humano", "2006-2024", "2025-2026",
  "BOTU", "Botulismo", "Botulismo", "2007-2025", "2026",
  "CANC", "Cancer Trabalho", "C\u00e2ncer relacionado ao trabalho", "2007-2022", "2023-2026",
  "CHAG", "Chagas", "Doen\u00e7a de Chagas aguda", "2000-2022", "2023-2025",
  "CHIK", "Chikungunya", "Febre de chikungunya", "2014-2025", "2026",
  "COLE", "Colera", "C\u00f3lera", "2007-2022", "2024-2025",
  "COQU", "Coqueluche", "Coqueluche (pertussis)", "2007-2022", "2023-2026",
  "DCRJ", "Creutzfeldt-Jakob", "Doen\u00e7a de Creutzfeldt-Jakob", "2007-2022", "2023-2024",
  "DENG", "Dengue", "Dengue", "2000-2025", "2026",
  "DERM", "Dermatoses Trabalho", "Dermatoses ocupacionais", "2006-2022", "2023-2026",
  "DIFT", "Difteria", "Difteria", "2007-2023", "2024-2026",
  "ESPO", "Epizootia", "Epizootias (animais doentes ou mortos)", "2013-2022", "",
  "ESQU", "Esquistossomose", "Esquistossomose", "2007-2022", "2023-2026",
  "EXAN", "Exantematicas", "Doen\u00e7as exantem\u00e1ticas (sarampo e rub\u00e9ola)", "", "2007-2026",
  "FMAC", "Febre Maculosa", "Febre maculosa e outras riquetsioses", "2007-2021", "2022-2026",
  "FTIF", "Febre Tifoide", "Febre tifoide", "2007-2024", "2025-2026",
  "HANS", "Hanseniase", "Hansen\u00edase", "2001-2023", "2024-2026",
  "HANT", "Hantavirose", "Hantavirose", "1999-2025", "2026",
  "HEPA", "Hepatites Virais", "Hepatites virais", "", "2007-2023",
  "HIVA", "HIV Adulto", "Infec\u00e7\u00e3o pelo HIV em adultos (13 anos ou mais)", "", "2007-2024",
  "HIVC", "HIV Crianca", "Infec\u00e7\u00e3o pelo HIV em crian\u00e7as (menores de 13 anos)", "", "2007-2024",
  "HIVE", "HIV Exposta", "Crian\u00e7a exposta ao HIV", "", "2015-2024",
  "HIVG", "HIV Gestante", "Infec\u00e7\u00e3o pelo HIV em gestante", "", "2007-2024",
  "IEXO", "Intox. Exogena", "Intoxica\u00e7\u00e3o ex\u00f3gena", "2006-2022", "2023-2026",
  "LEIV", "Leishmaniose Visceral", "Leishmaniose visceral", "2000-2025", "2026",
  "LEPT", "Leptospirose", "Leptospirose", "2000-2024", "2025-2026",
  "LERD", "LER/DORT", "LER/DORT relacionada ao trabalho", "2006-2022", "2023-2026",
  "LTAN", "Leishmaniose Tegumentar", "Leishmaniose tegumentar americana", "2000-2025", "2026",
  "MALA", "Malaria", "Mal\u00e1ria (notifica\u00e7\u00f5es fora da regi\u00e3o amaz\u00f4nica)", "2004-2023", "2024-2026",
  "MENI", "Meningite", "Meningite", "2007-2022", "2023-2026",
  "MENT", "Transtorno Mental Trabalho", "Transtorno mental relacionado ao trabalho", "2006-2022", "2023-2026",
  "NTRA", "Tracoma (notificacao)", "Tracoma (ficha de notifica\u00e7\u00e3o)", "2010-2024", "2025-2026",
  "PAIR", "PAIR", "Perda auditiva induzida por ru\u00eddo relacionada ao trabalho", "2006-2022", "2023-2026",
  "PEST", "Peste", "Peste", "2007-2024", "2025",
  "PFAN", "Paralisia Flacida", "Paralisia fl\u00e1cida aguda / poliomielite", "2007-2022", "2023-2026",
  "PNEU", "Pneumoconioses", "Pneumoconioses relacionadas ao trabalho", "2006-2022", "2023-2026",
  "RAIV", "Raiva", "Raiva humana", "2007-2024", "2025-2026",
  "ROTA", "Rotavirus", "Rotav\u00edrus", "2009-2024", "2025-2026",
  "SDTA", "Surto DTA", "Surto de doen\u00e7a transmitida por \u00e1gua e alimentos", "2007-2013 2015-2018", "2019-2026",
  "SIFA", "Sifilis Adquirida", "S\u00edfilis adquirida", "", "2010-2025",
  "SIFC", "Sifilis Congenita", "S\u00edfilis cong\u00eanita", "", "2007-2025",
  "SIFG", "Sifilis Gestacional", "S\u00edfilis em gestante", "", "2007-2025",
  "SRC", "Rubeola Congenita", "S\u00edndrome da rub\u00e9ola cong\u00eanita", "", "2007-2026",
  "TETA", "Tetano Acidental", "T\u00e9tano acidental", "2007-2023", "2024-2026",
  "TETN", "Tetano Neonatal", "T\u00e9tano neonatal", "2007-2022", "2023-2026",
  "TOXC", "Toxoplasmose Congenita", "Toxoplasmose cong\u00eanita", "2019-2023", "2024-2026",
  "TOXG", "Toxoplasmose Gestacional", "Toxoplasmose gestacional", "2019-2023", "2024-2026",
  "TRAC", "Tracoma (inquerito)", "Tracoma (boletim de inqu\u00e9rito)", "2009-2024", "2025-2026",
  "TUBE", "Tuberculose", "Tuberculose", "2001-2019", "2020-2026",
  "VARC", "Varicela", "Varicela (casos graves e \u00f3bitos)", "", "2007-2026",
  "VIOL", "Violencia", "Viol\u00eancia interpessoal/autoprovocada", "2009-2024", "2025",
  "ZIKA", "Zika", "Zika v\u00edrus", "2015-2025", "2026"
)

#' Codes that are not diseases of their own
#'
#' FETI and LEIT were accepted up to version 0.4.0 and never matched a file.
#' LER repeats the 2019 file of LERD. PFA is the name of the PFAN files from
#' 2024 on (see `.sinan_file_code()`).
#' @noRd
sinan_disease_aliases <- c(
  FETI = "FTIF",
  LEIT = "LTAN",
  LER = "LERD",
  PFA = "PFAN"
)

#' SINAN available years of dengue, the default disease
#' @noRd
sinan_available_years <- list(
  final = 2000L:2025L,
  preliminary = 2026L
)
