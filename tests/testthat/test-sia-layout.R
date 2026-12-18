# tests for the repair of the misplaced columns (R/sia_layout.R). The records
# are invented

ab_file <- function(...) {
  base <- list(
    AP_AUTORIZ = "1",
    AB_IMC = "038",
    AB_PROCAIH = NA_character_,
    AB_DTCIRUR = "20150110",
    AB_NUMAIH = "1234567890123",
    AB_PRCAIH2 = NA_character_,
    AB_PRCAIH3 = NA_character_,
    AB_NUMAIH2 = NA_character_,
    AB_DTCIRG2 = NA_character_,
    AB_MESACOM = "06",
    AB_ANOACOM = "2015",
    AB_PONTBAR = "E",
    AB_TABBARR = "6"
  )
  as.data.frame(utils::modifyList(base, list(...)))
}

test_that("AB records of the new layout go to the right columns", {
  out <- .sia_restore_layout(
    ab_file(
      # 25 % of the excess weight, 30 kg, sleeve gastrectomy
      AB_PROCAIH = "025030NSNN",
      # hypertension and apnea, other illness M81
      AB_PRCAIH2 = "SSNNNSM81",
      # medicine, physical activity and diet; abdomen after 14 months
      AB_PRCAIH3 = "SNSNSS014",
      # thigh after 20 months
      AB_NUMAIH2 = "N000N000S020N",
      AB_DTCIRG2 = "000"
    ),
    "AB"
  )
  expect_equal(out$AB_PROCAIH, "0407010360")
  expect_equal(out$AB_PESOPER, "025")
  expect_equal(out$AB_KGPERD, "030")
  expect_equal(out$AP_COMORB, "S")
  expect_equal(out$AP_CID_C1, "I10")
  expect_equal(out$AP_CID_C2, NA_character_)
  expect_equal(out$AP_CID_C5, "G473")
  expect_equal(out$AP_CID_CO, "M81")
  expect_equal(out$AP_MEDICAM, "1")
  expect_equal(out$AP_POLIVIT, "0")
  expect_equal(out$AP_ATV_FIS, "1")
  expect_equal(out$AP_REG_PES, "0")
  expect_equal(out$AP_ADESAO, "1")
  expect_equal(out$AB_PRCAIH2, "0413040054")
  expect_equal(out$AB_T_PRC2, "014")
  expect_equal(out$AB_PRCAIH3, NA_character_)
  expect_equal(out$AB_T_PRC3, "000")
  expect_equal(out$AB_PRCAIH5, "0413040070")
  expect_equal(out$AB_T_PRC5, "020")
  # the first characters of the diagnosis are not a BAROS score
  expect_equal(out$AB_PONTBAR, NA_character_)
  expect_equal(out$AB_TABBARR, NA_character_)
  # columns that were right stay
  expect_equal(out$AB_IMC, "038")
  expect_equal(out$AB_ANOACOM, "2015")
})

test_that("the blanks that the reader trims do not shift the AB record", {
  out <- .sia_restore_layout(
    ab_file(
      # weight loss not filled, only the four flags are left
      AB_PROCAIH = "SNNN",
      AB_PRCAIH2 = "SNNNNSG47",
      # the fourth character of G473 starts the next column
      AB_PRCAIH3 = "3NNNNNN",
      AB_NUMAIH2 = "N   N   N   N"
    ),
    "AB"
  )
  expect_equal(out$AB_PROCAIH, "0407010122")
  expect_equal(out$AB_PESOPER, NA_character_)
  expect_equal(out$AB_KGPERD, NA_character_)
  expect_equal(out$AP_CID_CO, "G473")
  expect_equal(out$AP_MEDICAM, "0")
  expect_equal(out$AB_PRCAIH2, NA_character_)
  expect_equal(out$AB_T_PRC6, NA_character_)
})

test_that("AB records of the old layout are kept, in the same schema", {
  old <- ab_file(
    AB_PROCAIH = "0407010173",
    AB_PRCAIH2 = "0407020039",
    AB_NUMAIH2 = "9876543210123",
    AB_PONTBAR = "5",
    AB_TABBARR = "1"
  )
  new <- ab_file(
    AB_PROCAIH = "025030NSNN",
    AB_PRCAIH2 = "N",
    AB_PRCAIH3 = "NNNNNN",
    AB_NUMAIH2 = "N   N   N   N"
  )
  # the file of April 2013 has both
  expect_no_warning(out <- .sia_restore_layout(rbind(old, new), "AB"))
  expect_equal(out$AB_PROCAIH, c("0407010173", "0407010360"))
  expect_equal(out$AB_PRCAIH2, c("0407020039", NA))
  expect_equal(out$AB_NUMAIH2, c("9876543210123", NA))
  expect_equal(out$AB_PONTBAR, c("5", NA))
  expect_equal(out$AP_COMORB, c(NA, "N"))
  expect_equal(out$AB_PESOPER, c(NA, "025"))
  expect_named(.sia_restore_layout(old, "AB"), names(out))
})

test_that("AMP values go to the columns of the kidney disease report", {
  raw <- data.frame(
    AP_AUTORIZ = c("1", "2"),
    AMP_CARACT = "2",
    AMP_DTINI = c("NS165070", "SN16070"),
    AMP_DTCLI = c("S", "N"),
    AMP_ACEVAS = "1",
    AMP_MAISNE = c("0", "7"),
    AMP_SITINI = c("R", "N"),
    AMP_SITTRA = c("N", NA),
    AMP_SEAPTO = "S",
    AMP_HB = "N",
    AMP_FOSFOR = "I",
    AMP_KTVSEM = "1",
    AMP_TRU = "4.1",
    AMP_ALBUMI = c("3.9", NA),
    AMP_PTH = "120",
    AMP_HIV = "N",
    AMP_HCV = "P",
    AMP_HBSAG = "N",
    AMP_INTERC = "S",
    AMP_SEPERI = "I"
  )
  out <- .sia_restore_layout(raw, "AMP")
  expect_setequal(
    names(out),
    c(
      "AP_AUTORIZ",
      grep("^AMP_", sia_variables("AMP")$variable, value = TRUE)
    )
  )
  expect_equal(out$AMP_ENCFAV, c("N", "S"))
  expect_equal(out$AMP_ENCCAT, c("S", "N"))
  expect_equal(out$AMP_ALTURA, c("165", "160"))
  expect_equal(out$AMP_PESO, c("070", "70"))
  expect_equal(out$AMP_SITVAC, c("R", "N"))
  expect_equal(out$AMP_ANTHBS, c("N", NA))
  expect_equal(out$AMP_INFLUE, c("S", "S"))
  expect_equal(out$AMP_DIFTET, c("N", "N"))
  expect_equal(out$AMP_PNEUMO, c("I", "I"))
  expect_equal(out$AMP_FOSFOR, c("4.1", "4.1"))
  expect_equal(out$AMP_IECA, c("S", "S"))
  expect_equal(out$AMP_BRA, c("I", "I"))
})

test_that("a layout that is not the expected one is reported", {
  # what the file would look like if DATASUS corrected it
  expect_warning(
    .sia_restore_layout(
      stats::setNames(
        as.data.frame(as.list(c("1", "20260110", rep("N", 13)))),
        sia_misplaced_columns$AMP
      ),
      "AMP"
    ),
    class = "healthbR_unknown_layout"
  )
  expect_warning(
    .sia_restore_layout(ab_file(AB_PROCAIH = "something"), "AB"),
    class = "healthbR_unknown_layout"
  )
  # columns renamed: returned as they come, with the warning
  renamed <- data.frame(AP_AUTORIZ = "1", AMP_ALTURA = "160")
  expect_warning(
    out <- .sia_restore_layout(renamed, "AMP"),
    class = "healthbR_unknown_layout"
  )
  expect_equal(out, renamed)
})

test_that("the other types are not touched", {
  pa <- data.frame(PA_PROC_ID = "0301010072")
  expect_identical(.sia_restore_layout(pa, "PA"), pa)
})

test_that("diagnosis is an error in the types that do not have it", {
  for (type in c("AB", "ABO", "ACF", "AMP", "ATD")) {
    expect_error(
      sia_data(2020, type, month = 1, uf = "SP", diagnosis = "E66"),
      "does not fill",
      info = type
    )
  }
  expect_no_error(.sia_validate_diagnosis("E11", "PA"))
  expect_no_error(.sia_validate_diagnosis(NULL, "ATD"))
})

test_that("sia_dictionary has the ethnic groups", {
  ethnic <- sia_dictionary("PA_ETNIA")
  expect_equal(nrow(ethnic), 264)
  expect_true(all(grepl("^[0-9]{4}$", ethnic$code)))
  expect_false(any(grepl("\u00ad", ethnic$label)))
  expect_equal(sia_dictionary("AP_ETNIA", "AD")$label, ethnic$label)
  expect_equal(sia_dictionary("ETNIA", "PS")$label, ethnic$label)
})
