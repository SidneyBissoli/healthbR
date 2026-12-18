# data-raw/sia-dictionaries.R
#
# Regenerates R/sia_dictionary_data.R (sia_dictionary()) and
# R/sia_variables_data.R (sia_variables()).
#
# Labels: the TabWin package the Ministry of Health publishes for SIA,
#   ftp://ftp.datasus.gov.br/dissemin/publicos/SIASUS/200801_/Auxiliar/TAB_SIA.zip
# whose .def files say which code table (.cnv or .dbf) labels each column.
# Columns: data-raw/sia-variables.txt, the columns of the files on the FTP
# (2008-01 to 2026-09) described with the technical note of 2019-07 (in the
# same zip), corrected where the files disagree with it.
#
# The PA files from 1994-07 to 2007-12 have their own packages in the same
# folder, one per period (TAB_SIA_199407-199910.zip, TAB_SIA_199911-200307.zip
# and TAB_SIA_200308-200712.zip).
#
# Run from the package root, with a folder that has the four zips to avoid the
# download:
#   Rscript data-raw/sia-dictionaries.R [folder]
#
# History: the hand-written 0.4.0 dictionary swapped race codes 03 and 04,
# gave sex codes that are not in the files and wrong financing labels, and
# the variable list described 4 columns that do not exist.

args <- commandArgs(TRUE)
unpack <- function(name) {
  zip <- file.path(if (length(args)) args[1] else tempdir(), name)
  if (!file.exists(zip)) {
    curl::curl_download(
      paste0(
        "ftp://ftp.datasus.gov.br/dissemin/publicos/SIASUS/200801_/Auxiliar/",
        name
      ),
      zip,
      handle = curl::new_handle(ftp_use_epsv = FALSE)
    )
  }
  dir <- tempfile("tab_sia")
  utils::unzip(zip, exdir = dir)
  list.files(dir, recursive = TRUE, full.names = TRUE)
}
# files of the TabWin package in use, replaced by the older ones further down
files <- unpack("TAB_SIA.zip")

find_table <- function(name) {
  path <- files[tolower(basename(files)) == name]
  stopifnot(length(path) >= 1)
  path[1]
}

squish <- function(x) trimws(gsub("[[:space:]]+", " ", x))

# a .cnv line is: order, label (fixed width), codes. Codes never contain a
# space, but a 50-character label may touch them, so split at the column
# where the codes start, which is the same on every line of a file
read_cnv <- function(name) {
  con <- file(find_table(name), encoding = "ISO-8859-1")
  on.exit(close(con))
  lines <- readLines(con, warn = FALSE)
  lines <- lines[!startsWith(lines, ";") & nzchar(trimws(lines))][-1]
  # (some lists have spaces around their commas: "01,1 , 1")
  last <- regexpr(
    "[^[:space:],]+([[:space:]]*,[[:space:]]*[^[:space:],]+)*,*$",
    trimws(lines, "right")
  )
  start <- as.integer(names(which.max(table(last))))
  codes <- strsplit(trimws(substring(lines, start)), ",")
  # group and order take the first 9 columns: a pattern would also take the
  # number of a label like "1 A 2 ANOS"
  stopifnot(grepl("^[[:space:]0-9]*$", substring(lines, 1, 9)))
  label <- squish(substring(lines, 10, start - 1))
  out <- data.frame(
    code = trimws(unlist(codes)),
    label = rep(label, lengths(codes))
  )
  # ranges ("0-9", "-99") are the TabWin catch-all, not codes
  out[nzchar(out$code) & !grepl("-", out$code), ]
}

read_dbf <- function(name) {
  x <- foreign::read.dbf(find_table(name), as.is = TRUE)
  x[] <- lapply(x, iconv, from = "ISO-8859-1", to = "UTF-8")
  data.frame(code = trimws(x[[1]]), label = squish(x[[2]]))
}

codes <- function(labels) {
  data.frame(code = names(labels), label = unname(labels))
}

# short tables keep sentence case, checked against the official codes
relabel <- function(table, labels) {
  stopifnot(setequal(table$code, names(labels)))
  codes(labels)
}
drop <- function(table, pattern) table[!grepl(pattern, table$label), ]

apac <- "AD AM AN AQ AR AB ACF ATD AMP"
apac_all <- paste(apac, "ABO")
raas <- "SAD PS"
bi_raas <- paste("BI", raas)

rows <- list()
add <- function(types, variable, description, table) {
  stopifnot(nrow(table) > 0)
  table <- table[!duplicated(table), ]
  rows[[length(rows) + 1]] <<- data.frame(
    types = types,
    variable = variable,
    description = description,
    table
  )
}

# the same field has one name in PA, another in APAC and another in BI/RAAS
add_fields <- function(description, table, ...) {
  where <- list(...)
  for (variable in names(where)) {
    add(where[[variable]], variable, description, table)
  }
}

sim_nao <- c("S" = "Sim", "N" = "Não")
um_zero <- c("1" = "Sim", "0" = "Não")
pos_neg <- c("P" = "Positivo", "N" = "Negativo")

# facility and management -----------------------------------------------------
add_fields(
  "Tipo de gestão em que o estado ou município está habilitado",
  relabel(
    read_cnv("tp_gestao.cnv"),
    c(
      MN = "Município pleno NOAS",
      EP = "Estado pleno",
      EC = "Estado convencional",
      PA = "Município pleno da atenção básica NOAS",
      PB = "Município pleno da atenção básica NOB 96",
      PG = "Pacto de gestão",
      MP = "Município pleno NOB"
    )
  ),
  PA_CONDIC = "PA",
  AP_CONDIC = apac_all,
  CONDIC = bi_raas
)
estab <- read_cnv("tp_estab.cnv")
# cut in the official table ("ORIO DE SAUDE PUBLICA")
estab$label[estab$code == "80"] <- "LABORATORIO DE SAUDE PUBLICA"
add_fields(
  "Tipo de estabelecimento",
  estab,
  PA_TPUPS = "PA",
  AP_TPUPS = apac_all,
  TPUPS = bi_raas
)
add_fields(
  "Tipo de prestador (preenchido até 2015; depois, 00)",
  rbind(read_cnv("tipopres.cnv"), codes(c("00" = "NÃO INFORMADO"))),
  PA_TIPPRE = "PA",
  AP_TIPPRE = apac,
  AP_TPPRE = "ABO",
  TIPPRE = "BI PS"
)
add_fields(
  "Estabelecimento mantido ou individual",
  relabel(read_cnv("mant_ind.cnv"), c(M = "Mantido", I = "Individual")),
  PA_MN_IND = "PA",
  AP_MN_IND = apac_all,
  MN_IND = bi_raas
)
add("PA", "PA_REGCT", "Regra contratual", read_cnv("regra_c.cnv"))
natjur <- read_cnv("natjur.cnv")
natjur$label <- trimws(sub(
  "^(\\(exc\\) )?[0-9]{3}-[0-9] (- )?|^4000 ",
  "",
  natjur$label
))
add_fields(
  "Natureza jurídica",
  natjur,
  PA_NAT_JUR = "PA",
  AP_NATJUR = apac_all,
  NAT_JUR = bi_raas
)

# procedure and production ---------------------------------------------------
add_fields(
  "Tipo de financiamento",
  relabel(
    read_cnv("financ.cnv"),
    c(
      "01" = "Atenção Básica (PAB)",
      "02" = "Assistência Farmacêutica",
      "04" = "Fundo de Ações Estratégicas e Compensações (FAEC)",
      "05" = "Incentivo - MAC",
      "06" = "Média e Alta Complexidade (MAC)",
      "07" = "Vigilância em Saúde",
      "08" = "Gestão em Saúde"
    )
  ),
  PA_TPFIN = "PA",
  TPFIN = "BI"
)
finan <- read_cnv("tp_finan.cnv")
add(
  "PA",
  "PA_SUBFIN",
  "Subtipo de financiamento (código = PA_TPFIN + PA_SUBFIN)",
  finan
)
add(
  "BI",
  "SUBFIN",
  "Subtipo de financiamento (código = TPFIN + SUBFIN)",
  finan
)
add_fields(
  "Complexidade do procedimento",
  relabel(
    read_cnv("complex.cnv"),
    c(
      "0" = "Não se aplica",
      "1" = "Atenção básica",
      "2" = "Média complexidade",
      "3" = "Alta complexidade"
    )
  ),
  PA_NIVCPL = "PA",
  COMPLEX = "BI"
)
add(
  "PA",
  "PA_DOCORIG",
  "Instrumento de registro",
  relabel(
    drop(read_cnv("docorig.cnv"), "^APAC$"),
    c(
      C = "BPA-C (consolidado)",
      I = "BPA-I (individualizado)",
      P = "APAC - procedimento principal",
      S = "APAC - procedimento secundário",
      A = "RAAS - atenção domiciliar",
      B = "RAAS - psicossocial"
    )
  )
)
add(
  "PA",
  "PA_INDICA",
  "Situação da produção",
  relabel(
    read_cnv("indica.cnv"),
    c(
      "0" = "Não aprovada",
      "5" = "Aprovada totalmente",
      "6" = "Aprovada parcialmente"
    )
  )
)
# group headers repeat the codes of their items, marked with ".."
ocor <- read_cnv("codoco.cnv")
ocor <- ocor[startsWith(ocor$label, "..") | ocor$code == "11", ]
ocor$label <- sub("^\\.\\.", "", ocor$label)
add(
  "PA",
  "PA_CODOCO",
  "Ocorrência na aprovação (código = PA_CODOCO + PA_FLQT)",
  ocor
)
fonte <- read_cnv("fonterem.cnv")
add(
  "PA",
  "PA_FNTORC",
  "Fonte orçamentária (desde 2025)",
  fonte[nchar(fonte$code) == 2, ]
)

# care and exit ---------------------------------------------------------------
add_fields(
  "Caráter do atendimento",
  relabel(
    drop(read_cnv("carat_at.cnv"), "INVALIDO"),
    c(
      "01" = "Eletivo",
      "02" = "Urgência",
      "03" = "Acidente no local de trabalho ou a serviço da empresa",
      "04" = "Acidente no trajeto para o trabalho",
      "05" = "Outros tipos de acidente de trânsito",
      "06" = "Outras lesões e envenenamentos por agentes físicos ou químicos",
      "99" = "Informação inexistente (BPA-C)",
      "00" = "Não informado"
    )
  ),
  PA_CATEND = "PA",
  AP_CATEND = apac_all,
  CATEND = bi_raas
)
add_fields(
  "Motivo de saída ou permanência",
  relabel(
    read_cnv("motsaipe.cnv"),
    c(
      "11" = "Alta curado",
      "12" = "Alta melhorado",
      "13" = "Alta da puérpera e permanência do recém-nascido",
      "14" = "Alta a pedido",
      "15" = "Alta com previsão de retorno para acompanhamento",
      "16" = "Alta por evasão",
      "17" = "Alta da puérpera e do recém-nascido",
      "18" = "Alta por outros motivos",
      "21" = "Permanência por características próprias da doença",
      "22" = "Permanência por intercorrência",
      "23" = "Permanência por impossibilidade sociofamiliar",
      "24" = "Permanência por processo de doação de órgãos, doador vivo",
      "25" = "Permanência por processo de doação de órgãos, doador morto",
      "26" = "Permanência por mudança de procedimento",
      "27" = "Permanência por reoperação",
      "28" = "Permanência por outros motivos",
      "31" = "Transferido para outro estabelecimento",
      "41" = "Óbito com declaração fornecida pelo médico assistente",
      "42" = "Óbito com declaração fornecida pelo IML",
      "43" = "Óbito com declaração fornecida pelo SVO",
      "51" = "Encerramento administrativo",
      "00" = "Sem motivo de saída (BPA-C/BPA-I)"
    )
  ),
  PA_MOTSAI = "PA",
  AP_MOTSAI = apac_all,
  MOT_COB = raas
)
exits <- list(
  c("OBITO", "Óbito", "obito.cnv"),
  c("ENCERR", "Encerramento", "encerram.cnv"),
  c("PERMAN", "Permanência", "permanen.cnv"),
  c("ALTA", "Alta", "alta.cnv"),
  c("TRANSF", "Transferência", "transfer.cnv")
)
for (x in exits) {
  table <- relabel(read_cnv(x[3]), um_zero)
  add("PA", paste0("PA_", x[1]), x[2], table)
  add(apac_all, paste0("AP_", x[1]), x[2], table)
}

# patient ---------------------------------------------------------------------
add_fields(
  "Sexo do paciente",
  relabel(
    read_cnv("sexo.cnv"),
    c(M = "Masculino", F = "Feminino", "0" = "Não exigido")
  ),
  PA_SEXO = "PA",
  AP_SEXO = apac_all,
  SEXOPAC = bi_raas
)
add_fields(
  "Raça/cor do paciente",
  relabel(
    drop(read_cnv("raca_cor.cnv"), "INDEVIDO"),
    c(
      "01" = "Branca",
      "02" = "Preta",
      "03" = "Parda",
      "04" = "Amarela",
      "05" = "Indígena",
      "99" = "Sem informação",
      "00" = "Não exigido"
    )
  ),
  PA_RACACOR = "PA",
  AP_RACACOR = apac_all,
  RACACOR = bi_raas
)
add(
  "PA",
  "PA_FLIDADE",
  "Compatibilidade da idade com a faixa do procedimento no SIGTAP",
  relabel(
    read_cnv("fl_idade.cnv"),
    c(
      "0" = "Idade não exigida",
      "1" = "Idade compatível com o SIGTAP",
      "2" = "Idade fora da faixa do SIGTAP",
      "3" = "Idade inexistente",
      "4" = "Idade em branco"
    )
  )
)
# first digit of the codes of idadedet.cnv
add_fields(
  "Unidade da idade",
  codes(c(
    "2" = "Dias",
    "3" = "Meses",
    "4" = "Anos",
    "5" = "Anos acima de 100 (some 100)"
  )),
  AP_COIDADE = apac_all,
  TPIDADEPAC = bi_raas
)
# idadedet.cnv lists 999 as invalid: unit 9 with age 99
add(bi_raas, "TPIDADEPAC", "Unidade da idade", codes(c("9" = "Idade inválida")))
ethnic <- read_cnv("etnia.cnv")
# soft hyphens left from the hyphenation of the source
ethnic$label <- gsub("\u00ad", "", ethnic$label)
add_fields(
  "Etnia do paciente indígena",
  ethnic,
  PA_ETNIA = "PA",
  AP_ETNIA = apac_all,
  ETNIA = bi_raas
)
invasao <- relabel(read_cnv("invasao.cnv"), um_zero)
add(
  "PA",
  "PA_UFDIF",
  "Paciente reside em UF diferente da do estabelecimento",
  # not in the table: in the files it is always the BPA-C rows
  rbind(invasao, codes(c("9" = "Não identificado (BPA-C)")))
)
add_fields(
  "Paciente reside em UF diferente da do estabelecimento",
  invasao,
  AP_UFDIF = apac_all,
  UFDIF = "BI"
)

# APAC --------------------------------------------------------------------
add(
  apac_all,
  "AP_TPAPAC",
  "Tipo de APAC",
  relabel(
    read_cnv("tp_apac.cnv"),
    c("1" = "Inicial", "2" = "Continuidade", "3" = "Única")
  )
)
add(
  "AM",
  "AM_TRANSPL",
  "Paciente transplantado",
  relabel(read_cnv("transpl.cnv"), sim_nao)
)
add(
  "AM",
  "AM_GESTANT",
  "Paciente gestante",
  relabel(read_cnv("gestante.cnv"), sim_nao)
)
add(
  "AN",
  "AN_ACEVAS",
  "Acesso vascular",
  relabel(read_cnv("aces_vasc.cnv"), sim_nao)
)
add(
  "AN",
  "AN_ULSOAB",
  "Ultrassonografia abdominal",
  relabel(read_cnv("ultra_ab.cnv"), sim_nao)
)
add(
  "AN",
  "AN_CNCDO",
  "Inscrito na CNCDO",
  relabel(read_cnv("cncdo.cnv"), sim_nao)
)
add_fields(
  "HBsAg",
  relabel(read_cnv("hbsag.cnv"), pos_neg),
  AN_HBSAG = "AN",
  ATD_HBSAG = "ATD",
  AMP_HBSAG = "AMP"
)
add_fields(
  "Anticorpos de HCV",
  relabel(read_cnv("hcv.cnv"), pos_neg),
  AN_HCV = "AN",
  ATD_HCV = "ATD",
  AMP_HCV = "AMP"
)
add_fields(
  "Anticorpos de HIV",
  relabel(read_cnv("hiv.cnv"), pos_neg),
  AN_HIV = "AN",
  ATD_HIV = "ATD",
  AMP_HIV = "AMP"
)
add_fields(
  "Linfonodos regionais invadidos",
  relabel(read_cnv("linf_inv.cnv"), c(sim_nao, "3" = "Não avaliáveis")),
  AQ_LINFIN = "AQ",
  AR_LINFIN = "AR"
)
add_fields(
  "Estádio (UICC)",
  relabel(
    read_cnv("estadio.cnv"),
    stats::setNames(paste("Estádio", 0:4), 0:4)
  ),
  AQ_ESTADI = "AQ",
  AR_ESTADI = "AR"
)
add_fields(
  "Grau histopatológico",
  relabel(
    read_cnv("grau_his.cnv"),
    c(
      GX = "Não pode ser avaliado",
      G1 = "Bem diferenciado",
      G2 = "Moderadamente diferenciado",
      G3 = "Pouco diferenciado",
      G4 = "Indiferenciado"
    )
  ),
  AQ_GRAHIS = "AQ",
  AR_GRAHIS = "AR"
)
add_fields(
  "Tratamento anterior",
  relabel(read_cnv("tra_ante.cnv"), sim_nao),
  AQ_TRANTE = "AQ",
  AR_TRANTE = "AR"
)
add_fields(
  "Continuidade do tratamento",
  relabel(read_cnv("cont_trat.cnv"), sim_nao),
  AQ_CONTTR = "AQ",
  AR_CONTTR = "AR"
)
# the ten columns share the table: one row per code, expanded on reading
add(
  "AQ",
  paste(sprintf("AQ_MED%02d", 1:10), collapse = " "),
  "Medicamento do esquema quimioterápico (desde 2021)",
  read_cnv("med_onc.cnv")
)
add(
  "AR",
  "AR_FINALI",
  "Finalidade do tratamento",
  relabel(
    read_cnv("finalid.cnv"),
    c(
      "1" = "Radical",
      "2" = "Adjuvante",
      "3" = "Antiálgica",
      "4" = "Paliativa",
      "5" = "Prévia",
      "6" = "Anti-hemorrágica"
    )
  )
)
# coded 1/0 in the TabWin table and S/N in the technical note and the files
fistula <- c(
  ACF_DUPLEX = "Duplex prévio",
  ACF_USOCAT = "Uso de cateter venoso",
  ACF_PREFAV = "FAV prévia",
  ACF_FLEBIT = "Flebites",
  ACF_HEMATO = "Hematomas",
  ACF_VEIAVI = "Veia visível",
  ACF_PULSO = "Presença de pulso"
)
for (x in names(fistula)) {
  add("ACF", x, fistula[[x]], codes(sim_nao))
}
sim_nao_ign <- c(sim_nao, "I" = "Ignorado")
dialysis <- list(
  list(
    "ATD_CARACT",
    "Característica do tratamento",
    c(
      "1" = "Caso novo",
      "2" = "Continuidade de tratamento",
      "3" = "Paciente em trânsito",
      "4" = "Transferência de estabelecimento"
    )
  ),
  list(
    "ATD_ACEVAS",
    "Acesso vascular",
    c(
      "1" = "FAV",
      "2" = "Cateter de curta permanência",
      "3" = "Cateter de longa permanência"
    )
  ),
  list(
    "ATD_MAISNE",
    "Acompanhamento com nefrologista há mais de um ano",
    c(sim_nao_ign, "0" = "Não preenchido")
  ),
  list(
    "ATD_SITINI",
    "Situação inicial do paciente",
    c(
      "A" = "Ambulatorial",
      "H" = "Hospital",
      "I" = "Ignorado",
      "0" = "Não preenchido"
    )
  ),
  list(
    "ATD_SITTRA",
    "Situação para transplante",
    c(
      "1" = "Apto",
      "2" = "Inapto",
      "3" = "Recusa",
      "4" = "Não se aplica (caso novo, com menos de 90 dias de tratamento)"
    )
  ),
  list(
    "ATD_SEAPTO",
    "Se apto a transplante, situação",
    c(
      "1" = "Inscrito na CNCDO",
      "2" = "Em processo de avaliação no centro transplantador",
      "3" = "Sem encaminhamento",
      "4" = "Aguardando agendamento de consulta no centro transplantador",
      "0" = "Não preenchido"
    )
  ),
  list(
    "ATD_INTERC",
    "Internação por intercorrência clínica no mês",
    sim_nao_ign
  ),
  list(
    "ATD_SEPERI",
    "Peritonite no mês, se em diálise peritoneal",
    sim_nao_ign
  )
)
for (x in dialysis) {
  table <- read_cnv(paste0(tolower(x[[1]]), ".cnv"))
  add("ATD", x[[1]], x[[2]], relabel(table, x[[3]]))
}
# the AMP files have no TabWin definition: codes of the DATASUS layout (see
# R/sia_layout.R)
add(
  "AMP",
  "AMP_CARACT",
  "Característica do tratamento",
  codes(dialysis[[1]][[3]])
)
kidney <- list(
  AMP_ENCFAV = list("Encaminhado para fístula arteriovenosa", sim_nao),
  AMP_ENCCAT = list("Encaminhado para implante de cateter", sim_nao),
  AMP_SITVAC = list(
    "Situação vacinal",
    c("R" = "Regular", "N" = "Não regular")
  ),
  AMP_ANTHBS = list("Anti-HBs", c("R" = "Reativo", "N" = "Não reativo")),
  AMP_INFLUE = list("Vacina contra influenza", sim_nao_ign),
  AMP_DIFTET = list("Vacina dupla adulto (difteria e tétano)", sim_nao_ign),
  AMP_PNEUMO = list("Vacina pneumocócica", sim_nao_ign),
  AMP_IECA = list("Uso de inibidor da ECA", sim_nao_ign),
  AMP_BRA = list("Uso de bloqueador do receptor de angiotensina", sim_nao_ign)
)
for (x in names(kidney)) {
  add("AMP", x, kidney[[x]][[1]], codes(kidney[[x]][[2]]))
}
add("AB ABO", "AP_COMORB", "Tem comorbidade", codes(sim_nao))
bariatric <- c(
  AP_MEDICAM = "Uso de medicamento",
  AP_POLIVIT = "Uso de polivitamínico",
  AP_ATV_FIS = "Pratica atividade física",
  AP_REG_PES = "Reganho de peso",
  AP_ADESAO = "Adesão à alimentação saudável"
)
for (x in names(bariatric)) {
  add("AB ABO", x, bariatric[[x]], relabel(read_cnv("simnao2.cnv"), um_zero))
}

# RAAS --------------------------------------------------------------------
add(
  raas,
  "COB_ESF",
  "Cobertura da Estratégia Saúde da Família",
  relabel(read_cnv("cobertura.cnv"), sim_nao)
)
add(
  "SAD",
  "ORIGEM_PAC",
  "Origem do paciente",
  relabel(
    read_cnv("origem.cnv"),
    c(
      "01" = "Serviço de urgência",
      "02" = "Atenção básica",
      "03" = "Internação hospitalar",
      "04" = "Centro oncológico",
      "05" = "Outros"
    )
  )
)
add(
  "PS",
  "ORIGEM_PAC",
  "Origem do paciente",
  relabel(
    read_cnv("orig_psi.cnv"),
    c(
      "01" = "Demanda espontânea",
      "02" = "Atenção básica",
      "03" = "Serviço de urgência",
      "04" = "Outro CAPS",
      "05" = "Hospital-dia",
      "06" = "Hospital psiquiátrico"
    )
  )
)
add(
  "SAD",
  "DESTINOPAC",
  "Destino do paciente",
  relabel(
    read_cnv("destino.cnv"),
    c(
      "00" = "Permanência",
      "01" = "Alta clínica",
      "02" = "Encaminhamento para AD1",
      "03" = "Alta administrativa",
      "04" = "Admissão na urgência",
      "05" = "Internação hospitalar",
      "06" = "Óbito"
    )
  )
)
add(
  "PS",
  "DESTINOPAC",
  "Destino do paciente",
  relabel(
    read_cnv("dest_psi.cnv"),
    c(
      "00" = "Permanência",
      "01" = "Continuidade do acompanhamento em outro CAPS",
      "02" = "Continuidade do acompanhamento na atenção básica",
      "03" = "Alta",
      "04" = "Óbito",
      "05" = "Ignorado",
      "06" = "Ignorado"
    )
  )
)
services <- read_dbf("s_classen.dbf")
services <- services[substr(services$code, 1, 3) %in% c("113", "115", "126"), ]
services$label <- sub(
  "^[0-9]{3} (.*) / [0-9]{3} (.*)$",
  "\\1 / \\2",
  services$label
)
add(
  raas,
  "PA_CLASS_S",
  "Classificação do serviço (código = PA_SRV + PA_CLASS_S)",
  services
)
add("SAD", "PA_TP_EQP", "Tipo de equipe", read_dbf("equipe.dbf"))
add(
  "PS",
  "SIT_RUA",
  "Paciente em situação de rua",
  relabel(read_cnv("sit_rua.cnv"), sim_nao)
)
# the official codes are positional ("A O"); the files have no inner space
add(
  "PS",
  "TP_DROGA",
  "Tipo de droga",
  codes(c(
    A = "Álcool",
    AC = "Álcool e crack",
    AO = "Álcool e outras drogas",
    ACO = "Álcool, crack e outras drogas",
    C = "Crack",
    CO = "Crack e outras drogas",
    O = "Outras drogas"
  ))
)
add(
  "PS",
  "LOC_REALIZ",
  "Local de realização",
  relabel(read_cnv("loc_realiz.cnv"), c(C = "CAPS", T = "Território"))
)

# PA until 2007 --------------------------------------------------------------
# the tables are the same in the three packages, except the ones read twice
old_packages <- lapply(
  c(
    "TAB_SIA_199407-199910.zip",
    "TAB_SIA_199911-200307.zip",
    "TAB_SIA_200308-200712.zip"
  ),
  unpack
)
in_package <- function(i, name) {
  files <<- old_packages[[i]]
  read_cnv(name)
}
for (name in c("tipopres.cnv", "ativprof.cnv", "tipatend.cnv")) {
  stopifnot(
    identical(in_package(1, name), in_package(2, name)),
    identical(in_package(2, name), in_package(3, name))
  )
}
old <- "PA_1994"
add(
  old,
  "PA_CONDIC",
  "Tipo de gestão do estado ou município",
  relabel(
    in_package(3, "tpgestao.cnv"),
    c(
      PB = "Município, piso da atenção básica",
      PA = "Município, piso da atenção básica ampliado",
      MP = "Município, gestão plena do sistema (NOB)",
      MN = "Município, gestão plena do sistema (NOAS)",
      MS = "Município, gestão semiplena",
      EC = "Estado, gestão convencional",
      EP = "Estado, gestão plena",
      EA = "Estado, gestão avançada (NOB)",
      EN = "Estado, gestão avançada (NOAS)",
      PG = "Pacto de gestão municipal"
    )
  )
)
add(
  old,
  "PA_DOCORIG",
  "Instrumento de registro",
  relabel(
    in_package(3, "docorig.cnv"),
    c(
      B = "BPA",
      C = "BPA-C (consolidado)",
      I = "BPA-I (individualizado)",
      A = "APAC"
    )
  )
)
# no table in the old packages: same codes as in 2008, checked against the
# quantities (0 has none approved, 5 all of them, 6 a part)
add(
  old,
  "PA_INDICA",
  "Situação da produção",
  codes(c(
    "0" = "Não aprovada",
    "5" = "Aprovada totalmente",
    "6" = "Aprovada parcialmente"
  ))
)
# the digit is the first one of the codes since 2008 (codoco.cnv), which have
# the reason in a second character. Checked against the quantities and
# PA_INDICA in 51 million rows
add(
  old,
  "PA_CODOCO",
  "Ocorrência na aprovação (rótulos da tabela usada desde 2008)",
  codes(c(
    S01 = "Aprovada totalmente, ou sem quantidade produzida",
    S02 = "Aprovada em parte: ultrapassou o teto físico",
    S03 = "Aprovada em parte: ultrapassou o teto financeiro",
    S04 = "Não aprovada: sem orçamento, sem valor unitário ou teto físico",
    S05 = "Não aprovada: ultrapassou o teto financeiro"
  ))
)
add(
  old,
  "PA_TIPPRE",
  "Tipo de prestador (01 a 19 até 2002; 20 a 80 depois)",
  rbind(
    in_package(3, "tipopres.cnv"),
    codes(c("00" = "TIPO DE PRESTADOR NAO ESPECIFICADO"))
  )
)
strip_code <- function(table) {
  table$label <- sub("^[0-9]+ ?- ?", "", table$label)
  table
}
add(
  old,
  "PA_CODESP",
  "Atividade profissional",
  strip_code(in_package(3, "ativprof.cnv"))
)
add(
  old,
  "PA_TIPPRO",
  "Tipo de atendimento",
  relabel(
    rbind(in_package(3, "tipatend.cnv"), codes(c("00" = ""))),
    c(
      "00" = "Não exigido",
      "01" = "Urgência ou emergência (consulta ou procedimento)",
      "02" = "Primeira consulta",
      "03" = "Consulta subsequente",
      "04" = "Urgência ou emergência com referência para outra unidade",
      "05" = "Consulta com referência para outra unidade",
      "06" = "Vacinação de rotina",
      "07" = "Vacinação de bloqueio (surto)",
      "08" = "Vacinação de campanha",
      "09" = "Primeira consulta anual com referência para outra unidade",
      "10" = "Consulta subsequente anual com referência para outra unidade"
    )
  )
)
# code 18 changed: first grade pupils until 1999-10, hemophilia after it
groups_94 <- in_package(1, "grupo_at.cnv")
groups_99 <- strip_code(in_package(2, "grup1199.cnv"))
groups_94$label[groups_94$code == "18"] <- paste(
  groups_94$label[groups_94$code == "18"],
  "(ate 1999-10);",
  groups_99$label[groups_99$code == "18"],
  "(desde 1999-11)"
)
pregnant <- groups_94$code %in% c("01", "27", "28", "29")
groups_94 <- rbind(
  groups_94[!pregnant | groups_94$code == "01", ],
  groups_99[groups_99$code %in% c("00", "27", "28", "29"), ]
)
add(old, "PA_TIPATE", "Grupo de atendimento", groups_94)
ages <- in_package(3, "fxetaria.cnv")
# letter O for the number in the source
ages$label <- sub("^O A 1 ANO", "0 A 1 ANO", ages$label)
add(old, "PA_FXETAR", "Faixa etária", ages)
hierarchy <- in_package(3, "niv_hier.cnv")
hierarchy$label <- sub(
  "^NIVEL DE HIERARQUIA DA UPS = ",
  "Nível ",
  hierarchy$label
)
hierarchy$label[hierarchy$code == "00"] <- "Unidade sem orçamento"
add(old, "PA_NH", "Nível de hierarquia do estabelecimento", hierarchy)
# the codes have no other public table. The later package has the last wording
procedures <- rbind(
  in_package(1, "procsia.cnv"),
  in_package(3, "proc1199.cnv"),
  in_package(2, "proc1199.cnv")
)
# one line of procsia.cnv has its code twice, with spaces between them
procedures$code <- sub("^.*[[:space:]]", "", procedures$code)
stopifnot(grepl("^([0-9]{3}|[0-9]{7})$", procedures$code))
add(
  old,
  "PA_CODPRO",
  "Procedimento (3 dígitos até 1999-10, 7 dígitos desde 1999-11)",
  strip_code(procedures[!duplicated(procedures$code), ])
)

dict <- do.call(rbind, rows)
key <- paste(dict$types, dict$variable, dict$code)
for (k in unique(key[duplicated(key)])) {
  message("repeated: ", k, " = ", paste(dict$label[key == k], collapse = " | "))
}
dict <- dict[!duplicated(key), ]

# variables -----------------------------------------------------------------
lines <- readLines("data-raw/sia-variables.txt", encoding = "UTF-8")
lines <- lines[nzchar(lines) & !startsWith(lines, "#")]
head <- startsWith(lines, "[")
types <- gsub("[][]", "", lines[head])[cumsum(head)][!head]
types <- sub("APAC", apac, types)
fields <- strsplit(lines[!head], " | ", fixed = TRUE)
stopifnot(lengths(fields) == 4)
fields <- as.data.frame(do.call(rbind, fields))
names(fields) <- c("variable", "description", "type", "section")
vars <- cbind(types = types, fields)

# every labeled column must be a column of its file types
for (i in seq_len(nrow(dict))) {
  for (v in strsplit(dict$variable[i], " ")[[1]]) {
    has <- unlist(strsplit(vars$types[vars$variable == v], " "))
    stopifnot(strsplit(dict$types[i], " ")[[1]] %in% has)
  }
}

# write -----------------------------------------------------------------------
escape <- function(x) {
  vapply(
    x,
    function(s) {
      i <- utf8ToInt(enc2utf8(gsub("([\\\\\"])", "\\\\\\1", s)))
      ch <- vapply(i, intToUtf8, "")
      ch[i > 127] <- sprintf("\\u%04x", i[i > 127])
      paste0("\"", paste(ch, collapse = ""), "\"")
    },
    "",
    USE.NAMES = FALSE
  )
}

write_tribble <- function(x, path, object, doc) {
  cells <- do.call(paste, c(unname(lapply(x, escape)), sep = ", "))
  out <- c(
    "# generated by data-raw/sia-dictionaries.R -- do not edit by hand",
    "",
    paste("#'", doc),
    "#' @noRd",
    "# fmt: skip",
    paste0(object, " <- tibble::tribble("),
    paste0("  ", paste0("~", names(x), collapse = ", "), ","),
    paste0("  ", cells, c(rep(",", nrow(x) - 1), "")),
    ")"
  )
  writeLines(out, path)
  message("Wrote ", path, ": ", nrow(x), " rows")
}

write_tribble(
  dict,
  "R/sia_dictionary_data.R",
  "sia_dictionary_data",
  "SIA data dictionary: `types` and `variable` may list several values"
)
write_tribble(
  vars,
  "R/sia_variables_data.R",
  "sia_variables_metadata",
  "SIA variables: `types` lists the file types that carry the column"
)
