# sih internal data definitions for healthbR package
# constants, metadata, and dictionary data for the SIH module

# ============================================================================
# available years
# ============================================================================

#' SIH available years by status
#' @noRd
sih_available_years <- list(
  # 1992-2007 exist only on the healthbr-data mirror (source = "r2"); the
  # DATASUS FTP folder the fallback reads (SIHSUS/200801_) starts in 2008.
  # RACA_COR exists only from 2008 on.
  final = 1992L:2024L,
  preliminary = 2025L:2026L
)

# ============================================================================
# UF codes
# ============================================================================

#' Brazilian state (UF) abbreviations
#' @noRd
sih_uf_list <- c(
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
# variables metadata
# ============================================================================

#' SIH variables metadata tibble
#' @noRd
sih_variables_metadata <- tibble::tibble(
  variable = c(
    # identificacao
    "N_AIH",
    "IDENT",
    "CEP",
    "MUNIC_RES",
    "MUNIC_MOV",
    # paciente
    "NASC",
    "SEXO",
    "IDADE",
    "COD_IDADE",
    "RACA_COR",
    "NACIONAL",
    "INSTRU",
    # clinica
    "DIAG_PRINC",
    "DIAG_SECUN",
    "DIAGSEC1",
    "CID_ASSO",
    "CID_MORTE",
    # procedimento
    "PROC_REA",
    "PROC_SOLIC",
    "QT_DIARIAS",
    # internacao
    "DT_INTER",
    "DT_SAIDA",
    "CAR_INT",
    "COMPLEX",
    "ESPEC",
    "DIAS_PERM",
    # hospital
    "CNES",
    "CNPJ_MANT",
    "NATUREZA",
    "GESTAO",
    # desfecho
    "MORTE",
    "COBRANCA",
    "CBOR",
    # financeiro
    "VAL_SH",
    "VAL_SP",
    "VAL_TOT",
    "VAL_UTI",
    "US_TOT",
    # uti
    "UTI_MES_TO",
    "MARCA_UTI",
    "UTI_INT_TO"
  ),
  description = c(
    # identificacao
    "N\u00famero da AIH",
    "Tipo de AIH (1=Normal, 5=Longa perman\u00eancia)",
    "CEP do paciente",
    "Munic\u00edpio de resid\u00eancia (c\u00f3digo IBGE 6 d\u00edgitos)",
    "Munic\u00edpio de atendimento (c\u00f3digo IBGE 6 d\u00edgitos)",
    # paciente
    "Data de nascimento (aaaammdd)",
    "Sexo (0=Ignorado, 1=Masculino, 3=Feminino)",
    "Idade (valor num\u00e9rico conforme COD_IDADE)",
    "C\u00f3digo da unidade de idade (2=dias, 3=meses, 4=anos)",
    "Ra\u00e7a/cor (01=Branca, 02=Preta, 03=Parda, 04=Amarela, 05=Ind\u00edgena, 99=Sem info)",
    "Nacionalidade do paciente",
    "Grau de instru\u00e7\u00e3o do paciente",
    # clinica
    "Diagn\u00f3stico principal (CID-10)",
    "Diagn\u00f3stico secund\u00e1rio (CID-10)",
    "Diagn\u00f3stico secund\u00e1rio 1 (CID-10)",
    "CID associado (causas externas)",
    "CID da causa da morte (se \u00f3bito)",
    # procedimento
    "Procedimento realizado (c\u00f3digo SUS)",
    "Procedimento solicitado (c\u00f3digo SUS)",
    "Quantidade de di\u00e1rias",
    # internacao
    "Data de interna\u00e7\u00e3o (aaaammdd)",
    "Data de sa\u00edda (aaaammdd)",
    "Car\u00e1ter de interna\u00e7\u00e3o (1=Eletiva, 2=Urg\u00eancia, 3-6=Outros)",
    "Complexidade (01=Aten\u00e7\u00e3o B\u00e1sica, 02=M\u00e9dia, 03=Alta)",
    "Especialidade do leito",
    "Dias de perman\u00eancia",
    # hospital
    "C\u00f3digo CNES do estabelecimento",
    "CNPJ do mantenedor",
    "Natureza jur\u00eddica do estabelecimento",
    "Tipo de gest\u00e3o (M=Municipal, E=Estadual)",
    # desfecho
    "\u00d3bito durante interna\u00e7\u00e3o (0=N\u00e3o, 1=Sim)",
    "Motivo de cobran\u00e7a",
    "CBO do m\u00e9dico respons\u00e1vel",
    # financeiro
    "Valor dos servi\u00e7os hospitalares",
    "Valor dos servi\u00e7os profissionais",
    "Valor total da AIH",
    "Valor de UTI",
    "Valor total dos procedimentos (US$)",
    # uti
    "Total de dias em UTI no m\u00eas",
    "Indica uso de UTI",
    "Total de dias em UTI na interna\u00e7\u00e3o"
  ),
  type = c(
    # identificacao
    "character",
    "character",
    "character",
    "character",
    "character",
    # paciente
    "date_ymd",
    "character",
    "integer",
    "character",
    "character",
    "character",
    "character",
    # clinica
    "character",
    "character",
    "character",
    "character",
    "character",
    # procedimento
    "character",
    "character",
    "integer",
    # internacao
    "date_ymd",
    "date_ymd",
    "character",
    "character",
    "character",
    "integer",
    # hospital
    "character",
    "character",
    "character",
    "character",
    # desfecho
    "character",
    "character",
    "character",
    # financeiro
    "double",
    "double",
    "double",
    "double",
    "double",
    # uti
    "integer",
    "character",
    "integer"
  ),
  section = c(
    # identificacao
    rep("identificacao", 5),
    # paciente
    rep("paciente", 7),
    # clinica
    rep("clinica", 5),
    # procedimento
    rep("procedimento", 3),
    # internacao
    rep("internacao", 6),
    # hospital
    rep("hospital", 4),
    # desfecho
    rep("desfecho", 3),
    # financeiro
    rep("financeiro", 5),
    # uti
    rep("uti", 3)
  )
)

# ============================================================================
# dictionary data
# ============================================================================

#' SIH data dictionary tibble
#' @noRd
sih_dictionary_data <- tibble::tibble(
  variable = c(
    # SEXO
    rep("SEXO", 3),
    # RACA_COR
    rep("RACA_COR", 6),
    # COD_IDADE
    rep("COD_IDADE", 3),
    # IDENT
    rep("IDENT", 2),
    # CAR_INT
    rep("CAR_INT", 6),
    # COMPLEX
    rep("COMPLEX", 3),
    # ESPEC
    rep("ESPEC", 10),
    # MORTE
    rep("MORTE", 2),
    # INSTRU
    rep("INSTRU", 5)
  ),
  description = c(
    rep("Sexo do paciente", 3),
    rep("Ra\u00e7a/cor do paciente", 6),
    rep("Unidade de medida da idade", 3),
    rep("Tipo de AIH", 2),
    rep("Car\u00e1ter da interna\u00e7\u00e3o", 6),
    rep("Complexidade", 3),
    rep("Especialidade do leito", 10),
    rep("\u00d3bito durante interna\u00e7\u00e3o", 2),
    rep("Grau de instru\u00e7\u00e3o", 5)
  ),
  code = c(
    # SEXO
    "0",
    "1",
    "3",
    # RACA_COR
    "01",
    "02",
    "03",
    "04",
    "05",
    "99",
    # COD_IDADE
    "2",
    "3",
    "4",
    # IDENT
    "1",
    "5",
    # CAR_INT
    "1",
    "2",
    "3",
    "4",
    "5",
    "6",
    # COMPLEX
    "01",
    "02",
    "03",
    # ESPEC
    "01",
    "02",
    "03",
    "04",
    "05",
    "06",
    "07",
    "08",
    "09",
    "10",
    # MORTE
    "0",
    "1",
    # INSTRU
    "0",
    "1",
    "2",
    "3",
    "4"
  ),
  label = c(
    # SEXO
    "Ignorado",
    "Masculino",
    "Feminino",
    # RACA_COR
    "Branca",
    "Preta",
    "Parda",
    "Amarela",
    "Ind\u00edgena",
    "Sem informa\u00e7\u00e3o",
    # COD_IDADE
    "Dias",
    "Meses",
    "Anos",
    # IDENT
    "Normal",
    "Longa perman\u00eancia",
    # CAR_INT
    "Eletiva",
    "Urg\u00eancia",
    "Acidente no local de trabalho",
    "Acidente no trajeto",
    "Outros acidentes de tr\u00e2nsito",
    "Outros tipos de les\u00f5es",
    # COMPLEX
    "Aten\u00e7\u00e3o B\u00e1sica",
    "M\u00e9dia complexidade",
    "Alta complexidade",
    # ESPEC
    "Cirurgia",
    "Obstetr\u00edcia",
    "Cl\u00ednica m\u00e9dica",
    "Cuidados prolongados",
    "Psiquiatria",
    "Tisiologia",
    "Pediatria",
    "Reabilita\u00e7\u00e3o",
    "Cl\u00ednica cir\u00fargica",
    "Hospital-dia",
    # MORTE
    "N\u00e3o",
    "Sim",
    # INSTRU
    "Sem instru\u00e7\u00e3o/analfabeto",
    "1\u00ba grau",
    "2\u00ba grau",
    "3\u00ba grau",
    "N\u00e3o informado"
  )
)

# ============================================================================
# label maps for categorical variables
# ============================================================================

#' Label maps for SIH categorical variables
#' @noRd
sih_label_maps <- list(
  SEXO = c("0" = "Ignorado", "1" = "Masculino", "3" = "Feminino"),
  RACA_COR = c(
    "01" = "Branca",
    "02" = "Preta",
    "03" = "Parda",
    "04" = "Amarela",
    "05" = "Ind\u00edgena",
    "99" = "Sem informa\u00e7\u00e3o"
  ),
  COD_IDADE = c("2" = "Dias", "3" = "Meses", "4" = "Anos"),
  IDENT = c("1" = "Normal", "5" = "Longa perman\u00eancia"),
  CAR_INT = c(
    "1" = "Eletiva",
    "2" = "Urg\u00eancia",
    "3" = "Acidente no local de trabalho",
    "4" = "Acidente no trajeto",
    "5" = "Outros acidentes de tr\u00e2nsito",
    "6" = "Outros tipos de les\u00f5es"
  ),
  COMPLEX = c(
    "01" = "Aten\u00e7\u00e3o B\u00e1sica",
    "02" = "M\u00e9dia complexidade",
    "03" = "Alta complexidade"
  ),
  MORTE = c("0" = "N\u00e3o", "1" = "Sim"),
  INSTRU = c(
    "0" = "Sem instru\u00e7\u00e3o/analfabeto",
    "1" = "1\u00ba grau",
    "2" = "2\u00ba grau",
    "3" = "3\u00ba grau",
    "4" = "N\u00e3o informado"
  )
)

# ============================================================================
# file types (RD, SP, RJ)
# ============================================================================

#' SIH file types read by sih_data(type =)
#'
#' DATASUS publishes one file per type, UF and billing competence:
#' RD (approved AIHs, one row per AIH), SP (professional services, one row
#' per act billed inside an AIH) and RJ (rejected AIHs, RD layout plus three
#' ST_* columns). `first` is the first competence year of the type;
#' `r2` says whether the healthbr-data mirror carries it; `ftp_first` is
#' the first year the FTP fallback reads. RD and SP before 2008 come only
#' from the mirror; RJ has no mirror and 2006-2007 live in the FTP folder
#' SIHSUS/199201_200712 (measured on the FTP listing of 2026-12-14: first RJ
#' file RJ..0604, first SP file SP..9706).
#' @noRd
sih_types <- list(
  RD = list(first = 1992L, r2 = TRUE, ftp_first = 2008L),
  SP = list(first = 1997L, r2 = TRUE, ftp_first = 2008L),
  RJ = list(first = 2006L, r2 = FALSE, ftp_first = 2006L)
)

#' SIH-SP variables metadata (all 36 columns of the SP file)
#'
#' From the DATASUS technical note IT_SIHSUS_1603 (SIHSUS/200801_/Doc),
#' corrected where the files disagree with it (measured on SPAC2501):
#' SP_AA/SP_MM hold the billing competence, not the admission month; the
#' note swaps SP_PF_DOC (15 digits, the professional's CNS) and SP_PJ_DOC
#' (14 digits, a CNPJ); SP_NF arrives with 20 characters, not 8.
#' @noRd
sih_sp_variables_metadata <- tibble::tibble(
  variable = c(
    # identificacao
    "SP_NAIH",
    "SP_U_AIH",
    "SP_AA",
    "SP_MM",
    "SEQUENCIA",
    "REMESSA",
    # estabelecimento
    "SP_GESTOR",
    "SP_UF",
    "SP_CNES",
    "SP_M_HOSP",
    # paciente
    "SP_M_PAC",
    "SP_DES_HOS",
    "SP_DES_PAC",
    # internacao
    "SP_PROCREA",
    "SP_DTINTER",
    "SP_DTSAIDA",
    "SP_CIDPRI",
    "SP_CIDSEC",
    # ato
    "SP_ATOPROF",
    "SP_QTD_ATO",
    "SP_QT_PROC",
    "SP_PTSP",
    "SP_NF",
    "SP_COMPLEX",
    "SERV_CLA",
    "SP_NUM_PR",
    "SP_TIPO",
    "SP_TP_ATO",
    # profissional
    "SP_CPFCGC",
    "SP_PF_CBO",
    "SP_PF_DOC",
    "SP_PJ_DOC",
    # financeiro
    "SP_VALATO",
    "IN_TP_VAL",
    "SP_FINANC",
    "SP_CO_FAEC"
  ),
  description = c(
    # identificacao
    "N\u00famero da AIH (liga ao N_AIH do RD)",
    "Indicador \u00fanico da AIH (1 = conta a AIH uma vez)",
    "Ano de processamento (compet\u00eancia) da AIH",
    "M\u00eas de processamento (compet\u00eancia) da AIH",
    "C\u00f3digo sequencial",
    "Nome da remessa",
    # estabelecimento
    "UF + munic\u00edpio de gest\u00e3o (UF0000 se gest\u00e3o estadual)",
    "Unidade da Federa\u00e7\u00e3o",
    "C\u00f3digo CNES do estabelecimento executante",
    "Munic\u00edpio do estabelecimento executante (IBGE 6 d\u00edgitos)",
    # paciente
    "Munic\u00edpio de resid\u00eancia do paciente (IBGE 6 d\u00edgitos)",
    "Indica UF de resid\u00eancia diferente da UF do estabelecimento",
    "Indica UF de resid\u00eancia diferente da UF do estabelecimento",
    # internacao
    "Procedimento principal realizado na AIH",
    "Data de interna\u00e7\u00e3o (aaaammdd)",
    "Data de sa\u00edda (aaaammdd)",
    "CID principal (CID-10)",
    "CID secund\u00e1rio (CID-10)",
    # ato
    "Procedimento do ato profissional",
    "Quantidade de atos profissionais",
    "Quantidade de procedimentos realizados",
    "Quantidade de pontos",
    "Nota fiscal da \u00f3rtese/pr\u00f3tese; nos demais atos, data do ato",
    "Complexidade do ato profissional",
    "Servi\u00e7o/classifica\u00e7\u00e3o",
    "Zerado",
    "Zerado",
    "Zerado",
    # profissional
    "CNES, CPF ou CNPJ do prestador do ato",
    "CBO do profissional que realizou o ato",
    "Documento do profissional (CNS, 15 d\u00edgitos)",
    "Documento da pessoa jur\u00eddica (CNPJ, 14 d\u00edgitos)",
    # financeiro
    "Valor do ato profissional",
    "Tipo de valor (1=SP, 2=SH)",
    "Tipo de financiamento do ato",
    "Tipo + subtipo de financiamento FAEC do ato"
  ),
  type = c(
    # identificacao
    rep("character", 6),
    # estabelecimento
    rep("character", 4),
    # paciente
    rep("character", 3),
    # internacao
    "character",
    "date_ymd",
    "date_ymd",
    "character",
    "character",
    # ato
    "character",
    "integer",
    "integer",
    "integer",
    rep("character", 6),
    # profissional
    rep("character", 4),
    # financeiro
    "double",
    rep("character", 3)
  ),
  section = c(
    rep("identificacao", 6),
    rep("estabelecimento", 4),
    rep("paciente", 3),
    rep("internacao", 5),
    rep("ato", 10),
    rep("profissional", 4),
    rep("financeiro", 4)
  )
)

#' Columns only the RJ (rejected AIH) file has
#'
#' Measured on RJAC2501 and RJSP2501: the RJ file has the RD layout without
#' AUD_JUST, SIS_JUST, VAL_*_FED/GES, VAL_UCI, MARCA_UCI, DIAGSEC1-9 and
#' TPDISEC1-9, plus these three columns. DATASUS publishes no code table for
#' them.
#' @noRd
sih_rj_extra_metadata <- tibble::tibble(
  variable = c("ST_SITUAC", "ST_BLOQ", "ST_MOT_BLO"),
  description = c(
    "Situa\u00e7\u00e3o da AIH (c\u00f3digo sem tabela publicada pelo DATASUS)",
    "Bloqueio da AIH (c\u00f3digo sem tabela publicada pelo DATASUS)",
    "Motivo do bloqueio (c\u00f3digo sem tabela publicada pelo DATASUS)"
  ),
  type = rep("character", 3),
  section = rep("rejeicao", 3)
)

#' SIH-SP dictionary (codes the technical note defines)
#' @noRd
sih_sp_dictionary_data <- tibble::tibble(
  variable = c("IN_TP_VAL", "IN_TP_VAL", "SP_U_AIH", "SP_U_AIH"),
  description = c(
    "Tipo de valor",
    "Tipo de valor",
    "Indicador \u00fanico da AIH",
    "Indicador \u00fanico da AIH"
  ),
  code = c("1", "2", "1", "0"),
  label = c(
    "Servi\u00e7os profissionais (SP)",
    "Servi\u00e7os hospitalares (SH)",
    "Linha que conta a AIH",
    "Demais linhas da mesma AIH"
  )
)
