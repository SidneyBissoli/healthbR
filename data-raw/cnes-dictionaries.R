# data-raw/cnes-dictionaries.R
#
# Regenerates R/cnes_dictionary_data.R (cnes_dictionary()) from the TabWin
# package the Ministry of Health publishes for CNES:
#   ftp://ftp.datasus.gov.br/dissemin/publicos/CNES/200508_/Auxiliar/TAB_CNES.zip
# Its .def files say which code table (.cnv or .dbf) labels each column.
#
# Run from the package root:
#   Rscript data-raw/cnes-dictionaries.R [path/to/TAB_CNES.zip]
#
# History: the hand-written 0.3.0 dictionary mislabeled 6 of its 22 TP_UNID
# codes (e.g. "70" is CAPS, not a blood center) and described columns that do
# not exist in the files.

args <- commandArgs(TRUE)
zip <- if (length(args)) args[1] else tempfile(fileext = ".zip")
if (!length(args)) {
  curl::curl_download(
    "ftp://ftp.datasus.gov.br/dissemin/publicos/CNES/200508_/Auxiliar/TAB_CNES.zip",
    zip,
    handle = curl::new_handle(ftp_use_epsv = FALSE)
  )
}
dir <- tempfile("tab_cnes")
utils::unzip(zip, exdir = dir)
files <- list.files(dir, recursive = TRUE, full.names = TRUE)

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
  last <- regexpr("[^[:space:]]+$", trimws(lines, "right"))
  start <- as.integer(names(which.max(table(last))))
  codes <- strsplit(trimws(substring(lines, start)), ",")
  label <- squish(sub(
    "^([[:space:]]*[0-9]+){1,2}[[:space:]]+",
    "",
    substring(lines, 1, start - 1)
  ))
  out <- data.frame(
    code = trimws(unlist(codes)),
    label = rep(label, lengths(codes))
  )
  # ranges ("0-9", "-Z") are the TabWin catch-all, not codes
  out[nzchar(out$code) & !grepl("-", out$code), ]
}

read_dbf <- function(name) {
  x <- foreign::read.dbf(find_table(name), as.is = TRUE)
  x[] <- lapply(x, iconv, from = "ISO-8859-1", to = "UTF-8")
  out <- data.frame(code = trimws(x[[1]]), label = squish(x[[2]]))
  # some labels repeat the code in front of the text
  same <- startsWith(out$label, paste0(out$code, "-"))
  out$label[same] <- substring(out$label[same], nchar(out$code[same]) + 2)
  out[!out$label %in% c("-", ""), ]
}

all_types <- "all"
portaria <- "HB RC IN EE EF GM"
wide <- paste("ST DC EP", portaria)

rows <- list()
add <- function(types, variable, description, table) {
  table <- table[!duplicated(table), ]
  rows[[length(rows) + 1]] <<- data.frame(
    types = types,
    variable = variable,
    description = description,
    table
  )
}

# order prefix inside the label ("07-Empresa Privada", "1-Cirurgico")
no_prefix <- function(x, pattern = "^[0-9]+ ?[-=]") {
  x$label <- trimws(sub(pattern, "", x$label))
  x
}

# short tables keep sentence case, checked against the official codes
relabel <- function(table, labels) {
  stopifnot(setequal(table$code, names(labels)))
  data.frame(code = names(labels), label = unname(labels))
}

add(
  all_types,
  "TP_UNID",
  "Tipo de unidade/estabelecimento",
  relabel(
    read_cnv("tp_estab.cnv"),
    c(
      "01" = "Posto de saúde",
      "02" = "Centro de saúde/unidade básica",
      "04" = "Policlínica",
      "05" = "Hospital geral",
      "07" = "Hospital especializado",
      "09" = "Pronto socorro de hospital geral (antigo)",
      "12" = "Pronto socorro traumato-ortopédico (antigo)",
      "15" = "Unidade mista",
      "20" = "Pronto socorro geral",
      "21" = "Pronto socorro especializado",
      "22" = "Consultório isolado",
      "32" = "Unidade móvel fluvial",
      "36" = "Clínica/centro de especialidade",
      "39" = "Unidade de apoio diagnose e terapia (SADT isolado)",
      "40" = "Unidade móvel terrestre",
      "42" = "Unidade móvel de nível pré-hospitalar na área de urgência",
      "43" = "Farmácia",
      "45" = "Unidade de saúde da família",
      "50" = "Unidade de vigilância em saúde",
      "60" = "Cooperativa ou empresa de cessão de trabalhadores na saúde",
      "61" = "Centro de parto normal (isolado)",
      "62" = "Hospital/dia (isolado)",
      "63" = "Unidade autorizadora",
      "64" = "Central de regulação de serviços de saúde",
      "65" = "Unidade de vigilância epidemiológica (antigo)",
      "66" = "Unidade de vigilância sanitária (antigo)",
      "67" = "Laboratório central de saúde pública (LACEN)",
      "68" = "Central de gestão em saúde",
      "69" = "Centro de atenção hemoterápica e/ou hematológica",
      "70" = "Centro de atenção psicossocial (CAPS)",
      "71" = "Centro de apoio à saúde da família",
      "72" = "Unidade de atenção à saúde indígena",
      "73" = "Pronto atendimento",
      "74" = "Polo academia da saúde",
      "75" = "Telessaúde",
      "76" = "Central de regulação médica das urgências",
      "77" = "Serviço de atenção domiciliar isolado (home care)",
      "78" = "Unidade de atenção em regime residencial",
      "79" = "Oficina ortopédica",
      "80" = "Laboratório de saúde pública",
      "81" = "Central de regulação do acesso",
      "82" = "Central de notificação, captação e distribuição de órgãos estadual",
      "83" = "Polo de prevenção de doenças e agravos e promoção da saúde",
      "84" = "Central de abastecimento",
      "85" = "Centro de imunização"
    )
  )
)
add(
  all_types,
  "TPGESTAO",
  "Tipo de gestão",
  relabel(
    read_cnv("tpgestao.cnv"),
    c(
      M = "Municipal",
      E = "Estadual",
      D = "Dupla",
      S = "Sem gestão",
      Z = "Sem gestão"
    )
  )
)
add(
  all_types,
  "PF_PJ",
  "Pessoa física ou jurídica",
  relabel(
    read_cnv("tp_pfpj.cnv"),
    c("1" = "Pessoa física", "3" = "Pessoa jurídica")
  )
)
add(all_types, "NIV_DEP", "Nível de dependência", read_cnv("niveldep.cnv"))
add(
  all_types,
  "ESFERA_A",
  "Esfera administrativa (até 2015-10)",
  relabel(
    read_cnv("esferadm.cnv"),
    c(
      "01" = "Federal",
      "02" = "Estadual",
      "03" = "Municipal",
      "04" = "Privada"
    )
  )
)
add(
  all_types,
  "RETENCAO",
  "Retenção de tributos (até 2015-10)",
  read_cnv("retencao.cnv")
)
add(
  all_types,
  "ATIVIDAD",
  "Atividade de ensino/pesquisa",
  read_cnv("ativ_ens.cnv")
)
add(
  all_types,
  "NATUREZA",
  "Natureza da organização (até 2015-10)",
  no_prefix(read_cnv("natureza.cnv"))
)
add(all_types, "CLIENTEL", "Fluxo da clientela", read_cnv("flux_cli.cnv"))
add(
  all_types,
  "TURNO_AT",
  "Turno de atendimento",
  read_cnv("turnosat.cnv")
)
add(
  all_types,
  "NIV_HIER",
  "Nível de hierarquia (até 2015-10)",
  read_cnv("niv_hier.cnv")
)
natjur <- read_cnv("natjur.cnv")
add(
  all_types,
  "NAT_JUR",
  "Natureza jurídica",
  no_prefix(
    natjur,
    "^(\\(exc\\) )?[0-9]{3}-[0-9] (- )?|^4000 "
  )
)
add(
  wide,
  "VINC_SUS",
  "Vínculo com o SUS",
  relabel(
    read_cnv("vinc_sus.cnv"),
    c("0" = "Não", "1" = "Sim")
  )
)
add(
  wide,
  "TP_PREST",
  "Tipo de prestador (até 2015-10; depois, 99)",
  rbind(
    read_cnv("tipopres.cnv"),
    data.frame(code = "99", label = "TIPO DE PRESTADOR NÃO INFORMADO")
  )
)
add(
  "ST DC EP",
  "COD_IR",
  "Retenção de tributos da mantenedora (até 2015-10)",
  read_cnv("retenman.cnv")
)
add(
  paste("LT PF EQ SR EP", portaria),
  "TERCEIRO",
  "Estabelecimento é terceiro",
  relabel(
    read_cnv("terceiro.cnv"),
    c("1" = "Sim", "2" = "Não")
  )
)
add("ST", "ORGEXPED", "Órgão expedidor do alvará", read_cnv("orgexped.cnv"))
add(
  "ST",
  "AV_ACRED",
  "Avaliado pelo Manual de Acreditação Hospitalar",
  read_cnv("avaliado.cnv")
)
add(
  "ST",
  "CLASAVAL",
  "Classificação da acreditação hospitalar",
  no_prefix(read_cnv("clasaval.cnv"))
)
add("LT", "TP_LEITO", "Tipo de leito", no_prefix(read_cnv("tip1leit.cnv")))
add("LT", "CODLEITO", "Especialidade do leito", read_cnv("esp_leit.cnv"))
add("EQ", "TIPEQUIP", "Tipo de equipamento", {
  equip <- read_cnv("equipam2508.cnv")
  head <- equip[equip$code == "0000", ]
  data.frame(
    code = substr(head$label, 1, 2),
    label = sub("^[0-9]{2}-Tipo-", "", head$label)
  )
})
add(
  "EQ",
  "CODEQUIP",
  "Equipamento (código = TIPEQUIP + CODEQUIP)",
  no_prefix(equip[equip$code != "0000", ])
)
add(
  "EQ",
  "IND_SUS",
  "Equipamento disponível para o SUS",
  relabel(
    read_cnv("ind_sus.cnv"),
    c("0" = "Não", "1" = "Sim")
  )
)
add("PF", "CONSELHO", "Conselho profissional", read_dbf("cr_consel.dbf"))
# one-digit codes used in the first years
add(
  "PF",
  "VINCULAC",
  "Vínculo do profissional",
  rbind(
    read_dbf("vinculo.dbf"),
    read_cnv("vinculo.cnv")
  )
)
add("EP", "TIPO_EQP", "Tipo de equipe", read_dbf("equipe.dbf"))
add("EP", "TIPOSEGM", "Tipo de segmento", read_cnv("tiposegm.cnv"))
add("EP", "TP_DESAT", "Tipo de desativação", read_cnv("tp_desat.cnv"))
add("EP", "MOTDESAT", "Motivo da desativação", read_cnv("motdesat.cnv"))
add(
  "SR",
  "SERV_ESP",
  "Serviço especializado",
  rbind(
    read_dbf("srn_ord_n.dbf"),
    # codes used until 2008-02
    read_dbf("sra_ord_n.dbf")
  )
)
classes <- rbind(read_dbf("s_classen.dbf"), read_dbf("s_classea.dbf"))
classes$label <- sub(
  "^[0-9]{3} (.*) / [0-9]{3} (.*)$",
  "\\1 / \\2",
  classes$label
)
classes$label <- sub(
  "^Servico - [0-9]{3} / [0-9]{3} - ?",
  "",
  classes$label
)
add(
  "SR",
  "CLASS_SR",
  "Classificação do serviço (código = SERV_ESP + CLASS_SR)",
  classes
)
# the layout (IT_CNES_1706) codes "no" as 0 in SR, and the files do
add(
  "SR",
  "TERCEIRO",
  "Estabelecimento é terceiro",
  data.frame(code = "0", label = "Não")
)
add("SR", "CARACTER", "Caracterização do serviço", read_cnv("srv_caract.cnv"))
add("HB", "SGRUPHAB", "Habilitação", read_dbf("habilita.dbf"))
add("RC", "SGRUPHAB", "Regra contratual", read_dbf("regras.dbf"))
add("IN", "SGRUPHAB", "Incentivo", read_dbf("incentivos.dbf"))
add("GM", "SGRUPHAB", "Gestão e metas", read_dbf("gestao.dbf"))
add("EE", "SGRUPHAB", "Estabelecimento de ensino", read_cnv("estabens.cnv"))
add(
  "EF",
  "SGRUPHAB",
  "Estabelecimento filantrópico",
  read_cnv("estabfil.cnv")
)

dict <- do.call(rbind, rows)
key <- paste(dict$types, dict$variable, dict$code)
for (k in unique(key[duplicated(key)])) {
  message("repeated: ", k, " = ", paste(dict$label[key == k], collapse = " | "))
}
dict <- dict[!duplicated(key), ]

escape <- function(x) {
  vapply(
    x,
    function(s) {
      i <- utf8ToInt(gsub("([\\\\\"])", "\\\\\\1", s))
      ch <- vapply(i, intToUtf8, "")
      ch[i > 127] <- sprintf("\\u%04x", i[i > 127])
      paste0("\"", paste(ch, collapse = ""), "\"")
    },
    "",
    USE.NAMES = FALSE
  )
}

out <- c(
  "# generated by data-raw/cnes-dictionaries.R from the DATASUS TabWin package",
  "# (TAB_CNES.zip) -- do not edit by hand",
  "",
  "#' CNES data dictionary",
  "#'",
  "#' `types` lists the file types each row applies to (\"all\": the 13 types).",
  "#' @noRd",
  "# fmt: skip",
  "cnes_dictionary_data <- tibble::tribble(",
  "  ~types, ~variable, ~description, ~code, ~label,",
  paste0(
    "  ",
    escape(dict$types),
    ", ",
    escape(dict$variable),
    ", ",
    escape(dict$description),
    ", ",
    escape(dict$code),
    ", ",
    escape(dict$label),
    c(rep(",", nrow(dict) - 1), "")
  ),
  ")"
)
writeLines(out, "R/cnes_dictionary_data.R")
message("Wrote R/cnes_dictionary_data.R: ", nrow(dict), " rows")
print(table(paste(dict$variable, substr(dict$types, 1, 2))))
