# data-raw/sinan-dictionaries.R
#
# Regenerates, from the TabWin packages the Ministry of Health publishes for
# SINAN and from data-raw/sinan-variables.txt:
#   R/sinan_dictionary_data.R (sinan_dictionary())
#   R/sinan_variables_data.R  (sinan_variables())
#
#   ftp://ftp.datasus.gov.br/dissemin/publicos/SINAN/AUXILIAR/TAB_SINANNET.zip
#   ftp://ftp.datasus.gov.br/dissemin/publicos/SINAN/AUXILIAR/TAB_SINANONLINE.zip
#
# Each .def file (one per disease) says which code table (.cnv) labels each
# column. The same column means different things in different diseases:
# CLASSI_FIN "2" is "discarded" in most of them and "confirmed" in hepatitis.
#
# Extract both packages first (utils::unzip() stops at their accented file
# names) and run from the package root:
#   Rscript data-raw/sinan-dictionaries.R <dir TAB_SINANNET> <dir TAB_SINANONLINE>

args <- commandArgs(TRUE)
stopifnot(length(args) == 2, dir.exists(args))
dirs <- c(net = args[1], online = args[2])
files <- lapply(dirs, list.files, recursive = TRUE, full.names = TRUE)

read_latin1 <- function(path) {
  iconv(readLines(path, warn = FALSE), from = "CP1252", to = "UTF-8")
}

# tables of the same package first: dengue and chikungunya are "online"
find_file <- function(name, package) {
  all <- unlist(files[c(package, setdiff(names(files), package))])
  path <- all[tolower(basename(all)) == tolower(name)]
  if (length(path)) unname(path[1]) else NA_character_
}

squish <- function(x) trimws(gsub("[[:space:]]+", " ", x))

# a .cnv line is: order (1-7), label (10-59), codes from column 61. The label
# "Ign/Branco" collects blanks and the catch-all range (0-9), which the lines
# below it override
read_cnv <- function(path) {
  lines <- read_latin1(path)
  lines <- lines[!grepl("^[[:space:]]*[;:]", lines) & nzchar(trimws(lines))]
  width <- as.integer(strsplit(trimws(lines[1]), "[[:space:]]+")[[1]][2])
  lines <- lines[-1]
  label <- squish(substring(lines, 10, 60))
  codes <- strsplit(substring(lines, 61), ",", fixed = TRUE)
  out <- data.frame(
    code = trimws(unlist(codes)),
    label = rep(label, lengths(codes))
  )
  unknown <- grepl("^(ign|em branco|branco)", tolower(out$label))
  range <- grepl("^[0-9]+-[0-9]+$", out$code)
  # the forms code "unknown" as 9 (or 99), inside the catch-all range of the table
  out$code[unknown & range] <- strrep("9", width)
  out$label[unknown] <- "Ignorado"
  out <- out[nzchar(out$code) & !grepl("[0-9A-Z]-[0-9A-Z]", out$code), ]
  # the files drop the leading zero of several two-digit codes
  short <- out[width == 2L & grepl("^0[0-9]$", out$code), ]
  short$code <- sub("^0", "", short$code)
  out <- rbind(out, short[!short$code %in% out$code, ])
  # an explicit meaning of a code wins over the catch-all
  out <- out[order(out$label == "Ignorado"), ]
  out[!duplicated(out$code), ]
}

# disease -> .def file. Diseases reported only with the notification form
# (no investigation form) use the tables of "other diseases"
other <- "NotIndiviNet.def"
defs <- c(
  ACBI = "AcidBioNET.def",
  ACGR = "AcidGraveNET.def",
  AIDA = "AidsNET.def",
  AIDC = "AidsCriNET.def",
  ANIM = "AnimaispNET.DEF",
  ANTR = "AntirabNET.def",
  BOTU = "BotuNET.def",
  CANC = "DRTCancerNET.def",
  CHAG = "ChagasNET.def",
  CHIK = "ChikNON.def",
  COLE = "ColeraNET.def",
  COQU = "CoqueNET.def",
  DCRJ = other,
  DENG = "DengueNETON3.0.def",
  DERM = "DRTDermatoseNET.def",
  DIFT = "DifteriNET.def",
  ESPO = "EpizotNet.def",
  ESQU = "EsquisNET.def",
  EXAN = "ExantNET.def",
  FMAC = "FMacNet.def",
  FTIF = "FTifoideNET.def",
  HANS = "HansNET.def",
  HANT = "HantaNET.def",
  HEPA = "HepavirNET.def",
  HIVA = "AidsNET.def",
  HIVC = "AidsCriNET.def",
  HIVE = other,
  HIVG = "HivGestNET.def",
  IEXO = "IntoxNET.def",
  LEIV = "LeishvisNET.def",
  LEPT = "LeptoNET.def",
  LERD = "DRTLerDortNET.def",
  LTAN = "LeishtegNET.def",
  MALA = "MalariaNET.def",
  MENI = "MeningeNET.def",
  MENT = "DRTTransMentalNET.def",
  NTRA = "NotTracoNet.def",
  PAIR = "DRTPairNET.def",
  PEST = "PesteNET.def",
  PFAN = "PfapolioNET.def",
  PNEU = "DRTPneumoconioseNET.def",
  RAIV = "RaivaNET.def",
  ROTA = "ROTANet.def",
  SDTA = "DTANet.def",
  SIFA = other,
  SIFC = "SifilisNET.def",
  SIFG = "GestSifNET.def",
  SRC = "SrcNET.def",
  TETA = "TetacidNET.def",
  TETN = "TetneoNET.def",
  TOXC = other,
  TOXG = other,
  TRAC = "TracoNet.def",
  TUBE = "TuberculNET5_0.def",
  VARC = other,
  VIOL = "ViolenciaNet.def",
  ZIKA = other
)
online <- c("DENG", "CHIK")

# geography, calendar, age groups and facility lists are not code tables
not_codes <- paste0(
  "^(munic|muni_|uf|anos|meses|trime|semana|fx|idaded|nhe|rmetr|capital|",
  "munfront|cluster|regi|[a-z]{2}_|munpi|amaz|lis|lista|nudos|lesao_hans|",
  "nervo_hans)"
)

# columns with two tables in a .def: the one that fits the current form
choose <- c(
  # the two tables differ in code 4 only: platelets under 50,000 up to 2010
  "COMPLICA DENG" = "compdengm20mil.cnv",
  "COMPLICA CHIK" = "compdengm20mil.cnv",
  "CRITERIO DENG" = "confdescdeng2011.cnv",
  "CRITERIO CHIK" = "confdescdeng2011.cnv",
  "ANT_CAT_EX AIDC" = "clascatn.cnv",
  "ANT_CAT_EX HIVC" = "clascatn.cnv",
  "ANT_REL_CA AIDA" = "clascatn.cnv",
  "ANT_REL_CA HIVA" = "clascatn.cnv",
  "TP_AFAST DERM" = "horadiamesano.cnv",
  "TP_AFAST LERD" = "horadiamesano.cnv",
  "CLASSI_FIN other" = "classifi.cnv",
  "CRITERIO other" = "confdesca.cnv",
  "EVOLUCAO other" = "curaobit.cnv"
)

vars <- utils::read.delim(
  "data-raw/sinan-variables.txt",
  sep = "|",
  header = FALSE,
  strip.white = TRUE,
  quote = "",
  comment.char = "#",
  colClasses = "character",
  encoding = "UTF-8",
  col.names = c("variable", "types", "description", "type", "section")
)
in_disease <- function(types, disease) {
  vapply(
    strsplit(types, " ", fixed = TRUE),
    function(x) identical(x, "all") || disease %in% x,
    logical(1)
  )
}

rows <- list()
for (disease in names(defs)) {
  package <- if (disease %in% online) "online" else "net"
  lines <- read_latin1(find_file(defs[[disease]], package))
  if (disease %in% online) {
    # the columns on complications are only in the first dengue definition
    first <- read_latin1(find_file("DengueNET.def", package))
    known <- toupper(gsub("^[^,]*,[[:space:]]*|[[:space:]]*,.*$", "", lines))
    column <- toupper(gsub("^[^,]*,[[:space:]]*|[[:space:]]*,.*$", "", first))
    lines <- c(lines, first[!column %in% known])
  }
  lines <- lines[grepl("^[A-Za-z]", lines)]
  part <- strsplit(lines, ",", fixed = TRUE)
  part <- part[lengths(part) >= 4]
  def <- data.frame(
    variable = toupper(trimws(vapply(part, `[`, "", 2))),
    offset = trimws(vapply(part, `[`, "", 3)),
    table = tolower(trimws(vapply(part, `[`, "", 4)))
  )
  def <- unique(def[
    def$offset == "1" &
      grepl("\\.cnv$", def$table) &
      !grepl(not_codes, def$table),
  ])
  mine <- vars[in_disease(vars$types, disease), ]
  def <- def[def$variable %in% mine$variable, ]
  # ids are codes of other classifications (ICD-10, IBGE, CBO, CNES)
  def <- def[!grepl("^ID_(AGRAVO|MUN|MN|OCUPA|UNID)", def$variable), ]
  key <- if (defs[[disease]] == other) "other" else disease
  for (v in unique(def$variable)) {
    table <- def$table[def$variable == v]
    if (length(table) > 1) {
      pick <- choose[paste(v, key)]
      if (is.na(pick)) {
        message(disease, " ", v, ": skipped, tables ", toString(table))
        next
      }
      table <- unname(pick)
    }
    path <- find_file(table, package)
    if (is.na(path)) {
      message(disease, " ", v, ": table not published: ", table)
      next
    }
    codes <- read_cnv(path)
    if (nrow(codes) == 0) {
      next
    }
    rows[[length(rows) + 1]] <- data.frame(
      disease = disease,
      variable = v,
      description = mine$description[mine$variable == v][1],
      codes
    )
  }
}
dict <- do.call(rbind, rows)

# hepatitis files write the codes of these one-digit tables with two digits
padded <- dict[
  dict$disease == "HEPA" &
    dict$variable %in% c("CS_GESTANT", "FORMA") &
    nchar(dict$code) == 1,
]
padded$code <- ifelse(padded$code == "9", "99", paste0("0", padded$code))
dict <- rbind(dict, padded)

# chikungunya used the general notification form until 2015, with its codes
general <- dict[dict$disease == "ZIKA" & dict$variable == "CLASSI_FIN", ]
general$disease <- "CHIK"
dict <- rbind(dict, general[general$code %in% c("1", "2", "8"), ])

# two columns every form has and no table labels
fixed <- list(
  TP_NOT = c(
    "1" = "Negativa",
    "2" = "Individual",
    "3" = "Surto",
    "4" = "Agregado"
  ),
  NU_IDADE_N = c(
    "1" = "Hora (1\u00ba d\u00edgito)",
    "2" = "Dia (1\u00ba d\u00edgito)",
    "3" = "M\u00eas (1\u00ba d\u00edgito)",
    "4" = "Ano (1\u00ba d\u00edgito)"
  )
)
for (v in names(fixed)) {
  for (disease in names(defs)) {
    mine <- vars[vars$variable == v & in_disease(vars$types, disease), ]
    if (nrow(mine) == 0) {
      next
    }
    dict <- rbind(
      dict,
      data.frame(
        disease = disease,
        variable = v,
        description = mine$description[1],
        code = names(fixed[[v]]),
        label = unname(fixed[[v]])
      )
    )
  }
}

# typos of the source
fixes <- c(
  "Laborat\u00f3rial" = "Laboratorial",
  "Laborat\u00f3rio" = "Laboratorial",
  "Indigena" = "Ind\u00edgena",
  "Tranfer\u00eancia" = "Transfer\u00eancia"
)
hit <- dict$label %in% names(fixes)
dict$label[hit] <- unname(fixes[dict$label[hit]])

# one row per distinct table, with the diseases that share it
signature <- function(d) {
  paste(d$variable[1], d$description[1], paste(d$code, d$label, collapse = ";"))
}
blocks <- split(dict, paste(dict$disease, dict$variable))
sig <- vapply(blocks, signature, "")
shared <- tapply(
  vapply(blocks, function(b) b$disease[1], ""),
  sig,
  function(x) paste(sort(x), collapse = " ")
)
dict <- do.call(
  rbind,
  lapply(unique(sig), function(s) {
    b <- blocks[[which(sig == s)[1]]]
    data.frame(
      types = shared[[s]],
      b[c("variable", "description", "code", "label")]
    )
  })
)
dict <- dict[order(dict$variable, dict$types, dict$code), ]

escape <- function(x) {
  vapply(
    x,
    function(s) {
      if (is.na(s)) {
        return("NA")
      }
      i <- utf8ToInt(gsub("([\\\\\"])", "\\\\\\1", s))
      ch <- vapply(i, intToUtf8, "")
      ch[i > 127] <- sprintf("\\u%04x", i[i > 127])
      paste0("\"", paste(ch, collapse = ""), "\"")
    },
    "",
    USE.NAMES = FALSE
  )
}

write_table <- function(data, name, path, header) {
  body <- do.call(paste, c(lapply(data, escape), sep = ", "))
  writeLines(
    c(
      header,
      "#' @noRd",
      "# fmt: skip",
      paste0(name, " <- tibble::tribble("),
      paste0("  ", paste0("~", names(data), collapse = ", "), ","),
      paste0("  ", body, c(rep(",", nrow(data) - 1), "")),
      ")"
    ),
    path
  )
  message("Wrote ", path, ": ", nrow(data), " rows")
}

write_table(
  dict,
  "sinan_dictionary_data",
  "R/sinan_dictionary_data.R",
  c(
    "# generated by data-raw/sinan-dictionaries.R from the TabWin packages of",
    "# DATASUS (TAB_SINANNET.zip, TAB_SINANONLINE.zip) -- do not edit by hand",
    "",
    "#' SINAN data dictionary",
    "#'",
    "#' `types` lists the diseases each row applies to."
  )
)
write_table(
  vars[c("types", "variable", "description", "type", "section")],
  "sinan_all_variables_metadata",
  "R/sinan_variables_data.R",
  c(
    "# generated by data-raw/sinan-dictionaries.R from",
    "# data-raw/sinan-variables.txt -- do not edit by hand",
    "",
    "#' SINAN variables metadata for every disease",
    "#'",
    "#' `types` lists the diseases that carry the column (\"all\": every one)."
  )
)
