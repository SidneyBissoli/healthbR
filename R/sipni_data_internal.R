# sipni internal data definitions for healthbR package
# constants, metadata, and dictionary data for the SI-PNI module

# ============================================================================
# available years
# ============================================================================

#' SI-PNI available years (aggregates 1994-2019 + microdata 2020+)
#'
#' Static fallback; when the R2 manifest has been read this session,
#' `.sipni_available_years()` extends this with the months actually
#' published on the mirror.
#' @noRd
sipni_available_years <- 1994L:2026L

#' SI-PNI year ranges by source
#' @noRd
sipni_ftp_years <- 1994L:2019L

#' @noRd
sipni_api_years <- 2020L:2026L

#' SI-PNI OpenDataSUS CSV base URL (CKAN S3 bucket of dadosabertos.saude.gov.br)
#'
#' The previous host (arquivosdadosabertos.saude.gov.br) was decommissioned
#' in 2026. The 2020-2025 files were missing from this one for some time and
#' came back in August 2026; all months since January 2020 are published.
#' @noRd
sipni_csv_base_url <- "https://s3.sa-east-1.amazonaws.com/ckan.saude.gov.br/PNI/csv"

#' Column that carries the establishment UF in the national CSV, by schema
#'
#' The Ministry has published the monthly CSV under more than one header:
#' the 2021 campaign files (and the 2026 re-publication) use the 56-field
#' schema of the JSON exports (`sg_uf_estabelecimento`); the ~47-field
#' schema uses `sigla_uf_estabelecimento`; `uf_estabelecimento` is kept for
#' older files. The chunked reader picks the first one present.
#' @noRd
sipni_csv_uf_columns <- c(
  "sg_uf_estabelecimento",
  "sigla_uf_estabelecimento",
  "uf_estabelecimento"
)

#' SI-PNI month names in Portuguese (for CSV ZIP filenames)
#' @noRd
sipni_month_names <- c(
  "jan",
  "fev",
  "mar",
  "abr",
  "mai",
  "jun",
  "jul",
  "ago",
  "set",
  "out",
  "nov",
  "dez"
)

# ============================================================================
# UF codes
# ============================================================================

#' Brazilian state (UF) abbreviations
#' @noRd
sipni_uf_list <- c(
  "AC",
  "AL",
  "AP",
  "AM",
  "BA",
  "CE",
  "DF",
  "ES",
  "GO",
  "MA",
  "MT",
  "MS",
  "MG",
  "PA",
  "PB",
  "PR",
  "PE",
  "PI",
  "RJ",
  "RN",
  "RS",
  "RO",
  "RR",
  "SC",
  "SP",
  "SE",
  "TO"
)

# ============================================================================
# valid types
# ============================================================================

#' SI-PNI valid file types
#' @noRd
sipni_valid_types <- tibble::tibble(
  code = c("DPNI", "CPNI", "API"),
  name = c("Doses Aplicadas", "Cobertura Vacinal", "Microdados"),
  description = c(
    "Doses de vacinas aplicadas por munic\u00edpio, faixa et\u00e1ria, imuno e dose (1994-2019)",
    "Cobertura vacinal por munic\u00edpio e imunobiol\u00f3gico (1994-2019)",
    "Microdados individuais de vacina\u00e7\u00e3o (2020+; R2 Parquet ou OpenDataSUS CSV)"
  )
)

# ============================================================================
# variables metadata (DPNI type)
# ============================================================================

#' SI-PNI variables metadata tibble (DPNI type)
#' @noRd
sipni_variables_dpni <- tibble::tibble(
  variable = c(
    # temporal
    "ANO",
    "ANOMES",
    "MES",
    # localizacao
    "UF",
    "MUNIC",
    # paciente
    "FX_ETARIA",
    # vacinacao
    "IMUNO",
    "DOSE",
    "QT_DOSE",
    "DOSE1",
    "DOSEN",
    "DIFER"
  ),
  description = c(
    # temporal
    "Ano de refer\u00eancia",
    "Ano e m\u00eas (AAAAMM)",
    "M\u00eas (01-12)",
    # localizacao
    "C\u00f3digo UF (IBGE 2 d\u00edgitos)",
    "C\u00f3digo munic\u00edpio (IBGE; 7 d\u00edgitos at\u00e9 2012, 6 desde 2013)",
    # paciente
    "Faixa et\u00e1ria (codificada)",
    # vacinacao
    "C\u00f3digo do imunobiol\u00f3gico",
    "Tipo de dose",
    "Quantidade de doses aplicadas",
    "(Reservado)",
    "(Reservado)",
    "(Reservado)"
  ),
  type = c(
    # temporal
    "character",
    "character",
    "character",
    # localizacao
    "character",
    "character",
    # paciente
    "character",
    # vacinacao
    "character",
    "character",
    "integer",
    "character",
    "character",
    "character"
  ),
  section = c(
    # temporal
    rep("temporal", 3),
    # localizacao
    rep("localizacao", 2),
    # paciente
    "paciente",
    # vacinacao
    rep("vacinacao", 6)
  )
)

# ============================================================================
# variables metadata (CPNI type)
# ============================================================================

#' SI-PNI variables metadata tibble (CPNI type)
#' @noRd
sipni_variables_cpni <- tibble::tibble(
  variable = c(
    # temporal
    "ANO",
    # localizacao
    "UF",
    "MUNIC",
    # paciente
    "FX_ETARIA",
    # vacinacao
    "IMUNO",
    "DOSE",
    "QT_DOSE",
    "POP",
    "COBERT"
  ),
  description = c(
    # temporal
    "Ano de refer\u00eancia",
    # localizacao
    "C\u00f3digo UF (IBGE 2 d\u00edgitos)",
    "C\u00f3digo munic\u00edpio (IBGE; 7 d\u00edgitos at\u00e9 2012, 6 desde 2013)",
    # paciente
    "Faixa et\u00e1ria (codificada; at\u00e9 2012)",
    # vacinacao
    "C\u00f3digo do imunobiol\u00f3gico",
    "Tipo de dose (at\u00e9 2012)",
    "Quantidade de doses aplicadas",
    "Popula\u00e7\u00e3o alvo",
    "Cobertura vacinal (%)"
  ),
  type = c(
    # temporal
    "character",
    # localizacao
    "character",
    "character",
    # paciente
    "character",
    # vacinacao
    "character",
    "character",
    "integer",
    "integer",
    "double"
  ),
  section = c(
    "temporal",
    rep("localizacao", 2),
    "paciente",
    rep("vacinacao", 5)
  )
)


# ============================================================================
# variables metadata (API type - individual-level microdata)
# ============================================================================

#' SI-PNI microdata variables (2020+)
#'
#' The Ministry's JSON exports, which the R2 mirror copies, and its CSV exports
#' have the same 56 fields with the same names. Checked in December 2026 in the
#' header of the 84 CSV files, in three JSON files and in one mirror file per
#' year. Seven names differ from the Ministry's Dicionario_tb_ria_rotina.pdf.
#' @noRd
sipni_variables_microdados <- tibble::tribble(
  ~variable                         , ~description                                                       , ~type       , ~section          ,
  "co_documento"                    , "C\u00f3digo \u00fanico do registro de vacina\u00e7\u00e3o (RNDS)" , "character" , "registro"        ,
  "co_paciente"                     , "C\u00f3digo anonimizado do paciente"                              , "character" , "paciente"        ,
  "tp_sexo_paciente"                , "Sexo do paciente (M/F)"                                           , "character" , "paciente"        ,
  "co_raca_cor_paciente"            , "C\u00f3digo ra\u00e7a/cor do paciente"                            , "character" , "paciente"        ,
  "no_raca_cor_paciente"            , "Nome ra\u00e7a/cor do paciente"                                   , "character" , "paciente"        ,
  "co_municipio_paciente"           , "C\u00f3digo munic\u00edpio de resid\u00eancia do paciente (IBGE)" , "character" , "paciente"        ,
  "co_pais_paciente"                , "C\u00f3digo pa\u00eds de resid\u00eancia do paciente"             , "character" , "paciente"        ,
  "no_municipio_paciente"           , "Nome munic\u00edpio de resid\u00eancia do paciente"               , "character" , "paciente"        ,
  "no_pais_paciente"                , "Nome pa\u00eds de resid\u00eancia do paciente"                    , "character" , "paciente"        ,
  "sg_uf_paciente"                  , "Sigla UF de resid\u00eancia do paciente"                          , "character" , "paciente"        ,
  "nu_cep_paciente"                 , "CEP do paciente"                                                  , "character" , "paciente"        ,
  "ds_nacionalidade_paciente"       , "Nacionalidade do paciente"                                        , "character" , "paciente"        ,
  "no_etnia_indigena_paciente"      , "Nome etnia ind\u00edgena do paciente"                             , "character" , "paciente"        ,
  "co_etnia_indigena_paciente"      , "C\u00f3digo etnia ind\u00edgena do paciente"                      , "character" , "paciente"        ,
  "co_cnes_estabelecimento"         , "C\u00f3digo CNES do estabelecimento"                              , "character" , "estabelecimento" ,
  "no_razao_social_estabelecimento" , "Raz\u00e3o social do estabelecimento"                             , "character" , "estabelecimento" ,
  "no_fantasia_estalecimento"       , "Nome fantasia do estabelecimento (grafia da fonte)"               , "character" , "estabelecimento" ,
  "co_municipio_estabelecimento"    , "C\u00f3digo munic\u00edpio do estabelecimento (IBGE)"             , "character" , "estabelecimento" ,
  "no_municipio_estabelecimento"    , "Nome munic\u00edpio do estabelecimento"                           , "character" , "estabelecimento" ,
  "sg_uf_estabelecimento"           , "Sigla UF do estabelecimento"                                      , "character" , "estabelecimento" ,
  "co_troca_documento"              , "C\u00f3digo de troca do documento"                                , "character" , "registro"        ,
  "co_vacina"                       , "C\u00f3digo da vacina"                                            , "character" , "vacina"          ,
  "sg_imunobiologico"               , "Sigla da vacina"                                                  , "character" , "vacina"          ,
  "dt_vacina"                       , "Data da vacina\u00e7\u00e3o (AAAA-MM-DD)"                         , "date"      , "vacina"          ,
  "co_dose_vacina"                  , "C\u00f3digo da dose"                                              , "character" , "vacina"          ,
  "ds_tipo_dose"                    , "Descri\u00e7\u00e3o da dose"                                      , "character" , "vacina"          ,
  "co_local_aplicacao"              , "C\u00f3digo local de aplica\u00e7\u00e3o"                         , "character" , "administracao"   ,
  "ds_local_aplicacao"              , "Descri\u00e7\u00e3o local de aplica\u00e7\u00e3o"                 , "character" , "administracao"   ,
  "co_via_administracao"            , "C\u00f3digo via de administra\u00e7\u00e3o"                       , "character" , "administracao"   ,
  "ds_via_administracao"            , "Descri\u00e7\u00e3o via de administra\u00e7\u00e3o"               , "character" , "administracao"   ,
  "co_lote_vacina"                  , "C\u00f3digo do lote da vacina"                                    , "character" , "vacina"          ,
  "ds_vacina_fabricante"            , "Nome do fabricante da vacina"                                     , "character" , "vacina"          ,
  "dt_entrada_rnds"                 , "Data/hora de entrada do registro na RNDS"                         , "character" , "registro"        ,
  "co_sistema_origem"               , "C\u00f3digo do sistema de origem"                                 , "character" , "registro"        ,
  "ds_sistema_origem"               , "Descri\u00e7\u00e3o do sistema de origem"                         , "character" , "registro"        ,
  "st_documento"                    , "Situa\u00e7\u00e3o do documento"                                  , "character" , "registro"        ,
  "co_estrategia_vacinacao"         , "C\u00f3digo estrat\u00e9gia de vacina\u00e7\u00e3o"               , "character" , "estrategia"      ,
  "no_estrategia"                   , "Descri\u00e7\u00e3o estrat\u00e9gia de vacina\u00e7\u00e3o"       , "character" , "estrategia"      ,
  "co_origem_registro"              , "C\u00f3digo origem do registro"                                   , "character" , "registro"        ,
  "ds_origem_registro"              , "Descri\u00e7\u00e3o origem do registro"                           , "character" , "registro"        ,
  "co_vacina_grupo_atendimento"     , "C\u00f3digo grupo de atendimento"                                 , "character" , "estrategia"      ,
  "no_grupo_atendimento"            , "Descri\u00e7\u00e3o grupo de atendimento"                         , "character" , "estrategia"      ,
  "co_categoria"                    , "C\u00f3digo categoria de atendimento"                             , "character" , "estrategia"      ,
  "ds_categoria"                    , "Descri\u00e7\u00e3o categoria de atendimento"                     , "character" , "estrategia"      ,
  "co_vacina_fabricante"            , "C\u00f3digo do fabricante da vacina"                              , "character" , "vacina"          ,
  "ds_nome"                         , "Descri\u00e7\u00e3o da vacina"                                    , "character" , "vacina"          ,
  "ds_condicao_maternal"            , "Descri\u00e7\u00e3o condi\u00e7\u00e3o maternal"                  , "character" , "maternal"        ,
  "co_tipo_estabelecimento"         , "C\u00f3digo tipo do estabelecimento"                              , "character" , "estabelecimento" ,
  "ds_tipo_estabelecimento"         , "Descri\u00e7\u00e3o tipo do estabelecimento"                      , "character" , "estabelecimento" ,
  "co_natureza_estabelecimento"     , "C\u00f3digo natureza jur\u00eddica do estabelecimento"            , "character" , "estabelecimento" ,
  "ds_natureza_estabelecimento"     , "Descri\u00e7\u00e3o natureza jur\u00eddica do estabelecimento"    , "character" , "estabelecimento" ,
  "nu_idade_paciente"               , "Idade do paciente"                                                , "integer"   , "paciente"        ,
  "co_condicao_maternal"            , "C\u00f3digo condi\u00e7\u00e3o maternal"                          , "character" , "maternal"        ,
  "no_uf_paciente"                  , "Nome UF de resid\u00eancia do paciente"                           , "character" , "paciente"        ,
  "no_uf_estabelecimento"           , "Nome UF do estabelecimento"                                       , "character" , "estabelecimento" ,
  "dt_deletado_rnds"                , "Data/hora de exclus\u00e3o do registro na RNDS"                   , "character" , "registro"
)

# ============================================================================
# what the aggregated files have that the published tables do not explain
# ============================================================================

#' IMUNO codes of the dose files that are subtotals, not vaccines
#'
#' They are not in IMUNO.CNV (the numeric ones are only in the coverage tables,
#' COBIMU*.CNV and IMUNOTC.CNV) and repeat doses counted in other rows.
#' Without them (and without the rows with no IMUNO, 2013-2016) the files
#' give the TabNet totals of every year and state from 1994 to 2016 (two
#' doses apart in Sergipe in 2008), except
#' 2004, 2005, 2009 and 2012, when TabNet adds code 75 as "Ignorado".
#' @noRd
sipni_subtotal_codes <- c(
  "73",
  "74",
  "75",
  "80",
  "95",
  "98",
  stringr::str_c("X", 150:158),
  "X160",
  "XX"
)

#' Coverage codes missing from IMUNOCOB.DBF
#'
#' Labels of COBIMU.CNV (files until 2012), COBIMUNOW.CNV (2013 on) and the
#' TabNet form (026, 046). Codes 002 and 076-079 mean something else in
#' COBIMUNOW.CNV, but in the data they only occur until 2012.
#' @noRd
sipni_coverage_labels <- c(
  "002" = "BCG",
  "016" = "Poliomielite oral (VOP)",
  "022" = "Influenza (campanha)",
  "023" = "Dupla Viral (SR)",
  "026" = "Tetravalente (DTP/Hib) (TETRA)",
  "046" = "Varicela",
  "050" = "Poliomielite oral (campanha 1\u00aa etapa) (VOP)",
  "051" = "Poliomielite oral (campanha 2\u00aa etapa) (VOP)",
  "056" = "Tr\u00edplice Viral (campanha) (SCR)",
  "059" = "Meningococo C 9 anos",
  "062" = "HPV Quadrivalente D1 10 anos - Feminino",
  "063" = "HPV Quadrivalente D2 10 anos - Feminino",
  "064" = "HPV Quadrivalente D1 11 anos - Feminino",
  "065" = "HPV Quadrivalente D2 11 anos - Feminino",
  "066" = "HPV Quadrivalente D1 12 anos - Feminino",
  "067" = "HPV Quadrivalente D1 9 anos - Feminino",
  "068" = "HPV Quadrivalente D2 9 anos - Feminino",
  "069" = "HPV Quadrivalente D2 12 anos - Feminino",
  "070" = "HPV Quadrivalente D1 13 anos - Feminino",
  "071" = "HPV Quadrivalente D2 13 anos - Feminino",
  "076" = "Totais das vacinas contra sarampo e rub\u00e9ola",
  "077" = "Totais das vacinas contra difteria e t\u00e9tano",
  "078" = "Totais das vacinas Hib+Tetra+Penta+Hexavalente",
  "079" = "Totais das vacinas DTP+T.Cel+Tetra+Penta",
  "081" = "HPV Quadrivalente D1 11 anos - Masculino",
  "082" = "HPV Quadrivalente D2 11 anos - Masculino",
  "083" = "HPV Quadrivalente D1 12 anos - Masculino",
  "084" = "HPV Quadrivalente D2 12 anos - Masculino",
  "085" = "HPV Quadrivalente D1 13 anos - Masculino",
  "086" = "HPV Quadrivalente D2 13 anos - Masculino",
  "087" = "Meningococo C 10 anos",
  "088" = "Meningococo C 11 anos",
  "089" = "Meningococo C 12 anos",
  "090" = "Meningococo C 13 anos"
)

#' States with no aggregated data in the first years
#'
#' The files are empty at DATASUS, as its technical note says.
#' @noRd
sipni_no_data_ufs <- list(
  "1994" = c(
    "AL",
    "AP",
    "DF",
    "MG",
    "MS",
    "PB",
    "PR",
    "RJ",
    "RS",
    "SE",
    "SP",
    "TO"
  ),
  "1995" = c("MG", "MS", "TO"),
  "1996" = "MG"
)

#' Years whose subtotal rows have doses, in every state
#' @noRd
sipni_subtotal_years <- c(2004L, 2005L, 2009L, 2012:2016)

#' Months whose JSON and CSV exports disagree at the Ministry
#'
#' Rows counted in both files in December 2026; the other 82 months have
#' matching sizes. `incomplete` is the source that reads the smaller file and
#' `source_etag` the ETag of that file: the warning stops when the Ministry
#' republishes it.
#' @noRd
sipni_json_mismatch <- tibble::tibble(
  year = 2025L,
  month = c(5L, 10L),
  incomplete = c("r2", "datasus"),
  source_etag = c(
    "\"94d3efa3a51e2e7525bb6e86743085e8-68\"",
    "\"d6e6fb6cea130df4f77ea4d686e006eb-185\""
  ),
  json_rows = c(5895917, 13298741),
  csv_rows = c(32666708, 9973489)
)

#' Months that are short in both exports of the Ministry
#'
#' Found in December 2026 by comparison with the official tabulations, since
#' the JSON and the CSV agree. August 2021 has 61% of the COVID-19 doses of the
#' vaccination panel (the other months of 2021 and 2022 have 100% to 101%).
#' June and December 2020 have, without influenza, 51% and 49% of the doses of
#' TabNet (the months next to them, 78% to 90%). In the three the doses are
#' missing in every state. ETags as in `sipni_json_mismatch`.
#' @noRd
sipni_short_months <- tibble::tibble(
  year = c(2020L, 2020L, 2021L),
  month = c(6L, 12L, 8L),
  share = c("about half", "about half", "about 60%"),
  json_etag = c(
    "\"607d4fb2a5c2d92a96f8621cb7fbaa5a-124\"",
    "\"ed6b468aba0eb4376a1b13f3825d403a-63\"",
    "\"d8fa576389ea35f51b68e1e178b17919-399\""
  ),
  csv_etag = c(
    "\"850fdabaeb8216d8d8e8ed5f13ffdd45-96\"",
    "\"20b7846df25cfb2d486259ee0b0c142d-50\"",
    "\"1e937b101209e7e6a7fa0672e70037a3-309\""
  )
)
