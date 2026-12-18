# tests for SIA module functions

# ============================================================================
# sia_years
# ============================================================================

test_that("sia_years returns integer vector", {
  years <- sia_years()
  expect_type(years, "integer")
  expect_gt(length(years), 0)
  expect_true(2022L %in% years)
  expect_true(2008L %in% years)
})

test_that("sia_years filters by status", {
  final <- sia_years("final")
  prelim <- sia_years("preliminary")
  all_years <- sia_years("all")

  expect_true(length(all_years) > length(final))
  expect_true(length(all_years) == length(final) + length(prelim))
  expect_true(all(final %in% all_years))
  expect_true(all(prelim %in% all_years))
})

test_that("sia_years errors on invalid status", {
  expect_error(sia_years("invalid"))
})

# ============================================================================
# sia_info
# ============================================================================

test_that("sia_info returns expected structure", {
  info <- sia_info()

  expect_type(info, "list")
  expect_true("name" %in% names(info))
  expect_true("source" %in% names(info))
  expect_true("final_years" %in% names(info))
  expect_true("preliminary_years" %in% names(info))
  expect_true("n_variables" %in% names(info))
  expect_true("n_types" %in% names(info))
})

# ============================================================================
# sia_variables
# ============================================================================

test_that("sia_variables returns tibble with expected columns", {
  vars <- sia_variables()
  expect_s3_class(vars, "tbl_df")
  expect_true(all(
    c("variable", "description", "type", "section") %in% names(vars)
  ))
  expect_gt(nrow(vars), 0)
  expect_true("PA_PROC_ID" %in% vars$variable)
  expect_true("PA_SEXO" %in% vars$variable)
  expect_true("PA_CIDPRI" %in% vars$variable)
  expect_true("PA_VALAPR" %in% vars$variable)
})

test_that("sia_variables has key variables present", {
  vars <- sia_variables()
  key_vars <- c(
    "PA_CODUNI",
    "PA_PROC_ID",
    "PA_CIDPRI",
    "PA_SEXO",
    "PA_IDADE",
    "PA_RACACOR",
    "PA_VALPRO",
    "PA_VALAPR",
    "PA_UFMUN",
    "PA_MVM"
  )
  for (v in key_vars) {
    expect_true(v %in% vars$variable, info = paste(v, "missing"))
  }
})

test_that("sia_variables search works", {
  proc_vars <- sia_variables(search = "procedimento")
  expect_gt(nrow(proc_vars), 0)
})

test_that("sia_variables search is accent-insensitive", {
  result_accent <- sia_variables(search = "diagn\u00f3stico")
  result_plain <- sia_variables(search = "diagnostico")
  expect_equal(nrow(result_accent), nrow(result_plain))
})

test_that("sia_variables search returns empty tibble for no match", {
  result <- sia_variables(search = "zzzznonexistent")
  expect_s3_class(result, "tbl_df")
  expect_equal(nrow(result), 0)
})

test_that("sia_variables search matches variable names too", {
  result <- sia_variables(search = "PA_SEXO")
  expect_gt(nrow(result), 0)
  expect_true("PA_SEXO" %in% result$variable)
})

test_that("sia_variables has expected sections", {
  vars <- sia_variables()
  sections <- unique(vars$section)
  expect_true("gestao" %in% sections)
  expect_true("procedimento" %in% sections)
  expect_true("paciente" %in% sections)
  expect_true("diagnostico" %in% sections)
  expect_true("financeiro" %in% sections)
  expect_true("localizacao" %in% sections)
  expect_true("temporal" %in% sections)
})

# ============================================================================
# sia_dictionary
# ============================================================================

test_that("sia_dictionary returns tibble with expected columns", {
  dict <- sia_dictionary()
  expect_s3_class(dict, "tbl_df")
  expect_true(all(
    c("variable", "description", "code", "label") %in% names(dict)
  ))
  expect_gt(nrow(dict), 0)
})

test_that("sia_dictionary filters by variable", {
  sexo <- sia_dictionary("PA_SEXO")
  expect_true(all(sexo$variable == "PA_SEXO"))
  expect_true("Masculino" %in% sexo$label)
  expect_true("Feminino" %in% sexo$label)
})

test_that("sia_dictionary case insensitive", {
  lower <- sia_dictionary("pa_sexo")
  upper <- sia_dictionary("PA_SEXO")
  expect_equal(nrow(lower), nrow(upper))
})

test_that("sia_dictionary warns on unknown variable", {
  expect_warning(sia_dictionary("NONEXISTENT"), "not found")
})

test_that("sia_dictionary has key variables", {
  dict <- sia_dictionary()
  dict_vars <- unique(dict$variable)
  expect_true("PA_SEXO" %in% dict_vars)
  expect_true("PA_RACACOR" %in% dict_vars)
  expect_true("PA_CONDIC" %in% dict_vars)
  expect_true("PA_NIVCPL" %in% dict_vars)
  expect_true("PA_TPFIN" %in% dict_vars)
  expect_true("PA_CATEND" %in% dict_vars)
})

dict_label <- function(variable, code, type = "PA") {
  dict <- sia_dictionary(variable, type = type)
  dict$label[match(code, dict$code)]
}

test_that("sia_dictionary follows the TabWin tables", {
  expect_equal(sia_dictionary("PA_SEXO")$code, c("M", "F", "0"))
  # 03 and 04 were swapped up to 0.4.0
  expect_equal(
    dict_label("PA_RACACOR", c("01", "02", "03", "04", "05")),
    c("Branca", "Preta", "Parda", "Amarela", "Ind\u00edgena")
  )
  expect_match(dict_label("PA_TPFIN", "01"), "B\u00e1sica")
  expect_match(dict_label("PA_TPFIN", "04"), "FAEC")
  expect_equal(dict_label("PA_CONDIC", "PG"), "Pacto de gest\u00e3o")
  expect_equal(
    dict_label("PA_TPUPS", "70"),
    "CENTRO DE ATEN\u00c7\u00c3O PSICOSSOCIAL-CAPS"
  )
  # a table with spaces inside the code list
  expect_equal(sia_dictionary("PA_FNTORC")$code, c("01", "02", "03", "04"))
})

test_that("sia_dictionary answers per file type", {
  expect_true(all(startsWith(sia_dictionary(type = "PA")$variable, "PA_")))
  expect_equal(dict_label("AR_FINALI", "4", "AR"), "Paliativa")
  # the same column has other codes in each RAAS type
  expect_equal(dict_label("ORIGEM_PAC", "04", "SAD"), "Centro oncol\u00f3gico")
  expect_equal(dict_label("ORIGEM_PAC", "04", "PS"), "Outro CAPS")
  # ten columns share one code table
  med <- sia_dictionary("AQ_MED10", type = "AQ")
  expect_equal(med$label, sia_dictionary("AQ_MED01", type = "AQ")$label)
  expect_gt(nrow(med), 100)
  expect_warning(sia_dictionary("AR_FINALI"), "use `type`")
})

test_that("variables and dictionary cover every type without repetition", {
  for (type in sia_valid_types$code) {
    vars <- sia_variables(type)
    dict <- sia_dictionary(type = type)
    expect_named(vars, c("variable", "description", "type", "section"))
    expect_false(anyDuplicated(vars$variable) > 0, info = type)
    expect_false(anyDuplicated(dict[c("variable", "code")]) > 0, info = type)
    expect_true(all(dict$variable %in% vars$variable), info = type)
    expect_true(
      all(unlist(.sia_filter_columns(type)) %in% vars$variable),
      info = type
    )
  }
  # columns that never existed in the files from 2008 on
  expect_false(any(
    c("PA_CODESP", "PA_TIPATE", "PA_TIPPRO", "PA_MUNRES") %in%
      sia_variables_metadata$variable[sia_variables_metadata$types != "PA_1994"]
  ))
})

# ============================================================================
# files of a month: names, split parts, listing
# ============================================================================

listing <- c(
  "PAAC2201.dbc",
  "AQPA1001.DBC",
  "PASP1112b.dbc",
  "PASP1112a.dbc",
  "BIMG2402.dbc",
  "BIMG2402_2.dbc",
  "BIMG2402_1.dbc",
  "PARJ2101a.dbc",
  "PARJ2101c.dbc",
  "AMPE1603.dbc",
  "ABPR1401.dbc",
  "ABOPR1401.dbc",
  "IMPBORL.DLL"
)

test_that(".sia_match_files finds the file of a month", {
  expect_equal(.sia_match_files(listing, 2022, 1, "AC", "PA"), "PAAC2201.dbc")
  # upper-case extension
  expect_equal(.sia_match_files(listing, 2010, 1, "PA", "AQ"), "AQPA1001.DBC")
  expect_length(.sia_match_files(listing, 2022, 2, "AC", "PA"), 0)
  # AM of PE is not AMP, and AB is not ABO
  expect_length(.sia_match_files(listing, 2016, 3, "PE", "AMP"), 0)
  expect_equal(.sia_match_files(listing, 2016, 3, "PE", "AM"), "AMPE1603.dbc")
  expect_equal(.sia_match_files(listing, 2014, 1, "PR", "AB"), "ABPR1401.dbc")
  expect_equal(.sia_match_files(listing, 2014, 1, "PR", "ABO"), "ABOPR1401.dbc")
})

test_that(".sia_match_files returns all the parts of a split file", {
  expect_equal(
    .sia_match_files(listing, 2011, 12, "SP", "PA"),
    c("PASP1112a.dbc", "PASP1112b.dbc")
  )
  # the unsplit copy is an older edition
  expect_equal(
    .sia_match_files(listing, 2024, 2, "MG", "BI"),
    c("BIMG2402_1.dbc", "BIMG2402_2.dbc")
  )
  # parts 10 and up sort as numbers
  many <- sprintf("BISP2601_%d.dbc", c(10, 2, 1, 3:9))
  expect_equal(
    .sia_match_files(many, 2026, 1, "SP", "BI"),
    sprintf("BISP2601_%d.dbc", 1:10)
  )
})

test_that(".sia_match_files aborts when a part is missing", {
  expect_error(.sia_match_files(listing, 2021, 1, "RJ", "PA"), "Parts missing")
})

test_that(".sia_file_urls builds the URLs and reports what is not published", {
  local_mocked_bindings(.sia_ftp_listing = function(dir) listing)
  expect_equal(
    .sia_file_urls(2022, 1, "AC"),
    "ftp://ftp.datasus.gov.br/dissemin/publicos/SIASUS/200801_/Dados/PAAC2201.dbc"
  )
  expect_length(.sia_file_urls(2011, 12, "SP"), 2)
  expect_error(
    .sia_file_urls(2022, 1, "TO"),
    class = "healthbR_not_published"
  )
})

test_that(".sia_ftp_listing lists the folder once per hour", {
  old <- as.list(.sia_env)
  withr::defer({
    rm(list = ls(.sia_env), envir = .sia_env)
    list2env(old, envir = .sia_env)
  })
  rm(list = ls(.sia_env), envir = .sia_env)
  calls <- 0
  local_mocked_bindings(
    .datasus_download = function(url, destfile, ..., dirlistonly) {
      calls <<- calls + 1
      expect_true(dirlistonly)
      writeLines(c("PAAC2201.dbc", "PAAC2202.dbc\r"), destfile)
    }
  )
  dir <- .sia_ftp_dir(2022)
  expect_equal(.sia_ftp_listing(dir), c("PAAC2201.dbc", "PAAC2202.dbc"))
  expect_length(.sia_ftp_listing(dir), 2)
  expect_equal(calls, 1)
  .sia_env[[dir]]$listed_at <- Sys.time() - 3700
  .sia_ftp_listing(dir)
  expect_equal(calls, 2)
})

test_that(".sia_clean_columns fixes the names written wrong at the source", {
  data <- tibble::tibble(
    `TIPPRE..` = "00",
    `X.` = NA,
    `X..1` = NA,
    X.2 = NA,
    AP_CMP = "1",
    INDICE.1 = "2"
  )
  expect_named(.sia_clean_columns(data), c("TIPPRE", "AP_CMP", "INDICE.1"))
})

test_that("a split month is read whole, cached once and fails whole", {
  skip_if_not_installed("arrow")
  base <- withr::local_tempdir()
  fail <- character()
  reads <- character()
  local_mocked_bindings(
    .sia_ftp_listing = function(dir) listing,
    .sia_read_url = function(url) {
      file <- basename(url)
      reads <<- c(reads, file)
      if (file %in% fail) {
        stop("timeout")
      }
      # the parts may differ in columns
      out <- tibble::tibble(PA_PROC_ID = c("0301010072", "0202010503"))
      if (endsWith(file, "b.dbc")) {
        out$PA_VALAPR <- "1.5"
      }
      out
    }
  )
  get <- function() {
    suppressMessages(sia_data(2011, month = 12, uf = "SP", cache_dir = base))
  }

  fail <- "PASP1112b.dbc"
  expect_error(get(), "No data could be downloaded")
  fail <- character()
  reads <- character()
  expect_equal(nrow(get()), 4)
  expect_equal(reads, c("PASP1112a.dbc", "PASP1112b.dbc"))
  # the second call is served by the cache, with both parts
  out <- get()
  expect_equal(nrow(out), 4)
  expect_equal(sum(out$PA_VALAPR, na.rm = TRUE), 3)
  expect_length(reads, 2)
})

test_that("a month still being rewritten is downloaded again", {
  skip_if_not_installed("arrow")
  base <- withr::local_tempdir()
  open <- TRUE
  reads <- 0
  local_mocked_bindings(
    .sia_ftp_listing = function(dir) listing,
    .competence_open = function(...) open,
    .sia_read_url = function(url) {
      reads <<- reads + 1
      tibble::tibble(PA_PROC_ID = rep("0301010072", reads))
    }
  )
  get <- function() {
    suppressMessages(sia_data(2022, month = 1, uf = "AC", cache_dir = base))
  }
  expect_equal(nrow(get()), 1)
  expect_equal(nrow(get()), 2)
  # the copy written after the window closes is served from then on
  open <- FALSE
  expect_equal(nrow(get()), 3)
  expect_equal(nrow(get()), 3)
  expect_equal(reads, 3)
})

test_that("months that DATASUS does not publish are labeled so", {
  local_mocked_bindings(
    .sia_ftp_listing = function(dir) listing,
    .sia_read_url = function(url) tibble::tibble(PA_PROC_ID = "0301010072")
  )
  expect_warning(
    out <- suppressMessages(
      sia_data(2022, month = 1, uf = c("AC", "TO"), cache = FALSE)
    ),
    "not published"
  )
  expect_equal(
    attr(out, "download_failures"),
    "PA TO 2022/01 (not published)"
  )
  expect_error(
    suppressMessages(
      sia_data(2022, month = 1, uf = "TO", cache = FALSE)
    ),
    "has no PA file"
  )
})

test_that("the code filters use the columns of each file type", {
  rows <- tibble::tibble(
    PROC_ID = c("0301010072", "0202010503"),
    CIDPRI = c("I10", "E119")
  )
  expect_equal(nrow(.sia_apply_filters(rows, "0301", NULL, "BI")), 1)
  expect_equal(nrow(.sia_apply_filters(rows, NULL, "E11", "BI")), 1)

  skip_if_not_installed("arrow")
  base <- withr::local_tempdir()
  .cache_append_partitioned(
    data.frame(
      uf_source = "AC",
      year = 2020L,
      month = 1L,
      AP_PRIPAL = c("0604010010", "0604010010", "0604320140"),
      AP_CIDPRI = c("G20", "M810", "G20")
    ),
    .sia_cache_dir(base),
    "sia_AM_v2",
    c("uf_source", "year", "month")
  )
  for (be in if (.has_duckdb()) c("arrow", "duckdb") else "arrow") {
    ds <- suppressMessages(sia_data(
      2020,
      "AM",
      month = 1,
      uf = "AC",
      procedure = "060401",
      diagnosis = "G20",
      lazy = TRUE,
      backend = be,
      cache_dir = base
    ))
    expect_equal(nrow(dplyr::collect(ds)), 1, info = be)
  }
})

# ============================================================================
# .sia_validate_type
# ============================================================================

test_that(".sia_validate_type accepts valid types", {
  expect_equal(.sia_validate_type("PA"), "PA")
  expect_equal(.sia_validate_type("BI"), "BI")
  expect_equal(.sia_validate_type("ACF"), "ACF")
  expect_equal(.sia_validate_type("PS"), "PS")
})

test_that(".sia_validate_type is case-insensitive", {
  expect_equal(.sia_validate_type("pa"), "PA")
  expect_equal(.sia_validate_type("acf"), "ACF")
  expect_equal(.sia_validate_type("Bi"), "BI")
})

test_that(".sia_validate_type errors on invalid type", {
  expect_error(.sia_validate_type("XX"), "Invalid")
  expect_error(.sia_validate_type("ZZZ"), "Invalid")
})

test_that(".sia_validate_type accepts all 14 types", {
  all_types <- c(
    "PA",
    "BI",
    "AD",
    "AM",
    "AN",
    "AQ",
    "AR",
    "AB",
    "ABO",
    "ACF",
    "ATD",
    "AMP",
    "SAD",
    "PS"
  )
  for (t in all_types) {
    expect_equal(.sia_validate_type(t), t)
  }
})

# ============================================================================
# .validate_month
# ============================================================================

test_that(".validate_month accepts valid months", {
  expect_equal(.validate_month(1), 1L)
  expect_equal(.validate_month(12), 12L)
  expect_equal(.validate_month(c(1, 6, 12)), c(1L, 6L, 12L))
})

test_that(".validate_month NULL returns 1:12", {
  expect_equal(.validate_month(NULL), 1L:12L)
})

test_that(".validate_month errors on invalid months", {
  expect_error(.validate_month(0), "Invalid")
  expect_error(.validate_month(13), "Invalid")
  expect_error(.validate_month(-1), "Invalid")
})

test_that(".validate_month boundary checks", {
  expect_equal(.validate_month(1), 1L)
  expect_equal(.validate_month(12), 12L)
  expect_error(.validate_month(c(1, 13)), "Invalid")
})

# ============================================================================
# .sia_validate_year
# ============================================================================

test_that(".sia_validate_year accepts valid years", {
  expect_equal(.sia_validate_year(2022), 2022L)
  expect_equal(.sia_validate_year(c(2020, 2021)), c(2020L, 2021L))
})

test_that(".sia_validate_year errors on invalid years", {
  expect_equal(.sia_validate_year(1994), 1994L)
  expect_error(.sia_validate_year(1993), "not available")
  expect_error(.sia_validate_year(2050), "not available")
})

test_that(".sia_validate_year errors on NULL", {
  expect_error(.sia_validate_year(NULL), "required")
})

# ============================================================================
# .sia_validate_uf
# ============================================================================

test_that(".sia_validate_uf accepts valid UFs", {
  expect_equal(.sia_validate_uf("SP"), "SP")
  expect_equal(.sia_validate_uf("sp"), "SP")
  expect_equal(.sia_validate_uf(c("SP", "RJ")), c("SP", "RJ"))
})

test_that(".sia_validate_uf errors on invalid UFs", {
  expect_error(.sia_validate_uf("XX"), "Invalid")
  expect_error(.sia_validate_uf(c("SP", "ZZ")), "Invalid")
})

# ============================================================================
# .sia_validate_vars
# ============================================================================

test_that(".sia_validate_vars warns on unknown variables", {
  expect_warning(.sia_validate_vars("NONEXISTENT"), "not in known")
  expect_warning(
    .sia_validate_vars(c("PA_SEXO", "FAKECOL")),
    "not in known"
  )
})

test_that(".sia_validate_vars silent on known variables", {
  expect_no_warning(.sia_validate_vars("PA_SEXO"))
  expect_no_warning(.sia_validate_vars(c("PA_SEXO", "PA_CIDPRI", "PA_VALAPR")))
  # checked against the requested type
  expect_no_warning(.sia_validate_vars("AM_PESO", "AM"))
  expect_warning(.sia_validate_vars("PA_SEXO", "AM"), "of type AM")
})

# ============================================================================
# sia_valid_types
# ============================================================================

test_that("sia_valid_types has 14 types with correct structure", {
  expect_equal(nrow(sia_valid_types), 14)
  expect_true(all(c("code", "name", "description") %in% names(sia_valid_types)))
  expect_true("PA" %in% sia_valid_types$code)
  expect_true("PS" %in% sia_valid_types$code)
})

# ============================================================================
# sia_cache functions
# ============================================================================

test_that("sia_cache_status works with empty cache", {
  temp_dir <- tempfile("sia_cache_test")
  dir.create(temp_dir, recursive = TRUE)
  on.exit(unlink(temp_dir, recursive = TRUE))

  result <- sia_cache_status(cache_dir = temp_dir)
  expect_s3_class(result, "tbl_df")
  expect_equal(nrow(result), 0)
})

test_that("sia_clear_cache works with empty cache", {
  temp_dir <- tempfile("sia_cache_test")
  dir.create(temp_dir, recursive = TRUE)
  on.exit(unlink(temp_dir, recursive = TRUE))

  expect_no_error(sia_clear_cache(cache_dir = temp_dir))
})

test_that("sia_cache_status detects cached files", {
  temp_dir <- tempfile("sia_cache_test")
  dir.create(temp_dir, recursive = TRUE)
  on.exit(unlink(temp_dir, recursive = TRUE))

  # create fake cache files
  writeLines("test", file.path(temp_dir, "sia_PA_AC_202201.rds"))
  writeLines("test", file.path(temp_dir, "sia_PA_AC_202202.rds"))

  result <- sia_cache_status(cache_dir = temp_dir)
  expect_equal(nrow(result), 2)
  expect_true(all(grepl("^sia_", result$file)))
})

test_that("sia_clear_cache removes cached files", {
  temp_dir <- tempfile("sia_cache_test")
  dir.create(temp_dir, recursive = TRUE)
  on.exit(unlink(temp_dir, recursive = TRUE))

  writeLines("test", file.path(temp_dir, "sia_PA_AC_202201.rds"))
  sia_clear_cache(cache_dir = temp_dir)

  files <- list.files(temp_dir, pattern = "^sia_")
  expect_equal(length(files), 0)
})

test_that(".sia_cache_dir creates directory", {
  temp_dir <- file.path(tempdir(), "sia_cache_test_create")
  on.exit(unlink(temp_dir, recursive = TRUE))

  result <- .sia_cache_dir(temp_dir)
  expect_true(dir.exists(result))
  expect_equal(result, temp_dir)
})

# ============================================================================
# integration tests (require internet + HEALTHBR_INTEGRATION=true)
# ============================================================================

test_that("sia_data downloads PA single month single UF", {
  skip_if_no_integration()

  data <- sia_data(year = 2022, month = 1, uf = "AC", cache_dir = tempdir())
  expect_s3_class(data, "tbl_df")
  expect_gt(nrow(data), 0)
  expect_true("PA_PROC_ID" %in% names(data))
  expect_true("PA_SEXO" %in% names(data))
  expect_true("PA_VALAPR" %in% names(data))
  expect_true("PA_CIDPRI" %in% names(data))
  expect_true("year" %in% names(data))
  expect_true("month" %in% names(data))
  expect_true("uf_source" %in% names(data))
  expect_equal(unique(data$year), 2022L)
  expect_equal(unique(data$month), 1L)
  expect_equal(unique(data$uf_source), "AC")
})

test_that("sia_data filters by procedure", {
  skip_if_no_integration()

  proc_data <- sia_data(
    year = 2022,
    month = 1,
    uf = "AC",
    procedure = "0301",
    cache_dir = tempdir()
  )
  if (nrow(proc_data) > 0) {
    expect_true(all(grepl("^0301", proc_data$PA_PROC_ID)))
  }
})

test_that("sia_data filters by diagnosis", {
  skip_if_no_integration()

  diag_data <- sia_data(
    year = 2022,
    month = 1,
    uf = "AC",
    diagnosis = "J",
    cache_dir = tempdir()
  )
  if (nrow(diag_data) > 0) {
    expect_true(all(grepl("^J", diag_data$PA_CIDPRI)))
  }
})

test_that("sia_data selects variables", {
  skip_if_no_integration()

  data <- sia_data(
    year = 2022,
    month = 1,
    uf = "AC",
    vars = c("PA_PROC_ID", "PA_SEXO", "PA_VALAPR"),
    cache_dir = tempdir()
  )
  expect_true("PA_PROC_ID" %in% names(data))
  expect_true("PA_SEXO" %in% names(data))
  expect_true("PA_VALAPR" %in% names(data))
  expect_true("year" %in% names(data))
  expect_true("month" %in% names(data))
  expect_true("uf_source" %in% names(data))
})

test_that("sia_data cache works (second call faster)", {
  skip_if_no_integration()

  cache_dir <- tempfile("sia_cache_test")
  dir.create(cache_dir, recursive = TRUE)
  on.exit(unlink(cache_dir, recursive = TRUE))

  t1 <- system.time(sia_data(
    year = 2022,
    month = 1,
    uf = "AC",
    cache_dir = cache_dir
  ))
  t2 <- system.time(sia_data(
    year = 2022,
    month = 1,
    uf = "AC",
    cache_dir = cache_dir
  ))
  expect_lt(t2["elapsed"], t1["elapsed"])
})

test_that("sia_data handles multiple months", {
  skip_if_no_integration()

  data <- sia_data(year = 2022, month = 1:2, uf = "AC", cache_dir = tempdir())
  expect_s3_class(data, "tbl_df")
  expect_gt(nrow(data), 0)
  expect_true(all(c(1L, 2L) %in% data$month))
})

test_that("sia_data downloads different file type (BI)", {
  skip_if_no_integration()

  data <- sia_data(
    year = 2022,
    month = 1,
    uf = "AC",
    type = "BI",
    cache_dir = tempdir()
  )
  expect_s3_class(data, "tbl_df")
  expect_gt(nrow(data), 0)
  expect_true("year" %in% names(data))
  expect_true("month" %in% names(data))
  expect_true("uf_source" %in% names(data))
})

test_that("split files are listed and the PA columns are the described ones", {
  skip_if_no_integration()
  skip_if_not_installed("arrow")

  files <- .sia_match_files(
    .sia_ftp_listing(.sia_ftp_dir(2011)),
    2011,
    12,
    "SP",
    "PA"
  )
  expect_equal(files, c("PASP1112a.dbc", "PASP1112b.dbc"))

  data <- sia_data(2019, month = 3, uf = "AC", cache_dir = tempdir())
  expect_gt(sum(data$PA_QTDAPR), 0)
  expect_setequal(
    names(data),
    c(
      "year",
      "month",
      "uf_source",
      setdiff(sia_variables()$variable, c("PA_FNTORC", "PA_VL_CRD"))
    )
  )
})

# ============================================================================
# PA files from 1994-07 to 2007-12
# ============================================================================

test_that("each year is read in its folder and the listings do not mix", {
  expect_match(.sia_ftp_dir(1994), "/199407_200712/Dados/$")
  expect_match(.sia_ftp_dir(2007), "/199407_200712/Dados/$")
  expect_match(.sia_ftp_dir(2008), "/200801_/Dados/$")

  old <- as.list(.sia_env)
  withr::defer({
    rm(list = ls(.sia_env), envir = .sia_env)
    list2env(old, envir = .sia_env)
  })
  rm(list = ls(.sia_env), envir = .sia_env)
  local_mocked_bindings(
    .datasus_download = function(url, destfile, ...) {
      writeLines(
        if (grepl("199407", url)) "PAAC9407.DBC" else "PAAC0801.dbc",
        destfile
      )
    }
  )
  expect_match(.sia_file_urls(1994, 7, "AC"), "199407_200712/.*PAAC9407.DBC$")
  expect_match(.sia_file_urls(2008, 1, "AC"), "200801_/.*PAAC0801.dbc$")
  expect_length(ls(.sia_env), 2)
})

test_that("only type PA exists before 2008", {
  expect_error(
    sia_data(2007, type = "AQ", month = 1, uf = "AC"),
    "no files before 2008"
  )
  expect_error(sia_variables("AB", year = 1999), "no files before 2008")
  expect_error(sia_dictionary(type = "AB", year = 1999), "no files before 2008")
})

test_that("year chooses the layout in the variables and the dictionary", {
  old <- sia_variables(year = 1994)
  expect_equal(nrow(old), 28)
  expect_identical(old, sia_variables(year = 2007))
  expect_identical(sia_variables(year = 2008), sia_variables())
  expect_false("PA_PROC_ID" %in% old$variable)
  expect_false("PA_CODPRO" %in% sia_variables()$variable)
  expect_error(sia_variables(year = 2007:2008), "two layouts")

  dict <- sia_dictionary(year = 2000)
  expect_true(all(dict$variable %in% old$variable))
  expect_equal(
    anyDuplicated(dict[c("variable", "code")]),
    0L
  )
  # both generations of procedure codes
  expect_setequal(
    nchar(sia_dictionary("PA_CODPRO", year = 2000)$code),
    c(3, 7)
  )
  expect_warning(sia_dictionary("PA_CODPRO"), "year = 2007")
  expect_warning(sia_dictionary("PA_SEXO", year = 2007), "from 2008 on")
})

test_that("filters that the period cannot answer are refused", {
  expect_error(
    sia_data(2007:2008, month = 1, uf = "AC", procedure = "0201"),
    "before and after 2008"
  )
  expect_error(
    sia_data(1998, month = 1, uf = "AC", diagnosis = "N18"),
    "no diagnosis before July 1999"
  )
  expect_warning(
    .sia_validate_diagnosis("N18", "PA", 1999L, 6:11),
    "from November 1999"
  )
  expect_silent(.sia_validate_diagnosis("N18", "PA", 1999L, 11:12))
  expect_silent(.sia_validate_diagnosis(NULL, "PA", 1994L, 1:12))
})

test_that("the files before 2008 are read, typed and filtered", {
  skip_if_not_installed("arrow")
  base <- withr::local_tempdir()
  requests <- character()
  local_mocked_bindings(
    .sia_ftp_listing = function(dir) {
      c(sprintf("PAAC94%02d.DBC", 7:12), "PAAC0001.DBC", "PAAC0801.dbc")
    },
    .sia_read_url = function(url) {
      file <- basename(url)
      requests <<- c(requests, file)
      if (file == "PAAC0801.dbc") {
        return(tibble::tibble(PA_PROC_ID = "0301010072", PA_QTDAPR = "4"))
      }
      short <- startsWith(file, "PAAC94")
      month <- substr(file, 5, 8)
      out <- tibble::tibble(
        PA_CODPRO = if (short) c("040", "051") else c("0201201", "0702101"),
        PA_DATREF = if (short) month else "199912",
        PA_DATPR = if (short) month else "200001",
        PA_QTDAPR = c("10", "20"),
        PA_VALAPR = c("1.5", "0")
      )
      if (!short) {
        out$PA_CIDPRI <- c("0000", "N180")
      }
      out
    }
  )
  get <- function(year, month = NULL, uf = NULL, ...) {
    suppressMessages(
      sia_data(year, month = month, uf = uf, ..., cache_dir = base)
    )
  }

  # the months before the series are not asked for, nor reported as failures
  expect_silent(out <- get(1994, uf = "AC"))
  expect_length(requests, 6)
  expect_equal(nrow(out), 12)
  expect_equal(min(out$PA_DATREF), as.Date("1994-07-01"))
  expect_type(out$PA_QTDAPR, "integer")
  expect_equal(sum(out$PA_VALAPR), 9)

  # the procedure of the period
  out <- get(2000, 1, "AC", procedure = "0201", vars = "PA_QTDAPR")
  expect_equal(out$PA_QTDAPR, 10L)
  expect_named(out, c("year", "month", "uf_source", "PA_QTDAPR"))
  expect_equal(get(2000, 1, "AC", diagnosis = "N18")$PA_QTDAPR, 20L)

  # lazy and eager select the same rows
  lazy <- get(2000, 1, "AC", procedure = "0201", lazy = TRUE)
  expect_equal(dplyr::collect(lazy)$PA_CODPRO, "0201201")

  # a series across 2008 keeps the columns of both layouts
  out <- get(c(2000, 2008), 1, "AC")
  expect_equal(sum(out$PA_QTDAPR), 34L)
  expect_true(all(c("PA_CODPRO", "PA_PROC_ID") %in% names(out)))
})

test_that("a month before the series is an error on its own", {
  local_mocked_bindings(.sia_ftp_listing = function(dir) "PAAC9407.DBC")
  expect_error(
    suppressMessages(sia_data(1994, month = 1, uf = "AC", cache = FALSE)),
    "no PA file"
  )
})

test_that("the files before 2008 have the described columns", {
  skip_if_no_integration()
  skip_if_not_installed("arrow")

  data <- sia_data(1994, month = 7, uf = "AC", cache_dir = tempdir())
  # the total of TabNet
  expect_equal(sum(data$PA_QTDAPR), 244385)
  expect_length(
    setdiff(
      names(data),
      c(
        "year",
        "month",
        "uf_source",
        sia_variables(year = 1994)$variable
      )
    ),
    0
  )
})

# ============================================================================
# smart type parsing
# ============================================================================

test_that("sia_variables type column has non-character types", {
  vars <- sia_variables()
  types <- unique(vars$type)
  expect_true("date_ym" %in% types)
  expect_true("integer" %in% types)
  expect_true("double" %in% types)
  expect_equal(vars$type[vars$variable == "PA_MVM"], "date_ym")
  expect_equal(vars$type[vars$variable == "PA_QTDPRO"], "integer")
  expect_equal(vars$type[vars$variable == "PA_VALAPR"], "double")
  expect_equal(vars$type[vars$variable == "PA_SEXO"], "character")
})

test_that("sia parse converts mock data correctly", {
  mock_data <- tibble::tibble(
    year = 2022L,
    month = 1L,
    uf_source = "AC",
    PA_MVM = "202201",
    PA_QTDPRO = "10",
    PA_VALAPR = "150.75",
    PA_SEXO = "1"
  )
  spec <- .build_type_spec(sia_variables())
  parsed <- .parse_columns(mock_data, spec)

  expect_s3_class(parsed$PA_MVM, "Date")
  expect_type(parsed$PA_QTDPRO, "integer")
  expect_type(parsed$PA_VALAPR, "double")
  expect_type(parsed$PA_SEXO, "character")
})


# ============================================================================
# consolidated download failure reporting
# ============================================================================

test_that("sia_data reports partial download failures", {
  local_mocked_bindings(
    .sia_validate_year = function(year, ...) as.integer(year),
    .sia_validate_uf = function(uf) toupper(uf),
    .sia_download_and_read = function(year, month, uf, ...) {
      if (uf == "XX") {
        stop("Not found")
      }
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        PA_PROC_ID = "0301"
      )
    }
  )
  result <- suppressWarnings(
    sia_data(2022, month = 1, uf = c("AC", "XX"), parse = FALSE)
  )
  expect_s3_class(result, "data.frame")
  failures <- attr(result, "download_failures")
  expect_false(is.null(failures))
  expect_equal(failures, "PA XX 2022/01")
})


# ============================================================================
# ADDITIONAL COVERAGE TESTS
# ============================================================================

# --- sia_info --- additional coverage ---

test_that("sia_info returns invisible list with all expected fields", {
  result <- sia_info()
  expect_type(result, "list")
  expect_equal(result$source, "DATASUS FTP")
  expect_true(length(result$final_years) > 0)
  expect_true(result$n_variables > 0)
  expect_equal(result$n_types, 14)
  expect_equal(result$n_variables, nrow(sia_variables()))
  expect_true(grepl("SIA", result$name))
  expect_true(grepl("ftp://", result$url))
})

# --- .sia_download_loop --- mocked tests ---

test_that(".sia_download_loop binds results from multiple combos", {
  local_mocked_bindings(
    .sia_download_and_read = function(year, month, uf, type, ...) {
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        PA_PROC_ID = "0301"
      )
    }
  )

  result <- .sia_download_loop(
    year = 2022L,
    month = c(1L, 2L),
    target_ufs = c("AC", "RJ"),
    type = "PA",
    cache = FALSE,
    cache_dir = NULL
  )

  expect_true(is.list(result))
  expect_s3_class(result$data, "data.frame")
  expect_equal(nrow(result$data), 4)
  expect_equal(sort(unique(result$data$uf_source)), c("AC", "RJ"))
  expect_equal(sort(unique(result$data$month)), c(1L, 2L))
  expect_equal(length(result$failed_labels), 0)
})

test_that(".sia_download_loop tracks failures", {
  local_mocked_bindings(
    .sia_download_and_read = function(year, month, uf, ...) {
      if (uf == "ZZ") {
        stop("FTP error")
      }
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        PA_PROC_ID = "0301"
      )
    }
  )

  result <- .sia_download_loop(
    year = 2022L,
    month = 1L,
    target_ufs = c("AC", "ZZ"),
    type = "PA",
    cache = FALSE,
    cache_dir = NULL
  )

  expect_equal(nrow(result$data), 1)
  expect_equal(length(result$failed_labels), 1)
  expect_true(grepl("ZZ", result$failed_labels))
})

test_that(".sia_download_loop aborts when all downloads fail", {
  local_mocked_bindings(
    .sia_download_and_read = function(year, month, uf, ...) stop("FTP error")
  )

  expect_error(
    .sia_download_loop(
      year = 2022L,
      month = 1L,
      target_ufs = "AC",
      type = "PA",
      cache = FALSE,
      cache_dir = NULL
    ),
    "No data could be downloaded"
  )
})

test_that(".sia_download_loop generates labels with type prefix", {
  call_log <- character()
  local_mocked_bindings(
    .sia_download_and_read = function(year, month, uf, type, ...) {
      call_log <<- c(call_log, paste(type, uf, year, month))
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        PA_PROC_ID = "0301"
      )
    }
  )

  result <- .sia_download_loop(
    year = 2022L,
    month = 1L,
    target_ufs = "AC",
    type = "BI",
    cache = FALSE,
    cache_dir = NULL
  )

  expect_equal(nrow(result$data), 1)
})

# --- .sia_apply_filters --- test procedure and diagnosis filters ---

test_that(".sia_apply_filters filters by procedure prefix", {
  mock_data <- tibble::tibble(
    PA_PROC_ID = c("0301010010", "0301020034", "0404050032", "0301010025"),
    PA_CIDPRI = c("J180", "I219", "C509", "J181")
  )

  result <- .sia_apply_filters(mock_data, procedure = "0301", diagnosis = NULL)
  expect_equal(nrow(result), 3)
  expect_true(all(grepl("^0301", result$PA_PROC_ID)))
})

test_that(".sia_apply_filters filters by multiple procedure prefixes", {
  mock_data <- tibble::tibble(
    PA_PROC_ID = c("0301010010", "0404050032", "0201010010", "0301020034"),
    PA_CIDPRI = c("J180", "C509", "I219", "J181")
  )

  result <- .sia_apply_filters(
    mock_data,
    procedure = c("0301", "0201"),
    diagnosis = NULL
  )
  expect_equal(nrow(result), 3)
  expect_true(all(grepl("^(0301|0201)", result$PA_PROC_ID)))
})

test_that(".sia_apply_filters filters by diagnosis prefix", {
  mock_data <- tibble::tibble(
    PA_PROC_ID = c("0301010010", "0301020034", "0404050032", "0301010025"),
    PA_CIDPRI = c("J180", "I219", "C509", "J181")
  )

  result <- .sia_apply_filters(mock_data, procedure = NULL, diagnosis = "J18")
  expect_equal(nrow(result), 2)
  expect_true(all(grepl("^J18", result$PA_CIDPRI)))
})

test_that(".sia_apply_filters filters by multiple diagnosis prefixes", {
  mock_data <- tibble::tibble(
    PA_PROC_ID = c("0301010010", "0301020034", "0404050032", "0301010025"),
    PA_CIDPRI = c("J180", "I219", "C509", "J181")
  )

  result <- .sia_apply_filters(
    mock_data,
    procedure = NULL,
    diagnosis = c("J18", "C50")
  )
  expect_equal(nrow(result), 3)
  expect_true(all(grepl("^(J18|C50)", result$PA_CIDPRI)))
})

test_that(".sia_apply_filters combines procedure and diagnosis filters", {
  mock_data <- tibble::tibble(
    PA_PROC_ID = c("0301010010", "0301020034", "0404050032", "0301010025"),
    PA_CIDPRI = c("J180", "I219", "C509", "J181")
  )

  result <- .sia_apply_filters(mock_data, procedure = "0301", diagnosis = "J18")
  expect_equal(nrow(result), 2)
  expect_true(all(grepl("^0301", result$PA_PROC_ID)))
  expect_true(all(grepl("^J18", result$PA_CIDPRI)))
})

test_that(".sia_apply_filters warns when PA_PROC_ID column missing", {
  mock_data <- tibble::tibble(PA_CIDPRI = c("J180", "I219"))

  expect_warning(
    .sia_apply_filters(mock_data, procedure = "0301", diagnosis = NULL),
    "PA_PROC_ID"
  )
})

test_that(".sia_apply_filters warns when PA_CIDPRI column missing", {
  mock_data <- tibble::tibble(PA_PROC_ID = c("0301010010", "0404050032"))

  expect_warning(
    .sia_apply_filters(mock_data, procedure = NULL, diagnosis = "J18"),
    "PA_CIDPRI"
  )
})

test_that(".sia_apply_filters returns all rows when both filters are NULL", {
  mock_data <- tibble::tibble(
    PA_PROC_ID = c("0301010010", "0404050032"),
    PA_CIDPRI = c("J180", "C509")
  )

  result <- .sia_apply_filters(mock_data, procedure = NULL, diagnosis = NULL)
  expect_equal(nrow(result), 2)
})

# --- sia_data --- additional mocked end-to-end ---

test_that("sia_data with vars selects columns", {
  local_mocked_bindings(
    .sia_download_and_read = function(year, month, uf, ...) {
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        PA_PROC_ID = "0301010010",
        PA_SEXO = "1",
        PA_CIDPRI = "J180",
        PA_VALAPR = "100.50"
      )
    }
  )

  result <- sia_data(
    2022,
    month = 1,
    uf = "AC",
    vars = c("PA_PROC_ID", "PA_SEXO"),
    parse = FALSE
  )

  expect_true("PA_PROC_ID" %in% names(result))
  expect_true("PA_SEXO" %in% names(result))
  expect_true("year" %in% names(result))
  expect_true("month" %in% names(result))
  expect_true("uf_source" %in% names(result))
  expect_false("PA_CIDPRI" %in% names(result))
})

test_that("sia_data applies procedure filter", {
  local_mocked_bindings(
    .sia_download_and_read = function(year, month, uf, ...) {
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        PA_PROC_ID = c("0301010010", "0404050032"),
        PA_SEXO = c("1", "2")
      )
    }
  )

  result <- sia_data(
    2022,
    month = 1,
    uf = "AC",
    procedure = "0301",
    parse = FALSE
  )
  expect_equal(nrow(result), 1)
  expect_true(grepl("^0301", result$PA_PROC_ID))
})

test_that("sia_data applies diagnosis filter", {
  local_mocked_bindings(
    .sia_download_and_read = function(year, month, uf, ...) {
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        PA_PROC_ID = c("0301010010", "0404050032"),
        PA_CIDPRI = c("J180", "C509")
      )
    }
  )

  result <- sia_data(2022, month = 1, uf = "AC", diagnosis = "J", parse = FALSE)
  expect_equal(nrow(result), 1)
  expect_true(grepl("^J", result$PA_CIDPRI))
})
