# code filters (cause, diagnosis, procedure, anomaly) with lazy = TRUE
# a lazy query reads the parquet cache, not the downloaded rows: before the
# fix (reported 2026-12-12) it returned every cause/diagnosis in the cache.

local_code_cache <- function(cache_dir, dataset, keys, rows) {
  .cache_append_partitioned(rows, cache_dir, dataset, keys)
}

lazy_backends <- function() {
  if (.has_duckdb()) c("arrow", "duckdb") else "arrow"
}

test_that("sim_data(lazy = TRUE) keeps only the requested cause", {
  skip_if_not_installed("arrow")
  base <- withr::local_tempdir()
  local_code_cache(
    .sim_cache_dir(base),
    "sim_data",
    c("uf_source", "year"),
    data.frame(
      uf_source = "AC",
      year = 2020L,
      CAUSABAS = c("I219", "J189"),
      SEXO = c("1", "2")
    )
  )
  for (be in lazy_backends()) {
    ds <- suppressMessages(sim_data(
      year = 2020,
      uf = "AC",
      cause = "I21",
      vars = "SEXO",
      lazy = TRUE,
      backend = be,
      cache_dir = base
    ))
    out <- dplyr::collect(ds)
    expect_equal(nrow(out), 1, info = be)
    expect_equal(out$SEXO, "1", info = be)
  }
})

test_that("sinasc_data(lazy = TRUE) keeps only the requested anomaly", {
  skip_if_not_installed("arrow")
  base <- withr::local_tempdir()
  local_code_cache(
    .sinasc_cache_dir(base),
    "sinasc_data",
    c("uf_source", "year"),
    data.frame(uf_source = "AC", year = 2020L, CODANOMAL = c("Q660", "", NA))
  )
  ds <- suppressMessages(sinasc_data(
    year = 2020,
    uf = "AC",
    anomaly = "Q66",
    lazy = TRUE,
    cache_dir = base
  ))
  expect_equal(dplyr::collect(ds)$CODANOMAL, "Q660")
})

test_that("sia_data(lazy = TRUE) keeps only the requested codes", {
  skip_if_not_installed("arrow")
  base <- withr::local_tempdir()
  local_code_cache(
    .sia_cache_dir(base),
    "sia_PA_data",
    c("uf_source", "year", "month"),
    data.frame(
      uf_source = "AC",
      year = 2020L,
      month = 1L,
      PA_PROC_ID = c("0301010072", "0301010072", "0202010503"),
      PA_CIDPRI = c("I10", "E11", "I10")
    )
  )
  ds <- suppressMessages(sia_data(
    year = 2020,
    month = 1,
    uf = "AC",
    procedure = "0301",
    diagnosis = "I1",
    lazy = TRUE,
    cache_dir = base
  ))
  out <- dplyr::collect(ds)
  expect_equal(nrow(out), 1)
  expect_equal(out$PA_CIDPRI, "I10")
})

test_that("sih_data(lazy = TRUE) keeps only the requested diagnosis", {
  skip_if_not_installed("arrow")
  base <- withr::local_tempdir()
  rows <- data.frame(
    uf_source = "AC",
    year = 2020L,
    month = 1L,
    DIAG_PRINC = c("J189", "I219")
  )
  local_code_cache(
    .sih_cache_dir(base),
    "sih_data",
    c("uf_source", "year", "month"),
    rows
  )
  # local cache
  ds <- suppressMessages(sih_data(
    year = 2020,
    month = 1,
    uf = "AC",
    diagnosis = "J18",
    lazy = TRUE,
    source = "datasus",
    cache_dir = base
  ))
  expect_equal(dplyr::collect(ds)$DIAG_PRINC, "J189")

  # R2 mirror, opened lazily without downloading
  local_mocked_bindings(
    .r2_credentials = function(...) list(),
    .sih_r2_lazy = function(...) arrow::arrow_table(rows)
  )
  ds <- suppressMessages(sih_data(
    year = 2020,
    month = 1,
    uf = "AC",
    diagnosis = "J18",
    lazy = TRUE,
    source = "r2",
    cache_dir = base
  ))
  expect_equal(dplyr::collect(ds)$DIAG_PRINC, "J189")
})
