# repair of the SIA file types that DATASUS writes with the wrong columns
#
# The clinical part of an APAC is a fixed-width record whose layout depends on
# the type of report. In two file types DATASUS cuts the record of one layout
# with the positions of another, so the values land in columns with other
# names:
#
# - AB: since 2013-04 the records follow the layout of the follow-up after
#   bariatric surgery, cut as the layout valid until 2013-03
# - AMP: the records follow the layout of the multiprofessional follow-up of
#   kidney disease, stored under the column names of the dialysis report
#
# Positions: "Layout da interface texto do APAC e do SIA", DATASUS, 2014-04-11
# (variable parts 11, 18 and 19). Checked on 2026-12-18 against type ABO, which
# has the same records as AB in the right columns.

#' Put the values of the AB and AMP files in the columns they belong to
#'
#' Works row by row, because the file of the month of the change (2013-04) has
#' records of both layouts. Every column is always present, so that all the
#' months of a type have the same schema in the cache.
#' @noRd
.sia_restore_layout <- function(data, type) {
  # a column that is gone means that DATASUS changed the files
  missing <- setdiff(sia_misplaced_columns[[type]], names(data))
  if (length(missing) > 0) {
    .sia_warn_layout(rep(FALSE, nrow(data)), type)
    return(data)
  }
  switch(
    type,
    AB = .sia_restore_ab(data),
    AMP = .sia_restore_amp(data),
    data
  )
}


# columns that the repair reads
sia_misplaced_columns <- list(
  AB = c(
    "AB_PROCAIH",
    "AB_PRCAIH2",
    "AB_PRCAIH3",
    "AB_NUMAIH2",
    "AB_DTCIRG2",
    "AB_PONTBAR",
    "AB_TABBARR"
  ),
  AMP = c(
    "AMP_CARACT",
    "AMP_DTINI",
    "AMP_SITINI",
    "AMP_SITTRA",
    "AMP_SEAPTO",
    "AMP_HB",
    "AMP_FOSFOR",
    "AMP_TRU",
    "AMP_ALBUMI",
    "AMP_PTH",
    "AMP_HIV",
    "AMP_HCV",
    "AMP_HBSAG",
    "AMP_INTERC",
    "AMP_SEPERI"
  )
)

# columns filled only in records of one of the layouts ------------------------

# AB, before 2013-04 only
sia_ab_old_columns <- c(
  "AB_NUMAIH2",
  "AB_DTCIRG2",
  "AB_PONTBAR",
  "AB_TABBARR"
)

# SIGTAP codes of the four surgeries, in the order of their S/N flags
sia_ab_surgeries <- c("0407010122", "0407010360", "0407010173", "0407010181")

# SIGTAP codes of the five plastic surgeries after it, in the order of the
# record: abdomen, breast, arm, thigh and circumferential abdomen
sia_ab_repairs <- c(
  "0413040054",
  "0413040089",
  "0413040062",
  "0413040070",
  "0414040267"
)

# CID-10 of the five comorbidities, in the order of their S/N flags
sia_ab_comorbidities <- c("I10", "O243", "E780", "M199", "G473")


#' @noRd
.sia_restore_ab <- function(data) {
  # the reader trims the values: give back the leading blanks of the record.
  # The last four characters of AB_PROCAIH are never blank
  surgery <- .pad_left(data$AB_PROCAIH, 10)
  # blank, comorbidity, five flags and the first 3 characters of a CID-10
  illness <- .na_blank(data$AB_PRCAIH2)
  # 4th character of that CID-10 (a digit, or blank), then the habits
  habits <- .na_blank(data$AB_PRCAIH3)
  no_digit <- grepl("^[SN]", habits)
  cid_end <- ifelse(no_digit, "", substr(habits, 1, 1))
  habits <- ifelse(no_digit, habits, substring(habits, 2))

  new <- grepl("^[SN]{4}$", substr(surgery, 7, 10)) &
    grepl("^[SN]", illness) &
    grepl("^[SN]{5}", habits)
  # in the old layout the BAROS score is a digit; cut from the new one it is
  # the "E" of the main diagnosis (E66, obesity)
  .sia_warn_layout(new | !grepl("^[A-Z]", .na_blank(data$AB_PONTBAR)), "AB")

  repairs <- stringr::str_c(
    formatC(substring(habits, 6), width = -4),
    formatC(.na_blank(data$AB_NUMAIH2), width = -13),
    formatC(.na_blank(data$AB_DTCIRG2), width = -3)
  )

  pick <- function(value) ifelse(new & nzchar(value), value, NA_character_)
  flag <- function(text, i) {
    pick(unname(c(S = "1", N = "0")[substr(text, i, i)]) %|na|% "")
  }

  out <- data
  for (column in c("AB_PROCAIH", "AB_PRCAIH2", "AB_PRCAIH3")) {
    out[[column]][new] <- NA_character_
  }
  for (column in sia_ab_old_columns) {
    out[[column]][new] <- NA_character_
  }

  # one surgery per record: the first one flagged
  for (i in rev(seq_along(sia_ab_surgeries))) {
    done <- new & substr(surgery, 6 + i, 6 + i) == "S"
    out$AB_PROCAIH[done] <- sia_ab_surgeries[i]
  }
  out$AB_PESOPER <- pick(trimws(substr(surgery, 1, 3)))
  out$AB_KGPERD <- pick(trimws(substr(surgery, 4, 6)))

  # AB_PRCAIH2 to AB_PRCAIH6 and the months since the surgery, as in ABO
  for (i in seq_along(sia_ab_repairs)) {
    start <- 4 * (i - 1) + 1
    done <- new & substr(repairs, start, start) == "S"
    column <- stringr::str_c("AB_PRCAIH", i + 1)
    if (!column %in% names(out)) {
      out[[column]] <- NA_character_
    }
    out[[column]][done] <- sia_ab_repairs[i]
    out[[stringr::str_c("AB_T_PRC", i + 1)]] <-
      pick(trimws(substr(repairs, start + 1, start + 3)))
  }

  out$AP_COMORB <- pick(substr(illness, 1, 1))
  for (i in seq_along(sia_ab_comorbidities)) {
    present <- new & substr(illness, 1 + i, 1 + i) == "S"
    out[[stringr::str_c("AP_CID_C", i)]] <-
      ifelse(present, sia_ab_comorbidities[i], NA_character_)
  }
  out$AP_CID_CO <- pick(trimws(
    stringr::str_c(substr(illness, 7, 9), cid_end)
  ))

  # names and order of ABO
  out$AP_MEDICAM <- flag(habits, 1)
  out$AP_POLIVIT <- flag(habits, 2)
  out$AP_ATV_FIS <- flag(habits, 3)
  out$AP_REG_PES <- flag(habits, 4)
  out$AP_ADESAO <- flag(habits, 5)
  out
}


#' @noRd
.sia_restore_amp <- function(data) {
  # two S/N flags, height (3) and weight (3)
  start <- .na_blank(data$AMP_DTINI)
  new <- grepl("^[SN]{2}", start)
  .sia_warn_layout(new | !nzchar(start), "AMP")
  pick <- function(value) ifelse(new & nzchar(value), value, NA_character_)

  moved <- c(
    AMP_SITVAC = "AMP_SITINI",
    AMP_ANTHBS = "AMP_SITTRA",
    AMP_INFLUE = "AMP_SEAPTO",
    AMP_DIFTET = "AMP_HB",
    AMP_PNEUMO = "AMP_FOSFOR",
    AMP_FOSFOR = "AMP_TRU",
    AMP_ALBUMI = "AMP_ALBUMI",
    AMP_PTH = "AMP_PTH",
    AMP_HIV = "AMP_HIV",
    AMP_HCV = "AMP_HCV",
    AMP_HBSAG = "AMP_HBSAG",
    AMP_IECA = "AMP_INTERC",
    AMP_BRA = "AMP_SEPERI"
  )
  values <- c(
    list(
      AMP_CARACT = data$AMP_CARACT,
      AMP_ENCFAV = pick(substr(start, 1, 1)),
      AMP_ENCCAT = pick(substr(start, 2, 2)),
      AMP_ALTURA = pick(trimws(substr(start, 3, 5))),
      AMP_PESO = pick(trimws(substr(start, 6, 8)))
    ),
    lapply(moved, function(column) pick(.na_blank(data[[column]])))
  )

  # the other AMP_* columns repeat one character of the fields above, except
  # AMP_KTVSEM: the first digit of the hemoglobin, the rest of which is lost
  clinical <- startsWith(names(data), "AMP_")
  out <- data[, !clinical, drop = FALSE]
  out[names(values)] <- values
  out
}


#' Warn when a file does not have the misplaced columns the repair expects
#'
#' Either DATASUS corrected the files or changed them again: the repair no
#' longer applies and has to be reviewed.
#' @noRd
.sia_warn_layout <- function(known, type) {
  if (all(known)) {
    return(invisible())
  }
  cli::cli_warn(
    c(
      "{sum(!known)} of {length(known)} {type} record{?s} in a layout healthbR does not know.",
      "i" = "Their clinical columns may be empty or wrong.",
      "i" = "Please report it at {.url https://github.com/SidneyBissoli/healthbR/issues}."
    ),
    class = "healthbR_unknown_layout"
  )
}


#' @noRd
.na_blank <- function(x) ifelse(is.na(x), "", x)

#' @noRd
.pad_left <- function(x, width) {
  x <- .na_blank(x)
  stringr::str_pad(x, width, side = "left")
}

#' @noRd
`%|na|%` <- function(x, y) ifelse(is.na(x), y, x)
