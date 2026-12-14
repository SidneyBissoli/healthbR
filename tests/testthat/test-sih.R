# tests for SIH module functions

# ============================================================================
# sih_years
# ============================================================================

test_that("sih_years returns integer vector", {
  years <- sih_years()
  expect_type(years, "integer")
  expect_gt(length(years), 0)
  expect_true(2022L %in% years)
  expect_true(2008L %in% years)
  # 1992-2007 come from the healthbr-data mirror (0.4.0.9000)
  expect_true(1998L %in% years)
  expect_true(1992L %in% years)
  expect_false(1991L %in% years)
})

test_that("sih_years filters by status", {
  final <- sih_years("final")
  prelim <- sih_years("preliminary")
  all_years <- sih_years("all")

  expect_true(length(all_years) > length(final))
  expect_true(length(all_years) == length(final) + length(prelim))
  expect_true(all(final %in% all_years))
  expect_true(all(prelim %in% all_years))
})

test_that("sih_years errors on invalid status", {
  expect_error(sih_years("invalid"))
})

# ============================================================================
# sih_info
# ============================================================================

test_that("sih_info returns expected structure", {
  info <- sih_info()

  expect_type(info, "list")
  expect_true("name" %in% names(info))
  expect_true("source" %in% names(info))
  expect_true("final_years" %in% names(info))
  expect_true("preliminary_years" %in% names(info))
  expect_true("n_variables" %in% names(info))
})

# ============================================================================
# sih_variables
# ============================================================================

test_that("sih_variables returns tibble with expected columns", {
  vars <- sih_variables()
  expect_s3_class(vars, "tbl_df")
  expect_true(all(
    c("variable", "description", "type", "section") %in% names(vars)
  ))
  expect_gt(nrow(vars), 0)
  expect_true("DIAG_PRINC" %in% vars$variable)
  expect_true("SEXO" %in% vars$variable)
  expect_true("MORTE" %in% vars$variable)
  expect_true("VAL_TOT" %in% vars$variable)
})

test_that("sih_variables has key variables present", {
  vars <- sih_variables()
  key_vars <- c(
    "N_AIH",
    "DIAG_PRINC",
    "DT_INTER",
    "DT_SAIDA",
    "MUNIC_RES",
    "SEXO",
    "IDADE",
    "MORTE",
    "VAL_TOT"
  )
  for (v in key_vars) {
    expect_true(v %in% vars$variable, info = paste(v, "missing"))
  }
})

test_that("sih_variables search works", {
  diag_vars <- sih_variables(search = "diag")
  expect_gt(nrow(diag_vars), 0)
})

test_that("sih_variables search is accent-insensitive", {
  result_accent <- sih_variables(search = "interna\u00e7\u00e3o")
  result_plain <- sih_variables(search = "internacao")
  expect_equal(nrow(result_accent), nrow(result_plain))
})

test_that("sih_variables search returns empty tibble for no match", {
  result <- sih_variables(search = "zzzznonexistent")
  expect_s3_class(result, "tbl_df")
  expect_equal(nrow(result), 0)
})

test_that("sih_variables has expected sections", {
  vars <- sih_variables()
  sections <- unique(vars$section)
  expect_true("identificacao" %in% sections)
  expect_true("paciente" %in% sections)
  expect_true("clinica" %in% sections)
  expect_true("procedimento" %in% sections)
  expect_true("internacao" %in% sections)
  expect_true("hospital" %in% sections)
  expect_true("desfecho" %in% sections)
  expect_true("financeiro" %in% sections)
})

# ============================================================================
# sih_dictionary
# ============================================================================

test_that("sih_dictionary returns tibble with expected columns", {
  dict <- sih_dictionary()
  expect_s3_class(dict, "tbl_df")
  expect_true(all(
    c("variable", "description", "code", "label") %in% names(dict)
  ))
  expect_gt(nrow(dict), 0)
})

test_that("sih_dictionary filters by variable", {
  sexo <- sih_dictionary("SEXO")
  expect_true(all(sexo$variable == "SEXO"))
  expect_true("Masculino" %in% sexo$label)
  expect_true("Feminino" %in% sexo$label)
})

test_that("sih_dictionary case insensitive", {
  car_lower <- sih_dictionary("car_int")
  car_upper <- sih_dictionary("CAR_INT")
  expect_equal(nrow(car_lower), nrow(car_upper))
})

test_that("sih_dictionary warns on unknown variable", {
  expect_warning(sih_dictionary("NONEXISTENT"), "not found")
})

test_that("sih_dictionary has key variables", {
  dict <- sih_dictionary()
  dict_vars <- unique(dict$variable)
  expect_true("SEXO" %in% dict_vars)
  expect_true("RACA_COR" %in% dict_vars)
  expect_true("CAR_INT" %in% dict_vars)
  expect_true("COMPLEX" %in% dict_vars)
  expect_true("MORTE" %in% dict_vars)
  expect_true("IDENT" %in% dict_vars)
  expect_true("COD_IDADE" %in% dict_vars)
  expect_true("ESPEC" %in% dict_vars)
})

test_that("sih_dictionary SEXO has SIH-specific codes", {
  sexo <- sih_dictionary("SEXO")
  expect_true("0" %in% sexo$code)
  expect_true("1" %in% sexo$code)
  expect_true("3" %in% sexo$code)
  expect_true("Ignorado" %in% sexo$label)
})

test_that("sih_dictionary CAR_INT has correct categories", {
  car <- sih_dictionary("CAR_INT")
  expect_equal(nrow(car), 6)
  expect_true("Eletiva" %in% car$label)
  expect_true("Urg\u00eancia" %in% car$label)
})

test_that("sih_dictionary COMPLEX has correct categories", {
  complex <- sih_dictionary("COMPLEX")
  expect_equal(nrow(complex), 3)
  expect_true("Alta complexidade" %in% complex$label)
  expect_true("M\u00e9dia complexidade" %in% complex$label)
})

# ============================================================================
# .sih_build_ftp_url
# ============================================================================

test_that(".sih_build_ftp_url constructs correct URL with YYMM", {
  url <- .sih_build_ftp_url(2022, 1, "RJ")
  expect_match(url, "SIHSUS/200801_/Dados/RDRJ2201\\.dbc$")
  expect_match(url, "^ftp://ftp\\.datasus\\.gov\\.br/")
})

test_that(".sih_build_ftp_url handles various year/month combos", {
  url1 <- .sih_build_ftp_url(2008, 12, "AC")
  expect_match(url1, "RDAC0812\\.dbc$")

  url2 <- .sih_build_ftp_url(2015, 6, "SP")
  expect_match(url2, "RDSP1506\\.dbc$")

  url3 <- .sih_build_ftp_url(2023, 1, "TO")
  expect_match(url3, "RDTO2301\\.dbc$")
})

test_that(".sih_build_ftp_url errors on pre-2008", {
  expect_error(.sih_build_ftp_url(2007, 1, "SP"), "not supported")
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
# .sih_validate_year
# ============================================================================

test_that(".sih_validate_year accepts valid years", {
  expect_equal(.sih_validate_year(2022), 2022L)
  expect_equal(.sih_validate_year(c(2020, 2021)), c(2020L, 2021L))
})

test_that(".sih_validate_year errors on invalid years", {
  expect_equal(.sih_validate_year(2007), 2007L) # 1992-2007: mirror only (0.4.0.9000)
  expect_error(.sih_validate_year(1991), "not available")
  expect_error(.sih_validate_year(2050), "not available")
})

test_that(".sih_validate_year errors on NULL", {
  expect_error(.sih_validate_year(NULL), "required")
})

# ============================================================================
# .sih_validate_uf
# ============================================================================

test_that(".sih_validate_uf accepts valid UFs", {
  expect_equal(.sih_validate_uf("SP"), "SP")
  expect_equal(.sih_validate_uf("sp"), "SP")
  expect_equal(.sih_validate_uf(c("SP", "RJ")), c("SP", "RJ"))
})

test_that(".sih_validate_uf errors on invalid UFs", {
  expect_error(.sih_validate_uf("XX"), "Invalid")
  expect_error(.sih_validate_uf(c("SP", "ZZ")), "Invalid")
})

# ============================================================================
# .sih_validate_vars
# ============================================================================

test_that(".sih_validate_vars warns on unknown variables", {
  expect_warning(.sih_validate_vars("NONEXISTENT"), "not in known")
  expect_warning(
    .sih_validate_vars(c("SEXO", "FAKECOL")),
    "not in known"
  )
})

test_that(".sih_validate_vars silent on known variables", {
  expect_no_warning(.sih_validate_vars("SEXO"))
  expect_no_warning(.sih_validate_vars(c("SEXO", "DIAG_PRINC", "MORTE")))
})

# ============================================================================
# sih_cache functions
# ============================================================================

test_that("sih_cache_status works with empty cache", {
  temp_dir <- tempfile("sih_cache_test")
  dir.create(temp_dir, recursive = TRUE)
  on.exit(unlink(temp_dir, recursive = TRUE))

  result <- sih_cache_status(cache_dir = temp_dir)
  expect_s3_class(result, "tbl_df")
  expect_equal(nrow(result), 0)
})

test_that("sih_clear_cache works with empty cache", {
  temp_dir <- tempfile("sih_cache_test")
  dir.create(temp_dir, recursive = TRUE)
  on.exit(unlink(temp_dir, recursive = TRUE))

  expect_no_error(sih_clear_cache(cache_dir = temp_dir))
})

test_that(".sih_cache_dir creates directory", {
  temp_dir <- file.path(tempdir(), "sih_cache_test_create")
  on.exit(unlink(temp_dir, recursive = TRUE))

  result <- .sih_cache_dir(temp_dir)
  expect_true(dir.exists(result))
  expect_equal(result, temp_dir)
})

# ============================================================================
# integration tests (require internet + HEALTHBR_INTEGRATION=true)
# ============================================================================

test_that("sih_data downloads single month single UF", {
  skip_if_no_integration()

  data <- sih_data(year = 2022, month = 1, uf = "AC", cache_dir = tempdir())
  expect_s3_class(data, "tbl_df")
  expect_gt(nrow(data), 0)
  expect_true("DIAG_PRINC" %in% names(data))
  expect_true("SEXO" %in% names(data))
  expect_true("VAL_TOT" %in% names(data))
  expect_true("MUNIC_RES" %in% names(data))
  expect_true("year" %in% names(data))
  expect_true("month" %in% names(data))
  expect_true("uf_source" %in% names(data))
  expect_equal(unique(data$year), 2022L)
  expect_equal(unique(data$month), 1L)
  expect_equal(unique(data$uf_source), "AC")
})

test_that("sih_data filters by diagnosis", {
  skip_if_no_integration()

  diag_data <- sih_data(
    year = 2022,
    month = 1,
    uf = "AC",
    diagnosis = "I21",
    cache_dir = tempdir()
  )
  if (nrow(diag_data) > 0) {
    expect_true(all(grepl("^I21", diag_data$DIAG_PRINC)))
  }
})

test_that("sih_data selects variables (month always kept)", {
  skip_if_no_integration()

  data <- sih_data(
    year = 2022,
    month = 1,
    uf = "AC",
    vars = c("DIAG_PRINC", "SEXO", "VAL_TOT"),
    cache_dir = tempdir()
  )
  expect_true("DIAG_PRINC" %in% names(data))
  expect_true("SEXO" %in% names(data))
  expect_true("VAL_TOT" %in% names(data))
  expect_true("year" %in% names(data))
  expect_true("month" %in% names(data))
  expect_true("uf_source" %in% names(data))
})

test_that("sih_data cache works (second call faster)", {
  skip_if_no_integration()

  cache_dir <- tempfile("sih_cache_test")
  dir.create(cache_dir, recursive = TRUE)
  on.exit(unlink(cache_dir, recursive = TRUE))

  t1 <- system.time(sih_data(
    year = 2022,
    month = 1,
    uf = "AC",
    cache_dir = cache_dir
  ))
  t2 <- system.time(sih_data(
    year = 2022,
    month = 1,
    uf = "AC",
    cache_dir = cache_dir
  ))
  expect_lt(t2["elapsed"], t1["elapsed"])
})

test_that("sih_data handles multiple months", {
  skip_if_no_integration()

  data <- sih_data(year = 2022, month = 1:2, uf = "AC", cache_dir = tempdir())
  expect_s3_class(data, "tbl_df")
  expect_gt(nrow(data), 0)
  expect_true(all(c(1L, 2L) %in% data$month))
})

# ============================================================================
# smart type parsing
# ============================================================================

test_that("sih_variables type column has non-character types", {
  vars <- sih_variables()
  types <- unique(vars$type)
  expect_true("date_ymd" %in% types)
  expect_true("integer" %in% types)
  expect_true("double" %in% types)
  expect_equal(vars$type[vars$variable == "DT_INTER"], "date_ymd")
  expect_equal(vars$type[vars$variable == "VAL_TOT"], "double")
  expect_equal(vars$type[vars$variable == "DIAS_PERM"], "integer")
  expect_equal(vars$type[vars$variable == "SEXO"], "character")
})

test_that("sih parse converts mock data correctly", {
  mock_data <- tibble::tibble(
    year = 2022L,
    month = 1L,
    uf_source = "AC",
    DT_INTER = "20220115",
    VAL_TOT = "1500.50",
    DIAS_PERM = "5",
    SEXO = "1"
  )
  spec <- .build_type_spec(sih_variables_metadata)
  parsed <- .parse_columns(mock_data, spec)

  expect_s3_class(parsed$DT_INTER, "Date")
  expect_type(parsed$VAL_TOT, "double")
  expect_type(parsed$DIAS_PERM, "integer")
  expect_type(parsed$SEXO, "character")
})


# ============================================================================
# consolidated download failure reporting
# ============================================================================

test_that("sih_data reports partial download failures", {
  local_mocked_bindings(
    .sih_validate_year = function(year, ...) as.integer(year),
    .sih_validate_uf = function(uf) toupper(uf),
    .sih_download_and_read = function(year, month, uf, ...) {
      if (uf == "XX") {
        stop("Not found")
      }
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        DIAG_PRINC = "I21"
      )
    }
  )
  result <- suppressWarnings(
    sih_data(
      2022,
      source = "datasus",
      month = 1,
      uf = c("AC", "XX"),
      parse = FALSE
    )
  )
  expect_s3_class(result, "data.frame")
  failures <- attr(result, "download_failures")
  expect_false(is.null(failures))
  expect_equal(failures, "XX 2022/01")
})


# ============================================================================
# ADDITIONAL COVERAGE TESTS
# ============================================================================

# --- sih_info --- additional coverage ---

test_that("sih_info returns invisible list with all expected fields", {
  result <- sih_info()
  expect_type(result, "list")
  expect_equal(result$source, "healthbr-data R2 (Parquet) + DATASUS FTP")
  expect_true(length(result$final_years) > 0)
  expect_true(result$n_variables > 0)
  expect_true(grepl("SIH", result$name))
  expect_true(grepl("ftp://", result$url))
})

# --- .sih_download_loop --- mocked tests ---

test_that(".sih_download_loop binds results from multiple combos", {
  local_mocked_bindings(
    .sih_download_and_read = function(year, month, uf, ...) {
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        DIAG_PRINC = "I21",
        SEXO = "1"
      )
    }
  )

  result <- .sih_download_loop(
    year = 2022L,
    month = c(1L, 2L),
    target_ufs = c("AC", "RJ"),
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

test_that(".sih_download_loop tracks failures", {
  local_mocked_bindings(
    .sih_download_and_read = function(year, month, uf, ...) {
      if (uf == "ZZ") {
        stop("FTP error")
      }
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        DIAG_PRINC = "I21"
      )
    }
  )

  result <- .sih_download_loop(
    year = 2022L,
    month = 1L,
    target_ufs = c("AC", "ZZ"),
    cache = FALSE,
    cache_dir = NULL
  )

  expect_equal(nrow(result$data), 1)
  expect_equal(length(result$failed_labels), 1)
  expect_true(grepl("ZZ", result$failed_labels))
})

test_that(".sih_download_loop aborts when all downloads fail", {
  local_mocked_bindings(
    .sih_download_and_read = function(year, month, uf, ...) stop("FTP error")
  )

  expect_error(
    .sih_download_loop(
      year = 2022L,
      month = 1L,
      target_ufs = "AC",
      cache = FALSE,
      cache_dir = NULL
    ),
    "No data could be downloaded"
  )
})

test_that(".sih_download_loop with multiple years and months", {
  local_mocked_bindings(
    .sih_download_and_read = function(year, month, uf, ...) {
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        DIAG_PRINC = "I21"
      )
    }
  )

  result <- .sih_download_loop(
    year = c(2020L, 2021L),
    month = c(1L, 6L),
    target_ufs = "AC",
    cache = FALSE,
    cache_dir = NULL
  )

  expect_equal(nrow(result$data), 4)
  expect_equal(sort(unique(result$data$year)), c(2020L, 2021L))
  expect_equal(sort(unique(result$data$month)), c(1L, 6L))
})

test_that(".sih_download_loop single combo does not print progress message", {
  local_mocked_bindings(
    .sih_download_and_read = function(year, month, uf, ...) {
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        DIAG_PRINC = "I21"
      )
    }
  )

  # Single combination should not trigger the "Downloading N file(s)" message
  result <- .sih_download_loop(
    year = 2022L,
    month = 6L,
    target_ufs = "SP",
    cache = FALSE,
    cache_dir = NULL
  )

  expect_equal(nrow(result$data), 1)
  expect_equal(result$data$uf_source, "SP")
  expect_equal(result$data$month, 6L)
})

# --- sih_data --- diagnosis filter ---

test_that("sih_data applies diagnosis filter via mock", {
  local_mocked_bindings(
    .sih_download_and_read = function(year, month, uf, ...) {
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        DIAG_PRINC = c("I210", "J180", "C509", "I219"),
        SEXO = rep("1", 4)
      )
    }
  )

  result <- sih_data(
    2022,
    source = "datasus",
    month = 1,
    uf = "AC",
    diagnosis = "I21",
    parse = FALSE
  )
  expect_equal(nrow(result), 2)
  expect_true(all(grepl("^I21", result$DIAG_PRINC)))
})

test_that("sih_data with multiple diagnosis codes", {
  local_mocked_bindings(
    .sih_download_and_read = function(year, month, uf, ...) {
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        DIAG_PRINC = c("I210", "J180", "C509", "I219"),
        SEXO = rep("1", 4)
      )
    }
  )

  result <- sih_data(
    2022,
    source = "datasus",
    month = 1,
    uf = "AC",
    diagnosis = c("I21", "J18"),
    parse = FALSE
  )
  expect_equal(nrow(result), 3)
  expect_true(all(grepl("^(I21|J18)", result$DIAG_PRINC)))
})

test_that("sih_data warns when DIAG_PRINC column missing for diagnosis filter", {
  local_mocked_bindings(
    .sih_download_and_read = function(year, month, uf, ...) {
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        SEXO = "1"
      )
    }
  )

  expect_warning(
    sih_data(
      2022,
      source = "datasus",
      month = 1,
      uf = "AC",
      diagnosis = "I21",
      parse = FALSE
    ),
    "DIAG_PRINC"
  )
})

test_that("sih_data with vars selects columns", {
  local_mocked_bindings(
    .sih_download_and_read = function(year, month, uf, ...) {
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        DIAG_PRINC = "I210",
        SEXO = "1",
        VAL_TOT = "1500.50",
        MORTE = "0",
        MUNIC_RES = "120040"
      )
    }
  )

  result <- sih_data(
    2022,
    source = "datasus",
    month = 1,
    uf = "AC",
    vars = c("DIAG_PRINC", "SEXO"),
    parse = FALSE
  )

  expect_true("DIAG_PRINC" %in% names(result))
  expect_true("SEXO" %in% names(result))
  expect_true("year" %in% names(result))
  expect_true("month" %in% names(result))
  expect_true("uf_source" %in% names(result))
  expect_false("VAL_TOT" %in% names(result))
  expect_false("MORTE" %in% names(result))
})

test_that("sih_data parse=TRUE converts types via mock", {
  local_mocked_bindings(
    .sih_download_and_read = function(year, month, uf, ...) {
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        DT_INTER = "20220115",
        VAL_TOT = "1500.50",
        DIAS_PERM = "5",
        SEXO = "1"
      )
    }
  )

  result <- sih_data(
    2022,
    source = "datasus",
    month = 1,
    uf = "AC",
    parse = TRUE
  )
  expect_s3_class(result$DT_INTER, "Date")
  expect_type(result$VAL_TOT, "double")
  expect_type(result$DIAS_PERM, "integer")
  expect_type(result$SEXO, "character")
})

# --- open competences (DATASUS rewrites each file for ~13 months) ---

test_that(".sih_competence_open covers the last 14 competences", {
  today <- as.Date("2026-12-14")
  expect_true(.sih_competence_open(2026, 12, today))
  expect_true(.sih_competence_open(2025, 11, today))
  expect_true(.sih_competence_open(2025, 10, today))
  expect_false(.sih_competence_open(2025, 9, today))
  expect_false(.sih_competence_open(2008, 1, today))
  expect_equal(
    .sih_competence_open(c(2025, 2025), c(9, 10), today),
    c(FALSE, TRUE)
  )
})

test_that(".sih_download_and_read never serves an open competence from cache", {
  skip_if_not_installed("arrow")
  cache <- withr::local_tempdir()
  reads <- 0
  local_mocked_bindings(
    .datasus_download = function(url, dest, ...) {
      writeBin(as.raw(rep(1L, 200L)), dest)
    },
    .read_dbc = function(...) {
      reads <<- reads + 1
      tibble::tibble(N_AIH = as.character(reads))
    }
  )
  now <- Sys.Date()
  y <- as.integer(format(now, "%Y"))
  m <- as.integer(format(now, "%m"))

  first <- suppressMessages(.sih_download_and_read(y, m, "AC", TRUE, cache))
  second <- suppressMessages(.sih_download_and_read(y, m, "AC", TRUE, cache))
  expect_equal(reads, 2)
  expect_equal(second$N_AIH, "2")
  expect_true(.cache_is_preliminary(
    cache,
    "sih_data",
    .sih_cache_keys("AC", y, m)
  ))
})

test_that(".sih_download_and_read serves a closed competence from cache", {
  skip_if_not_installed("arrow")
  cache <- withr::local_tempdir()
  reads <- 0
  local_mocked_bindings(
    .datasus_download = function(url, dest, ...) {
      writeBin(as.raw(rep(1L, 200L)), dest)
    },
    .read_dbc = function(...) {
      reads <<- reads + 1
      tibble::tibble(N_AIH = as.character(reads))
    }
  )
  suppressMessages(.sih_download_and_read(2010, 2, "AC", TRUE, cache))
  again <- suppressMessages(.sih_download_and_read(2010, 2, "AC", TRUE, cache))
  expect_equal(reads, 1)
  expect_equal(again$N_AIH, "1")
})

test_that(".sih_download_and_read reads again a partition cached while open", {
  skip_if_not_installed("arrow")
  cache <- withr::local_tempdir()
  .cache_append_partitioned(
    tibble::tibble(year = 2010L, month = 2L, uf_source = "AC", N_AIH = "old"),
    cache,
    "sih_data",
    c("uf_source", "year", "month")
  )
  keys <- .sih_cache_keys("AC", 2010, 2)
  .cache_mark_preliminary(cache, "sih_data", keys, TRUE)
  local_mocked_bindings(
    .datasus_download = function(url, dest, ...) {
      writeBin(as.raw(rep(1L, 200L)), dest)
    },
    .read_dbc = function(...) tibble::tibble(N_AIH = "new")
  )
  out <- suppressMessages(.sih_download_and_read(2010, 2, "AC", TRUE, cache))
  expect_equal(out$N_AIH, "new")
  expect_false(.cache_is_preliminary(cache, "sih_data", keys))
  cached <- .cache_read_partition(cache, "sih_data", keys)
  expect_equal(cached$N_AIH, "new")
})

test_that(".sih_download_loop reads an explicit list of files", {
  local_mocked_bindings(
    .sih_download_and_read = function(year, month, uf, ...) {
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf
      )
    }
  )
  combos <- data.frame(
    year = c(2026L, 2025L),
    month = c(9L, 1L),
    uf = c("AC", "RR"),
    stringsAsFactors = FALSE
  )
  res <- .sih_download_loop(
    cache = FALSE,
    cache_dir = tempdir(),
    combinations = combos
  )
  expect_equal(nrow(res$data), 2)
  expect_equal(sort(res$data$uf_source), c("AC", "RR"))
})

# ============================================================================
# file types (RD, SP, RJ)
# ============================================================================

test_that(".sih_build_ftp_url names the file by type and picks the folder", {
  expect_equal(
    .sih_build_ftp_url(2022, 1, "AC", "SP"),
    "ftp://ftp.datasus.gov.br/dissemin/publicos/SIHSUS/200801_/Dados/SPAC2201.dbc"
  )
  expect_equal(
    .sih_build_ftp_url(2025, 12, "RR", "RJ"),
    "ftp://ftp.datasus.gov.br/dissemin/publicos/SIHSUS/200801_/Dados/RJRR2512.dbc"
  )
  # RJ 2006-2007 live in the old folder; RD and SP before 2008 do not reach the FTP
  expect_equal(
    .sih_build_ftp_url(2006, 4, "AC", "RJ"),
    "ftp://ftp.datasus.gov.br/dissemin/publicos/SIHSUS/199201_200712/Dados/RJAC0604.dbc"
  )
  expect_error(.sih_build_ftp_url(2007, 1, "AC", "SP"), "not supported")
  expect_error(.sih_build_ftp_url(2005, 1, "AC", "RJ"), "not supported")
})

test_that("sih_years starts each type at its first year", {
  expect_equal(min(sih_years("all")), 1992L)
  expect_equal(min(sih_years("all", type = "SP")), 1997L)
  expect_equal(min(sih_years("all", type = "rj")), 2006L)
  expect_equal(max(sih_years("all", type = "RJ")), max(sih_years("all")))
  expect_error(sih_years(type = "ER"), "Unknown SIH file type")
  expect_error(sih_years(type = c("RD", "SP")), "must be one of")
})

test_that(".sih_validate_year checks the years of the type", {
  expect_equal(.sih_validate_year(1997, type = "SP"), 1997L)
  expect_error(.sih_validate_year(1996, type = "SP"), "not available")
  expect_error(.sih_validate_year(2005, type = "RJ"), "not available")
})

test_that("sih_variables lists the variables of each type", {
  sp <- sih_variables(type = "SP")
  expect_equal(nrow(sp), 36)
  expect_false(anyDuplicated(sp$variable) > 0)
  expect_true(all(
    c("SP_NAIH", "SP_U_AIH", "SP_VALATO", "SP_CIDPRI") %in% sp$variable
  ))
  expect_equal(sp$type[sp$variable == "SP_VALATO"], "double")
  expect_equal(sp$type[sp$variable == "SP_DTINTER"], "date_ymd")

  rj <- sih_variables(type = "RJ")
  expect_true(all(
    c("ST_SITUAC", "ST_BLOQ", "ST_MOT_BLO", "DIAG_PRINC") %in% rj$variable
  ))
  expect_false("DIAGSEC1" %in% rj$variable)

  expect_equal(sih_variables(), sih_variables(type = "RD"))
  expect_equal(sih_variables(search = "cns", type = "SP")$variable, "SP_PF_DOC")
})

test_that("sih_dictionary has the SP codes and shares RD codes with RJ", {
  sp <- sih_dictionary("IN_TP_VAL", type = "SP")
  expect_equal(sp$code, c("1", "2"))
  expect_equal(sih_dictionary("SEXO", type = "RJ"), sih_dictionary("SEXO"))
})

test_that("each type has its own cache dataset; RD keeps its old name", {
  expect_equal(.sih_dataset_name("RD"), "sih_data")
  expect_equal(.sih_dataset_name("SP"), "sih_sp_data")
  expect_equal(.sih_dataset_name("RJ"), "sih_rj_data")
})

test_that(".sih_source_reaches follows the coverage of each type", {
  combos <- data.frame(year = c(2006L, 2007L, 2008L), month = 1L, uf = "AC")
  expect_equal(.sih_source_reaches("datasus", combos), c(FALSE, FALSE, TRUE))
  expect_equal(
    .sih_source_reaches("datasus", combos, "SP"),
    c(FALSE, FALSE, TRUE)
  )
  expect_equal(
    .sih_source_reaches("datasus", combos, "RJ"),
    c(TRUE, TRUE, TRUE)
  )
  expect_equal(.sih_source_reaches("r2", combos, "SP"), c(TRUE, TRUE, TRUE))
  expect_equal(.sih_source_reaches("r2", combos, "RJ"), c(FALSE, FALSE, FALSE))
})

test_that(".sih_download_and_read reads the SP file into its own cache", {
  skip_if_not_installed("arrow")
  cache <- withr::local_tempdir()
  urls <- character(0)
  local_mocked_bindings(
    .datasus_download = function(url, dest, ...) {
      urls <<- c(urls, url)
      writeBin(as.raw(rep(1L, 200L)), dest)
    },
    .read_dbc = function(...) tibble::tibble(SP_NAIH = "1")
  )
  out <- suppressMessages(
    .sih_download_and_read(2010, 2, "AC", TRUE, cache, type = "SP")
  )
  expect_equal(basename(urls), "SPAC1002.dbc")
  expect_equal(out$SP_NAIH, "1")
  expect_true(dir.exists(file.path(cache, "sih_sp_data")))
  expect_false(dir.exists(file.path(cache, "sih_data")))
})

test_that("sih_data(type = 'RJ') reads the FTP only", {
  types <- character(0)
  local_mocked_bindings(
    .sih_r2_fetch = function(...) stop("RJ is not on the mirror"),
    .sih_download_and_read = function(year, month, uf, ..., type = "RD") {
      types <<- c(types, type)
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        ST_BLOQ = "0",
        DIAG_PRINC = "J18"
      )
    }
  )
  out <- sih_data(2025, month = 1, uf = "AC", type = "RJ", cache = FALSE)
  expect_equal(types, "RJ")
  expect_equal(attr(out, "healthbr_source"), "datasus")
  expect_equal(out$ST_BLOQ, "0")
})

test_that("sih_data refuses the mirror alone for RJ", {
  expect_error(
    sih_data(2025, month = 1, uf = "AC", type = "RJ", source = "r2"),
    "not on the healthbr-data mirror"
  )
})

test_that("sih_data(type = 'SP') filters diagnosis on SP_CIDPRI and parses SP types", {
  local_mocked_bindings(
    .sih_download_and_read = function(year, month, uf, ..., type = "RD") {
      tibble::tibble(
        year = as.integer(year),
        month = as.integer(month),
        uf_source = uf,
        SP_CIDPRI = c("I210", "J180"),
        SP_VALATO = c("10.5", "3"),
        SP_QTD_ATO = c("1", "2")
      )
    }
  )
  out <- sih_data(
    2025,
    month = 1,
    uf = "AC",
    type = "SP",
    diagnosis = "I21",
    source = "datasus",
    cache = FALSE
  )
  expect_equal(nrow(out), 1)
  expect_equal(out$SP_VALATO, 10.5)
  expect_type(out$SP_QTD_ATO, "integer")
})
