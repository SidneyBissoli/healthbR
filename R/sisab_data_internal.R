# sisab internal data definitions for healthbR package
# constants, metadata, and reference data for the SISAB module
# (Sistema de Informacao em Saude para a Atencao Basica)

# ============================================================================
# API base URL
# ============================================================================

#' SISAB API base URL (relatorioaps backend)
#' @noRd
sisab_api_url <- "https://relatorioaps-prd.saude.gov.br"

# ============================================================================
# valid report types
# ============================================================================

#' SISAB report types with API endpoint paths
#'
#' `first` and `last` are the first and last competencias (YYYYMM) the API
#' returns, measured in 2026-12; `last` is NA for the reports still updated.
#' @noRd
sisab_valid_types <- tibble::tibble(
  code = c("aps", "sb", "acs", "pns", "ab", "sb_v1"),
  name = c(
    "Cobertura Potencial da Aten\u00e7\u00e3o Prim\u00e1ria",
    "Cobertura de Sa\u00fade Bucal",
    "Cobertura de Agentes Comunit\u00e1rios de Sa\u00fade",
    "Cobertura da APS no Plano Nacional de Sa\u00fade (PNS) 2020-2023",
    "Cobertura da Aten\u00e7\u00e3o B\u00e1sica (m\u00e9todo anterior)",
    "Cobertura de Sa\u00fade Bucal (m\u00e9todo anterior)"
  ),
  endpoint = c(
    "/cobertura/aps",
    "/cobertura/sb/v2",
    "/cobertura/acs",
    "/cobertura/pns",
    "/cobertura/ab",
    "/cobertura/sb/v1"
  ),
  first = c(202101L, 202301L, 200707L, 202012L, 200707L, 200707L),
  last = c(NA, NA, NA, 202405L, 202012L, 202412L),
  description = c(
    "Capacidade das equipes eSF, eAP, eSFR, eCR e eAPP (2021-atual)",
    "Capacidade das equipes de sa\u00fade bucal (2023-atual)",
    "Cobertura de agentes comunit\u00e1rios de sa\u00fade (2007-atual)",
    "Pessoas cadastradas em equipes pagas pelo Minist\u00e9rio (12/2020-05/2024)",
    "Cobertura por eSF e equipes equivalentes (07/2007-12/2020)",
    "Cobertura por equipes de sa\u00fade bucal (07/2007-12/2024)"
  )
)

# ============================================================================
# valid geographic levels
# ============================================================================

#' SISAB valid geographic levels (mapped to API parameter values)
#' @noRd
sisab_valid_levels <- c(
  "brazil" = "BRASIL",
  "region" = "REGIAO",
  "uf" = "UF",
  "municipality" = "MUNICIPIO"
)

#' Month abbreviations of the PNS report, which writes "DEC/2020"
#' @noRd
sisab_month_abb <- c(
  "JAN",
  "FEB",
  "MAR",
  "APR",
  "MAY",
  "JUN",
  "JUL",
  "AUG",
  "SEP",
  "OCT",
  "NOV",
  "DEC"
)

# ============================================================================
# UF code map (abbreviation -> IBGE code)
# ============================================================================

#' Brazilian UF abbreviations to IBGE codes
#' @noRd
sisab_uf_map <- c(
  "AC" = "12",
  "AL" = "27",
  "AP" = "16",
  "AM" = "13",
  "BA" = "29",
  "CE" = "23",
  "DF" = "53",
  "ES" = "32",
  "GO" = "52",
  "MA" = "21",
  "MT" = "51",
  "MS" = "50",
  "MG" = "31",
  "PA" = "15",
  "PB" = "25",
  "PR" = "41",
  "PE" = "26",
  "PI" = "22",
  "RJ" = "33",
  "RN" = "24",
  "RS" = "43",
  "RO" = "11",
  "RR" = "14",
  "SC" = "42",
  "SP" = "35",
  "SE" = "28",
  "TO" = "17"
)

# ============================================================================
# variables metadata per report type
# ============================================================================

#' SISAB APS potential coverage: variables metadata
#' @noRd
sisab_variables_aps <- tibble::tribble(
  ~variable                     , ~description                                                             , ~type       , ~section        ,
  "nuComp"                      , "Compet\u00eancia CNES (MM/YYYY)"                                        , "character" , "temporal"      ,
  "coRegiao"                    , "C\u00f3digo da regi\u00e3o"                                             , "character" , "geografia"     ,
  "noRegiao"                    , "Nome da regi\u00e3o"                                                    , "character" , "geografia"     ,
  "sgRegiao"                    , "Sigla da regi\u00e3o"                                                   , "character" , "geografia"     ,
  "coUfIbge"                    , "C\u00f3digo UF IBGE"                                                    , "character" , "geografia"     ,
  "noUf"                        , "Nome da UF"                                                             , "character" , "geografia"     ,
  "noUfAcentuado"               , "Nome da UF (com acentos)"                                               , "character" , "geografia"     ,
  "sgUf"                        , "Sigla da UF"                                                            , "character" , "geografia"     ,
  "coMunicipioIbge"             , "C\u00f3digo munic\u00edpio IBGE (6 d\u00edgitos)"                       , "character" , "geografia"     ,
  "noMunicipioIbge"             , "Nome do munic\u00edpio"                                                 , "character" , "geografia"     ,
  "noMunicipioAcentuado"        , "Nome do munic\u00edpio (com acentos)"                                   , "character" , "geografia"     ,
  "coClassificacaoTipologia"    , "Tipologia do munic\u00edpio (s\u00f3 munic\u00edpio)"                   , "character" , "classificacao" ,
  "nuAnoReferencia"             , "Ano de refer\u00eancia da popula\u00e7\u00e3o (s\u00f3 munic\u00edpio)" , "character" , "classificacao" ,
  "tpOrigemBasePopulacao"       , "Origem da base de popula\u00e7\u00e3o (s\u00f3 munic\u00edpio)"         , "character" , "classificacao" ,
  "qtPopulacao"                 , "Popula\u00e7\u00e3o"                                                    , "numeric"   , "populacao"     ,
  "qtEsf"                       , "Equipes eSF"                                                            , "numeric"   , "equipes"       ,
  "qtEap30"                     , "Equipes eAP 30h"                                                        , "numeric"   , "equipes"       ,
  "qtEap20"                     , "Equipes eAP 20h"                                                        , "numeric"   , "equipes"       ,
  "qtEsfr"                      , "Equipes eSFR"                                                           , "numeric"   , "equipes"       ,
  "qtCadastroEsfr"              , "Pessoas cadastradas em eSFR"                                            , "numeric"   , "equipes"       ,
  "qtEcr"                       , "Equipes eCR"                                                            , "numeric"   , "equipes"       ,
  "qtCadastroEcr"               , "Pessoas cadastradas em eCR"                                             , "numeric"   , "equipes"       ,
  "qtEapp20"                    , "Equipes eAPP 20h"                                                       , "numeric"   , "equipes"       ,
  "qtCadastroEapp20"            , "Pessoas cadastradas em eAPP 20h"                                        , "numeric"   , "equipes"       ,
  "qtEapp30"                    , "Equipes eAPP 30h"                                                       , "numeric"   , "equipes"       ,
  "qtCadastroEapp30"            , "Pessoas cadastradas em eAPP 30h"                                        , "numeric"   , "equipes"       ,
  "qtCadastroEquipeEsfrEcrEapp" , "Pessoas cadastradas em eSFR, eCR e eAPP"                                , "numeric"   , "equipes"       ,
  "qtCapacidadeEquipe"          , "Capacidade das equipes (pessoas)"                                       , "numeric"   , "cobertura"     ,
  "qtCobertura"                 , "Cobertura potencial (%), pode passar de 100"                            , "numeric"   , "cobertura"
)

#' SISAB SB (Saude Bucal) coverage: variables metadata
#' @noRd
sisab_variables_sb <- tibble::tribble(
  ~variable                          , ~description                                            , ~type       , ~section        ,
  "nuCompetencia"                    , "Compet\u00eancia CNES (YYYYMM)"                        , "character" , "temporal"      ,
  "coRegiao"                         , "C\u00f3digo da regi\u00e3o"                            , "character" , "geografia"     ,
  "noRegiao"                         , "Nome da regi\u00e3o"                                   , "character" , "geografia"     ,
  "sgRegiao"                         , "Sigla da regi\u00e3o"                                  , "character" , "geografia"     ,
  "coUfIbge"                         , "C\u00f3digo UF IBGE"                                   , "character" , "geografia"     ,
  "noUf"                             , "Nome da UF"                                            , "character" , "geografia"     ,
  "noUfAcentuado"                    , "Nome da UF (com acentos)"                              , "character" , "geografia"     ,
  "sgUf"                             , "Sigla da UF"                                           , "character" , "geografia"     ,
  "coMunicipioIbge"                  , "C\u00f3digo munic\u00edpio IBGE (6 d\u00edgitos)"      , "character" , "geografia"     ,
  "noMunicipio"                      , "Nome do munic\u00edpio"                                , "character" , "geografia"     ,
  "noMunicipioAcentuado"             , "Nome do munic\u00edpio (com acentos)"                  , "character" , "geografia"     ,
  "qtPopulacao"                      , "Popula\u00e7\u00e3o"                                   , "numeric"   , "populacao"     ,
  "nuAnoReferencia"                  , "Ano de refer\u00eancia da popula\u00e7\u00e3o"         , "character" , "classificacao" ,
  "qtEquipeSb40h"                    , "Equipes de Sa\u00fade Bucal 40h"                       , "numeric"   , "equipes"       ,
  "qtEquipeSb30h"                    , "Equipes de Sa\u00fade Bucal 30h"                       , "numeric"   , "equipes"       ,
  "qtEquipeSb20h"                    , "Equipes de Sa\u00fade Bucal 20h"                       , "numeric"   , "equipes"       ,
  "qtParametroCadastroEquipeSb"      , "Popula\u00e7\u00e3o coberta por eSB"                   , "numeric"   , "cobertura"     ,
  "pcCoberturaSbSf"                  , "Cobertura por eSB (%)"                                 , "numeric"   , "cobertura"     ,
  "qtEquipeEsfr"                     , "Equipes eSFR"                                          , "numeric"   , "equipes"       ,
  "qtEquipeEcr"                      , "Equipes eCR"                                           , "numeric"   , "equipes"       ,
  "qtEquipeEapp"                     , "Equipes eAPP"                                          , "numeric"   , "equipes"       ,
  "qtSisabCadastroEquipeEsfrEcrEapp" , "Pessoas cadastradas em eSFR, eCR e eAPP"               , "numeric"   , "equipes"       ,
  "qtParametroCadastroEquipeSbAps"   , "Popula\u00e7\u00e3o coberta por eSB, eSFR, eCR e eAPP" , "numeric"   , "cobertura"     ,
  "pcCoberturaSbAps"                 , "Cobertura de sa\u00fade bucal na APS (%)"              , "numeric"   , "cobertura"
)

#' SISAB ACS coverage: variables metadata
#' @noRd
sisab_variables_acs <- tibble::tribble(
  ~variable                   , ~description                                                      , ~type       , ~section        ,
  "nuComp"                    , "Compet\u00eancia CNES (YYYYMM)"                                  , "character" , "temporal"      ,
  "coRegiao"                  , "C\u00f3digo da regi\u00e3o"                                      , "character" , "geografia"     ,
  "noRegiao"                  , "Nome da regi\u00e3o"                                             , "character" , "geografia"     ,
  "sgRegiao"                  , "Sigla da regi\u00e3o"                                            , "character" , "geografia"     ,
  "coUfIbge"                  , "C\u00f3digo UF IBGE"                                             , "character" , "geografia"     ,
  "noUfAcentuado"             , "Nome da UF (com acentos)"                                        , "character" , "geografia"     ,
  "sgUf"                      , "Sigla da UF"                                                     , "character" , "geografia"     ,
  "coMunicipioIbge"           , "C\u00f3digo munic\u00edpio IBGE (6 d\u00edgitos)"                , "character" , "geografia"     ,
  "noMunicipioAcentuado"      , "Nome do munic\u00edpio (com acentos)"                            , "character" , "geografia"     ,
  "qtAcsAtivoAb"              , "ACS ativos"                                                      , "numeric"   , "agentes"       ,
  "qtAcsCoberturaAb"          , "ACS considerados na cobertura"                                   , "numeric"   , "agentes"       ,
  "nuAnoPopulacaoConsiderada" , "Ano da popula\u00e7\u00e3o considerada (s\u00f3 munic\u00edpio)" , "character" , "classificacao" ,
  "tpOrigemBasePopulacao"     , "Origem da base de popula\u00e7\u00e3o (s\u00f3 munic\u00edpio)"  , "character" , "classificacao" ,
  "qtPopulacao"               , "Popula\u00e7\u00e3o"                                             , "numeric"   , "populacao"     ,
  "qtCoberturaAcsAb"          , "Popula\u00e7\u00e3o coberta por ACS (575 por agente)"            , "numeric"   , "cobertura"     ,
  "pcCoberturaAcsAb"          , "Cobertura por ACS (%)"                                           , "numeric"   , "cobertura"
)

#' SISAB PNS (Plano Nacional de Saude, not the survey) coverage: variables metadata
#' @noRd
sisab_variables_pns <- tibble::tribble(
  ~variable                , ~description                                                                          , ~type       , ~section    ,
  "nuComp"                 , "Compet\u00eancia (MMM/YYYY, m\u00eas em ingl\u00eas)"                                , "character" , "temporal"  ,
  "coRegiao"               , "C\u00f3digo da regi\u00e3o"                                                          , "character" , "geografia" ,
  "noRegiao"               , "Nome da regi\u00e3o"                                                                 , "character" , "geografia" ,
  "sgRegiao"               , "Sigla da regi\u00e3o"                                                                , "character" , "geografia" ,
  "coUfIbge"               , "C\u00f3digo UF IBGE"                                                                 , "character" , "geografia" ,
  "noUf"                   , "Nome da UF"                                                                          , "character" , "geografia" ,
  "noUfAcentuado"          , "Nome da UF (com acentos)"                                                            , "character" , "geografia" ,
  "sgUf"                   , "Sigla da UF"                                                                         , "character" , "geografia" ,
  "coMunicipioIbge"        , "C\u00f3digo munic\u00edpio IBGE (6 d\u00edgitos)"                                    , "character" , "geografia" ,
  "noMunicipioIbge"        , "Nome do munic\u00edpio"                                                              , "character" , "geografia" ,
  "noMunicipioAcentuado"   , "Nome do munic\u00edpio (com acentos)"                                                , "character" , "geografia" ,
  "qtPopulacao"            , "Popula\u00e7\u00e3o"                                                                 , "numeric"   , "populacao" ,
  "qtEapPaga"              , "Equipes eAP pagas"                                                                   , "numeric"   , "equipes"   ,
  "qtEsfPaga"              , "Equipes eSF pagas"                                                                   , "numeric"   , "equipes"   ,
  "qtCadastroEapPaga"      , "Pessoas cadastradas em eAP pagas"                                                    , "numeric"   , "equipes"   ,
  "qtCadastroEsfPaga"      , "Pessoas cadastradas em eSF pagas"                                                    , "numeric"   , "equipes"   ,
  "qtTotalCadastroApsPaga" , "Pessoas cadastradas em equipes pagas"                                                , "numeric"   , "equipes"   ,
  "vlCobertura"            , "Cobertura (%), com cadastros limitados \u00e0 popula\u00e7\u00e3o do munic\u00edpio" , "numeric"   , "cobertura"
)

#' SISAB AB (Atencao Basica) coverage, the method used until 2020: variables metadata
#' @noRd
sisab_variables_ab <- tibble::tribble(
  ~variable                   , ~description                                                                          , ~type       , ~section        ,
  "nuComp"                    , "Compet\u00eancia CNES (YYYYMM)"                                                      , "character" , "temporal"      ,
  "coRegiao"                  , "C\u00f3digo da regi\u00e3o"                                                          , "character" , "geografia"     ,
  "noRegiao"                  , "Nome da regi\u00e3o"                                                                 , "character" , "geografia"     ,
  "sgRegiao"                  , "Sigla da regi\u00e3o"                                                                , "character" , "geografia"     ,
  "coUfIbge"                  , "C\u00f3digo UF IBGE"                                                                 , "character" , "geografia"     ,
  "noUfAcentuado"             , "Nome da UF (com acentos)"                                                            , "character" , "geografia"     ,
  "sgUf"                      , "Sigla da UF"                                                                         , "character" , "geografia"     ,
  "coMunicipioIbge"           , "C\u00f3digo munic\u00edpio IBGE (6 d\u00edgitos)"                                    , "character" , "geografia"     ,
  "noMunicipioAcentuado"      , "Nome do munic\u00edpio (com acentos)"                                                , "character" , "geografia"     ,
  "qtEsf"                     , "Equipes eSF"                                                                         , "numeric"   , "equipes"       ,
  "qtEAbParametrizada"        , "Equipes de Aten\u00e7\u00e3o B\u00e1sica parametrizadas"                             , "numeric"   , "equipes"       ,
  "qtChMedico"                , "Carga hor\u00e1ria m\u00e9dica para equipes equivalentes (s\u00f3 munic\u00edpio)"   , "numeric"   , "equipes"       ,
  "qtChEnfermeiro"            , "Carga hor\u00e1ria de enfermagem para equipes equivalentes (s\u00f3 munic\u00edpio)" , "numeric"   , "equipes"       ,
  "qtEAbEquivalenteCh"        , "Equipes equivalentes por carga hor\u00e1ria"                                         , "numeric"   , "equipes"       ,
  "qtEsfAb"                   , "Total de equipes (eSF, parametrizadas e equivalentes)"                               , "numeric"   , "equipes"       ,
  "nuAnoPopulacaoConsiderada" , "Ano da popula\u00e7\u00e3o considerada (s\u00f3 munic\u00edpio)"                     , "character" , "classificacao" ,
  "tpOrigemBasePopulacao"     , "Origem da base de popula\u00e7\u00e3o (s\u00f3 munic\u00edpio)"                      , "character" , "classificacao" ,
  "qtPopulacao"               , "Popula\u00e7\u00e3o"                                                                 , "numeric"   , "populacao"     ,
  "qtCoberturaSf"             , "Popula\u00e7\u00e3o coberta por eSF"                                                 , "numeric"   , "cobertura"     ,
  "pcCoberturaSf"             , "Cobertura por eSF (%)"                                                               , "numeric"   , "cobertura"     ,
  "qtCoberturaAb"             , "Popula\u00e7\u00e3o coberta na Aten\u00e7\u00e3o B\u00e1sica"                        , "numeric"   , "cobertura"     ,
  "pcCoberturaAb"             , "Cobertura da Aten\u00e7\u00e3o B\u00e1sica (%)"                                      , "numeric"   , "cobertura"
)

#' SISAB SB (Saude Bucal) coverage, the previous method: variables metadata
#' @noRd
sisab_variables_sb_v1 <- tibble::tribble(
  ~variable                 , ~description                                             , ~type       , ~section    ,
  "nuCompetencia"           , "Compet\u00eancia CNES (YYYYMM)"                         , "character" , "temporal"  ,
  "coRegiao"                , "C\u00f3digo da regi\u00e3o"                             , "character" , "geografia" ,
  "noRegiao"                , "Nome da regi\u00e3o"                                    , "character" , "geografia" ,
  "sgRegiao"                , "Sigla da regi\u00e3o"                                   , "character" , "geografia" ,
  "coUfIbge"                , "C\u00f3digo UF IBGE"                                    , "character" , "geografia" ,
  "noUf"                    , "Nome da UF"                                             , "character" , "geografia" ,
  "noUfAcentuado"           , "Nome da UF (com acentos)"                               , "character" , "geografia" ,
  "sgUf"                    , "Sigla da UF"                                            , "character" , "geografia" ,
  "coMunicipioIbge"         , "C\u00f3digo munic\u00edpio IBGE (6 d\u00edgitos)"       , "character" , "geografia" ,
  "noMunicipio"             , "Nome do munic\u00edpio"                                 , "character" , "geografia" ,
  "noMunicipioAcentuado"    , "Nome do munic\u00edpio (com acentos)"                   , "character" , "geografia" ,
  "qtPopulacao"             , "Popula\u00e7\u00e3o"                                    , "numeric"   , "populacao" ,
  "qtEquipeSb"              , "Equipes de Sa\u00fade Bucal"                            , "numeric"   , "equipes"   ,
  "qtEquipeParametrizada"   , "Equipes parametrizadas"                                 , "numeric"   , "equipes"   ,
  "qtEquipeSbEquivalenteCh" , "Equipes equivalentes por carga hor\u00e1ria"            , "numeric"   , "equipes"   ,
  "qtEquipeSbAb"            , "Total de equipes (zerado na fonte desde 05/2020)"       , "numeric"   , "equipes"   ,
  "qtCoberturaSb"           , "Popula\u00e7\u00e3o coberta por eSB"                    , "numeric"   , "cobertura" ,
  "vlCoberturaSb"           , "Cobertura por eSB (%)"                                  , "numeric"   , "cobertura" ,
  "qtCoberturaSbAb"         , "Popula\u00e7\u00e3o coberta por sa\u00fade bucal na AB" , "numeric"   , "cobertura" ,
  "vlCoberturaSbAb"         , "Cobertura de sa\u00fade bucal na AB (%)"                , "numeric"   , "cobertura"
)
