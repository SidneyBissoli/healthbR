# sim internal data definitions for healthbR package
# constants, metadata, and dictionary data for the SIM module

# ============================================================================
# available years
# ============================================================================

#' SIM available years by status
#'
#' Final years live in `CID9/` (1979-1995) and `CID10/` (from 1996) on the
#' DATASUS FTP, preliminary ones in `PRELIM/` (rewritten without notice until
#' the year closes, around December of the following year). Each folder has
#' `DORES` (non-fetal deaths, one file per UF) and `DOFET` (fetal deaths, one
#' national file). The monitor probes the CID-10 and PRELIM folders; the
#' CID-9 era is closed.
#' @noRd
sim_available_years <- list(
  final = 1979L:2024L,
  preliminary = 2025L:2026L
)

# ============================================================================
# UF codes
# ============================================================================

#' Brazilian state (UF) abbreviations
#' @noRd
sim_uf_list <- c(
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

#' UF abbreviation to IBGE code mapping
#' @noRd
sim_uf_codes <- c(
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
# variables metadata
# ============================================================================

#' SIM variables metadata tibble
#' @noRd
sim_variables_metadata <- tibble::tibble(
  variable = c(
    # identification
    "TIPOBITO",
    "DTOBITO",
    "HORAOBITO",
    "NATURAL",
    "DTNASC",
    # location
    "CODMUNRES",
    "CODMUNOCOR",
    "LOCOCOR",
    # demographics
    "SEXO",
    "IDADE",
    "RACACOR",
    "ESTCIV",
    "ESC",
    "ESC2010",
    "OCUP",
    # cause of death
    "CAUSABAS",
    "CAUSABAS_O",
    "LINHAA",
    "LINHAB",
    "LINHAC",
    "LINHAD",
    "LINHAII",
    "CIRCOBITO",
    # maternal/perinatal
    "IDADEMAE",
    "ESCMAE",
    "GESTACAO",
    "GRAVIDEZ",
    "PARTO",
    "OBITOGRAV",
    "OBITOPUERP",
    "PESO",
    # investigation
    "ASSISTMED",
    "EXAME",
    "CIRURGIA",
    "NECROPSIA",
    "ACIDTRAB",
    "FONTE",
    "FONTEINV",
    "TPPOS"
  ),
  description = c(
    # identification
    "Tipo do \u00f3bito (1=fetal, 2=n\u00e3o fetal)",
    "Data do \u00f3bito (ddmmaaaa)",
    "Hora do \u00f3bito",
    "Naturalidade (c\u00f3digo IBGE)",
    "Data de nascimento (ddmmaaaa)",
    # location
    "Munic\u00edpio de resid\u00eancia (c\u00f3digo IBGE 6 d\u00edgitos)",
    "Munic\u00edpio de ocorr\u00eancia do \u00f3bito (c\u00f3digo IBGE)",
    "Local de ocorr\u00eancia (1=Hospital, 2=Outro estab., 3=Domic\u00edlio, 4=Via p\u00fablica, 5=Outros, 9=Ignorado)",
    # demographics
    "Sexo (M=Masculino, F=Feminino, I=Ignorado)",
    "Idade codificada (ver sim_dictionary('IDADE'))",
    "Ra\u00e7a/cor (1=Branca, 2=Preta, 3=Amarela, 4=Parda, 5=Ind\u00edgena)",
    "Estado civil",
    "Escolaridade em anos de estudo",
    "Escolaridade em s\u00e9ries (formato 2010+)",
    "Ocupa\u00e7\u00e3o (CBO-2002, a partir de 2006)",
    # cause of death
    "Causa b\u00e1sica do \u00f3bito (CID-10)",
    "Causa b\u00e1sica original (antes de recodifica\u00e7\u00e3o)",
    "CIDs informados na Linha A da DO",
    "CIDs informados na Linha B da DO",
    "CIDs informados na Linha C da DO",
    "CIDs informados na Linha D da DO",
    "CIDs informados na Parte II da DO",
    "Circunst\u00e2ncia do \u00f3bito (causas externas)",
    # maternal/perinatal
    "Idade da m\u00e3e",
    "Escolaridade da m\u00e3e",
    "Semanas de gesta\u00e7\u00e3o",
    "Tipo de gravidez (1=\u00danica, 2=Dupla, 3=Tripla+)",
    "Tipo de parto (1=Vaginal, 2=Ces\u00e1reo)",
    "\u00d3bito na gravidez (1=Sim, 2=N\u00e3o, 9=Ignorado)",
    "\u00d3bito no puerp\u00e9rio",
    "Peso ao nascer (gramas)",
    # investigation
    "Recebeu assist\u00eancia m\u00e9dica (1=Sim, 2=N\u00e3o, 9=Ignorado)",
    "Realiza\u00e7\u00e3o de exame complementar",
    "Realiza\u00e7\u00e3o de cirurgia",
    "Realiza\u00e7\u00e3o de necr\u00f3psia",
    "Acidente de trabalho",
    "Fonte da informa\u00e7\u00e3o",
    "Fonte de investiga\u00e7\u00e3o",
    "Tipo de posi\u00e7\u00e3o (investiga\u00e7\u00e3o)"
  ),
  type = c(
    # identification
    "character",
    "date_dmy",
    "character",
    "character",
    "date_dmy",
    # location
    "character",
    "character",
    "character",
    # demographics
    "character",
    "character",
    "character",
    "character",
    "character",
    "character",
    "character",
    # cause of death
    "character",
    "character",
    "character",
    "character",
    "character",
    "character",
    "character",
    "character",
    # maternal/perinatal
    "integer",
    "character",
    "character",
    "character",
    "character",
    "character",
    "character",
    "integer",
    # investigation
    "character",
    "character",
    "character",
    "character",
    "character",
    "character",
    "character",
    "character"
  ),
  section = c(
    # identification
    rep("identificacao", 5),
    # location
    rep("localizacao", 3),
    # demographics
    rep("demografica", 7),
    # cause of death
    rep("causa", 8),
    # maternal/perinatal
    rep("materna", 8),
    # investigation
    rep("investigacao", 8)
  )
)

# columns that exist only in the CID-9 era files (1979-1995), under other
# names than their CID-10 counterparts; kept as published
sim_variables_metadata <- dplyr::bind_rows(
  sim_variables_metadata,
  tibble::tibble(
    variable = c("DATAOBITO", "DATANASC", "MUNIRES", "MUNIOCOR"),
    description = c(
      "Data do \u00f3bito, 1979-1995 (aammdd; dia 00 quando n\u00e3o registrado)",
      "Data de nascimento, 1979-1995 (aaaammdd quando completa)",
      "Munic\u00edpio de resid\u00eancia, 1979-1995 (c\u00f3digo IBGE 7 d\u00edgitos)",
      "Munic\u00edpio de ocorr\u00eancia, 1979-1995 (c\u00f3digo IBGE 7 d\u00edgitos)"
    ),
    type = "character",
    section = c("identificacao", "identificacao", "localizacao", "localizacao")
  )
)

# the other columns of the CID-9 era files, as described in the DATASUS TAB
# manual (January 1997, Annex 3, `CID9/DOCS/MTAB16M.pdf` on the FTP);
# `contador` and `ETNIA` (1995 only) are not in the manual. One layout in all
# 466 state files and 17 fetal files, plus RACACOR and ETNIA from 1995
# (measured on 2026-12-11). Kept as character, as published. `age_years` is
# the column sim_data() derives from IDADE.
sim_variables_metadata <- dplyr::bind_rows(
  sim_variables_metadata,
  tibble::tribble(
    ~variable   , ~description                                                                                                                             , ~type       , ~section        ,
    "contador"  , "Contador sequencial do registro, 1979-1995 (campo interno)"                                                                             , "character" , "identificacao" ,
    "CARTORIO"  , "C\u00f3digo do cart\u00f3rio onde o \u00f3bito foi registrado, 1979-1995"                                                               , "character" , "identificacao" ,
    "REGISTRO"  , "N\u00famero de registro do \u00f3bito, 1979-1995"                                                                                       , "character" , "identificacao" ,
    "DATAREG"   , "Data do registro em cart\u00f3rio, 1979-1995 (aammdd; dia ou m\u00eas 00 quando n\u00e3o registrado)"                                   , "character" , "identificacao" ,
    "ESTCIVIL"  , "Estado civil, 1979-1995 (0=Ignorado, 1=Solteiro, 2=Casado, 3=Vi\u00favo, 4=Separado judicialmente, 5=Outro)"                            , "character" , "demografica"   ,
    "OCUPACAO"  , "Ocupa\u00e7\u00e3o, 1979-1995 (CBO da \u00e9poca)"                                                                                      , "character" , "demografica"   ,
    "INSTRUCAO" , "Instru\u00e7\u00e3o, 1979-1995 (0=Ignorado, 1=Nenhuma, 2=Primeiro grau, 3=Segundo grau, 4=Superior)"                                    , "character" , "demografica"   ,
    "ETNIA"     , "Etnia, 1995 (c\u00f3digos da TABETNIA.DBF em CID9/TABELAS)"                                                                             , "character" , "demografica"   ,
    "CODIGO"    , "C\u00f3digo do estabelecimento de ocorr\u00eancia, 1979-1995 (atribu\u00eddo pela UF ou munic\u00edpio, fora da base nacional)"         , "character" , "localizacao"   ,
    "BAIRES"    , "Bairro de resid\u00eancia, 1979-1995 (c\u00f3digo local, fora da base nacional)"                                                        , "character" , "localizacao"   ,
    "AREARES"   , "\u00c1rea de resid\u00eancia, 1979-1995 (c\u00f3digo local, fora da base nacional)"                                                     , "character" , "localizacao"   ,
    "CRSOCOR"   , "Regional de sa\u00fade de ocorr\u00eancia, 1979-1995 (c\u00f3digo local, fora da base nacional)"                                        , "character" , "localizacao"   ,
    "CRSRES"    , "Regional de sa\u00fade de resid\u00eancia, 1979-1995 (c\u00f3digo local, fora da base nacional)"                                        , "character" , "localizacao"   ,
    "UFINFORM"  , "UF que coletou e informou o \u00f3bito, 1979-1995"                                                                                      , "character" , "localizacao"   ,
    "TIPOVIOL"  , "Tipo de viol\u00eancia, 1979-1995 (0=Ignorado, 1=Homic\u00eddio, 2=Suic\u00eddio, 3=Acidente, 4=Outros)"                                , "character" , "causa"         ,
    "TIPOACID"  , "Tipo de acidente, 1979-1995 (0=Ignorado, 1=Atropelamento, 2=Demais acidentes de tr\u00e2nsito, 3=Queda, 4=Afogamento, 5=Outros)"        , "character" , "causa"         ,
    "LOCACID"   , "Local do acidente, 1979-1995 (0=Ignorado, 1=Via p\u00fablica, 2=Domic\u00edlio, 3=Outro, 4=Local de trabalho)"                          , "character" , "causa"         ,
    "OCUPPAI"   , "Ocupa\u00e7\u00e3o do pai, 1979-1995 (\u00f3bitos fetais e menores de 1 ano)"                                                           , "character" , "materna"       ,
    "INSTRPAI"  , "Instru\u00e7\u00e3o do pai, 1979-1995 (c\u00f3digos de INSTRUCAO; \u00f3bitos fetais e menores de 1 ano)"                               , "character" , "materna"       ,
    "OCUPMAE"   , "Ocupa\u00e7\u00e3o da m\u00e3e, 1979-1995 (\u00f3bitos fetais e menores de 1 ano)"                                                      , "character" , "materna"       ,
    "INSTRMAE"  , "Instru\u00e7\u00e3o da m\u00e3e, 1979-1995 (c\u00f3digos de INSTRUCAO; \u00f3bitos fetais e menores de 1 ano)"                          , "character" , "materna"       ,
    "FILHVIVOS" , "Filhos vivos, 1979-1995 (00=ignorado, XX=nenhum)"                                                                                       , "character" , "materna"       ,
    "FILHMORT"  , "Filhos mortos, 1979-1995 (00=nenhum)"                                                                                                   , "character" , "materna"       ,
    "SEMANGEST" , "Semanas de gesta\u00e7\u00e3o, 1979-1995 (1979-1994: 1=<20, 2=20-27, 3=28+; 1995: 4=<21, 5=22-27, 6=28-36, 7=37-41, 8=42+; 0=Ignorado)" , "character" , "materna"       ,
    "TIPOGRAV"  , "Tipo de gravidez, 1979-1995 (0=Ignorado, 1=\u00danica, 2=Dupla, 3=Tr\u00edplice, 4=Mais de 3)"                                          , "character" , "materna"       ,
    "TIPOPARTO" , "Tipo de parto, 1979-1995 (0=Ignorado, 1=Espont\u00e2neo, 2=Operat\u00f3rio, 3=F\u00f3rceps, 4=Outro)"                                   , "character" , "materna"       ,
    "PESONASC"  , "Peso ao nascer em gramas, 1979-1995"                                                                                                    , "character" , "materna"       ,
    "OBITOFE1"  , "Gr\u00e1vida no momento da morte, 1979-1995 (\u00f3bitos femininos em idade f\u00e9rtil; 0=Ignorado, 1=Sim, 2=N\u00e3o)"                , "character" , "materna"       ,
    "OBITOFE2"  , "Gr\u00e1vida nos 12 meses anteriores \u00e0 morte, 1979-1995 (0=Ignorado, 1=Sim, 2=N\u00e3o)"                                           , "character" , "materna"       ,
    "ATESTANTE" , "M\u00e9dico atestante, 1979-1995 (0=Ignorado, 1=Assistente, 2=Substituto, 3=IML, 4=SVO, 5=Outro)"                                       , "character" , "investigacao"  ,
    "FONTINFO"  , "Fonte da informa\u00e7\u00e3o, 1979-1995 (0=Ignorado, 1=Boletim de ocorr\u00eancia, 2=Hospital, 3=Fam\u00edlia, 4=Outro)"               , "character" , "investigacao"  ,
    "CRITICA"   , "Controle interno, 1979-1995"                                                                                                            , "character" , "investigacao"  ,
    "NUMEXPORT" , "Controle interno, 1979-1995"                                                                                                            , "character" , "investigacao"  ,
    "age_years" , "Idade em anos, calculada pelo pacote a partir de IDADE (decode_age = TRUE)"                                                             , "double"    , "demografica"
  )
)

# ============================================================================
# dictionary data
# ============================================================================

#' SIM data dictionary tibble
#' @noRd
sim_dictionary_data <- tibble::tibble(
  variable = c(
    # TIPOBITO
    rep("TIPOBITO", 2),
    # SEXO
    rep("SEXO", 3),
    # RACACOR
    rep("RACACOR", 5),
    # ESTCIV
    rep("ESTCIV", 6),
    # ESC
    rep("ESC", 6),
    # LOCOCOR
    rep("LOCOCOR", 6),
    # CIRCOBITO
    rep("CIRCOBITO", 5),
    # ASSISTMED
    rep("ASSISTMED", 3),
    # GRAVIDEZ
    rep("GRAVIDEZ", 4),
    # PARTO
    rep("PARTO", 3),
    # OBITOGRAV
    rep("OBITOGRAV", 3),
    # OBITOPUERP
    rep("OBITOPUERP", 4),
    # IDADE (unit codes)
    rep("IDADE", 6)
  ),
  description = c(
    rep("Tipo do \u00f3bito", 2),
    rep("Sexo", 3),
    rep("Ra\u00e7a/cor", 5),
    rep("Estado civil", 6),
    rep("Escolaridade (anos de estudo)", 6),
    rep("Local de ocorr\u00eancia", 6),
    rep("Circunst\u00e2ncia do \u00f3bito", 5),
    rep("Assist\u00eancia m\u00e9dica", 3),
    rep("Tipo de gravidez", 4),
    rep("Tipo de parto", 3),
    rep("\u00d3bito na gravidez", 3),
    rep("\u00d3bito no puerp\u00e9rio", 4),
    rep("Idade (1\u00ba d\u00edgito = unidade)", 6)
  ),
  code = c(
    # TIPOBITO
    "1",
    "2",
    # SEXO
    "M",
    "F",
    "I",
    # RACACOR
    "1",
    "2",
    "3",
    "4",
    "5",
    # ESTCIV
    "1",
    "2",
    "3",
    "4",
    "5",
    "9",
    # ESC
    "1",
    "2",
    "3",
    "4",
    "5",
    "9",
    # LOCOCOR
    "1",
    "2",
    "3",
    "4",
    "5",
    "9",
    # CIRCOBITO
    "1",
    "2",
    "3",
    "4",
    "9",
    # ASSISTMED
    "1",
    "2",
    "9",
    # GRAVIDEZ
    "1",
    "2",
    "3",
    "9",
    # PARTO
    "1",
    "2",
    "9",
    # OBITOGRAV
    "1",
    "2",
    "9",
    # OBITOPUERP
    "1",
    "2",
    "3",
    "9",
    # IDADE
    "0",
    "1",
    "2",
    "3",
    "4",
    "5"
  ),
  label = c(
    # TIPOBITO
    "Fetal",
    "N\u00e3o fetal",
    # SEXO
    "Masculino",
    "Feminino",
    "Ignorado",
    # RACACOR
    "Branca",
    "Preta",
    "Amarela",
    "Parda",
    "Ind\u00edgena",
    # ESTCIV
    "Solteiro",
    "Casado",
    "Vi\u00favo",
    "Separado judicialmente",
    "Uni\u00e3o est\u00e1vel",
    "Ignorado",
    # ESC
    "Nenhuma",
    "1 a 3 anos",
    "4 a 7 anos",
    "8 a 11 anos",
    "12 e mais",
    "Ignorado",
    # LOCOCOR
    "Hospital",
    "Outro estab. sa\u00fade",
    "Domic\u00edlio",
    "Via p\u00fablica",
    "Outros",
    "Ignorado",
    # CIRCOBITO
    "Acidente",
    "Suic\u00eddio",
    "Homic\u00eddio",
    "Outros",
    "Ignorado",
    # ASSISTMED
    "Sim",
    "N\u00e3o",
    "Ignorado",
    # GRAVIDEZ
    "\u00danica",
    "Dupla",
    "Tripla e mais",
    "Ignorada",
    # PARTO
    "Vaginal",
    "Ces\u00e1reo",
    "Ignorado",
    # OBITOGRAV
    "Sim",
    "N\u00e3o",
    "Ignorado",
    # OBITOPUERP
    "De 0 a 42 dias",
    "De 43 dias a 1 ano",
    "N\u00e3o",
    "Ignorado",
    # IDADE
    "Minutos (< 1 hora)",
    "Horas",
    "Dias",
    "Meses",
    "Anos (0-99)",
    "Anos (100+)"
  )
)

# ============================================================================
# label maps for categorical variables
# ============================================================================

#' Label maps for SIM categorical variables
#' @noRd
sim_label_maps <- list(
  SEXO = c("M" = "Masculino", "F" = "Feminino", "I" = "Ignorado"),
  RACACOR = c(
    "1" = "Branca",
    "2" = "Preta",
    "3" = "Amarela",
    "4" = "Parda",
    "5" = "Ind\u00edgena"
  ),
  ESTCIV = c(
    "1" = "Solteiro",
    "2" = "Casado",
    "3" = "Vi\u00favo",
    "4" = "Separado judicialmente",
    "5" = "Uni\u00e3o est\u00e1vel",
    "9" = "Ignorado"
  ),
  LOCOCOR = c(
    "1" = "Hospital",
    "2" = "Outro estab. sa\u00fade",
    "3" = "Domic\u00edlio",
    "4" = "Via p\u00fablica",
    "5" = "Outros",
    "9" = "Ignorado"
  ),
  TIPOBITO = c("1" = "Fetal", "2" = "N\u00e3o fetal"),
  ESC = c(
    "1" = "Nenhuma",
    "2" = "1 a 3 anos",
    "3" = "4 a 7 anos",
    "4" = "8 a 11 anos",
    "5" = "12 e mais",
    "9" = "Ignorado"
  ),
  CIRCOBITO = c(
    "1" = "Acidente",
    "2" = "Suic\u00eddio",
    "3" = "Homic\u00eddio",
    "4" = "Outros",
    "9" = "Ignorado"
  ),
  ASSISTMED = c("1" = "Sim", "2" = "N\u00e3o", "9" = "Ignorado")
)
