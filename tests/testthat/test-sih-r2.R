# SIH via the healthbr-data R2 mirror (sih_r2.R + the source chain in sih.R)

# Shaped like jsonlite::fromJSON(simplifyVector = TRUE) reads the real
# manifest: `output_files` (an array of one object) becomes a one-row
# data.frame. The AC entry uses the list-of-lists shape instead, which the
# summary must read the same way.
fake_manifest <- list(
  manifest_version = "1.0.0",
  dataset = "sih/rd",
  last_updated = "2026-08-18T12:33:31",
  pipeline_version = "1.0.0",
  partitions = list(
    "2024-04-RR" = list(
      source_url = "ftp://ftp.datasus.gov.br/dissemin/publicos/SIHSUS/200801_/Dados/RDRR2404.dbc",
      total_records = 4001,
      processing_timestamp = "2026-03-09 04:10:00",
      source_hash_md5 = "md5-rr-2404",
      source_size_bytes = 300000,
      output_files = data.frame(
        path = "sih/rd/ano=2024/mes=04/uf=RR/part-0.parquet",
        size_bytes = 250000,
        sha256 = "sha-rr-2404",
        record_count = 4001,
        stringsAsFactors = FALSE
      ),
      pipeline_version = "1.0.0",
      git_commit = "020ee5cc"
    ),
    "2023-01-AC" = list(
      source_url = "ftp://ftp.datasus.gov.br/dissemin/publicos/SIHSUS/200801_/Dados/RDAC2301.dbc",
      total_records = 4165,
      processing_timestamp = "2026-03-09 03:02:56",
      source_hash_md5 = "md5-ac-2301",
      source_size_bytes = 294939,
      output_files = list(list(
        path = "sih/rd/ano=2023/mes=01/uf=AC/part-0.parquet",
        size_bytes = 240000,
        sha256 = "sha-ac-2301",
        record_count = 4165
      )),
      pipeline_version = "1.0.0",
      git_commit = "020ee5cc"
    )
  )
)

# ---- pure logic --------------------------------------------------------------

test_that("sih_data rejects an unknown source", {
  expect_error(
    sih_data(2023, month = 1, uf = "AC", source = "ftp"),
    "Invalid"
  )
})

test_that(".sih_r2_manifest_summary turns the manifest into one row per partition", {
  local_mocked_bindings(.r2_manifest = function(...) fake_manifest)
  s <- .sih_r2_manifest_summary(tempdir())
  expect_s3_class(s, "tbl_df")
  expect_equal(nrow(s), 2)
  # sorted by year, month, uf
  expect_equal(s$year, c(2023L, 2024L))
  expect_equal(s$month, c(1L, 4L))
  expect_equal(s$uf, c("AC", "RR"))
  expect_equal(s$records, c(4165, 4001))
  expect_equal(s$source_hash_md5, c("md5-ac-2301", "md5-rr-2404"))
  expect_equal(s$source_size_bytes, c(294939, 300000))
  expect_true(all(grepl("^ftp://ftp\\.datasus\\.gov\\.br/", s$source_url)))
  expect_equal(unique(s$dataset), "sih_rd")
  # the Parquet behind each partition and the pipeline that wrote it, read
  # from both shapes of `output_files`
  expect_equal(
    s$parquet_path,
    c(
      "sih/rd/ano=2023/mes=01/uf=AC/part-0.parquet",
      "sih/rd/ano=2024/mes=04/uf=RR/part-0.parquet"
    )
  )
  expect_equal(s$parquet_sha256, c("sha-ac-2301", "sha-rr-2404"))
  expect_equal(s$parquet_size_bytes, c(240000, 250000))
  expect_equal(s$pipeline_version, c("1.0.0", "1.0.0"))
  expect_equal(s$git_commit, c("020ee5cc", "020ee5cc"))
  expect_named(s, sih_r2_status_cols)
  expect_equal(attr(s, "last_updated"), "2026-08-18T12:33:31")
  expect_equal(attr(s, "manifest_version"), "1.0.0")
})

test_that("sih_clear_cache removes the partitioned dataset directory too", {
  tmp <- withr::local_tempdir()
  part <- file.path(tmp, "sih_data", "uf_source=RR", "year=2023", "month=1")
  dir.create(part, recursive = TRUE)
  writeLines("x", file.path(part, "part-0.parquet"))
  writeLines("x", file.path(tmp, "sih_2022_AC.rds"))
  writeLines("x", file.path(tmp, "r2_sih_rd_manifest_json"))
  expect_message(sih_clear_cache(cache_dir = tmp), "1 partition file")
  expect_false(dir.exists(file.path(tmp, "sih_data")))
  expect_false(file.exists(file.path(tmp, "sih_2022_AC.rds")))
  # the manifest copy is not module data and stays
  expect_true(file.exists(file.path(tmp, "r2_sih_rd_manifest_json")))
  expect_message(sih_clear_cache(cache_dir = tmp), "No cached SIH files")
})

test_that(".sih_r2_manifest_summary is memoised per manifest content", {
  local_mocked_bindings(.r2_manifest = function(...) fake_manifest)
  a <- .sih_r2_manifest_summary(tempdir())
  b <- .sih_r2_manifest_summary(tempdir())
  expect_identical(a, b)
  # a different manifest (same size, same stamp fields) must NOT hit the memo
  changed <- fake_manifest
  changed$partitions[["2023-01-AC"]]$total_records <- 1
  local_mocked_bindings(.r2_manifest = function(...) changed)
  expect_equal(.sih_r2_manifest_summary(tempdir())$records[1], 1)
})

test_that(".sih_r2_manifest_summary tolerates a partition without output_files", {
  bare <- fake_manifest
  bare$partitions[["2023-01-AC"]]$output_files <- NULL
  bare$partitions[["2023-01-AC"]]$git_commit <- NULL
  local_mocked_bindings(.r2_manifest = function(...) bare)
  s <- .sih_r2_manifest_summary(tempdir())
  expect_equal(nrow(s), 2)
  expect_true(is.na(s$parquet_path[1]))
  expect_true(is.na(s$parquet_sha256[1]))
  expect_true(is.na(s$git_commit[1]))
  expect_equal(s$parquet_sha256[2], "sha-rr-2404")
})

test_that(".sih_r2_provenance keeps only the partitions a call touched", {
  local_mocked_bindings(.r2_manifest = function(...) fake_manifest)
  prov <- .sih_r2_provenance(2023, 1:12, "AC", tempdir())
  expect_equal(nrow(prov), 1)
  expect_equal(prov$uf, "AC")
  expect_null(.sih_r2_provenance(2020, 1, "SP", tempdir()))
  # never errors
  local_mocked_bindings(.r2_manifest = function(...) stop("boom"))
  expect_null(.sih_r2_provenance(2023, 1, "AC", tempdir()))
})

test_that("sih_status warns and returns a typed empty tibble when the manifest is unreachable", {
  local_mocked_bindings(.r2_manifest = function(...) NULL)
  expect_warning(st <- sih_status(cache_dir = tempdir()), "manifest")
  expect_equal(nrow(st), 0)
  expect_named(st, sih_r2_status_cols)
})

test_that(".sih_r2_shape mirrors the FTP path's columns", {
  df <- tibble::tibble(
    N_AIH = c("1", "2"),
    DT_INTER = c("20230105", "20221228"),
    mes = c("01", "01"),
    uf = c("AC", "AC")
  )
  out <- .sih_r2_shape(df, 2023L, 1L)
  expect_equal(names(out)[1:3], c("year", "month", "uf_source"))
  expect_false(any(c("mes", "uf") %in% names(out)))
  expect_equal(out$year, c(2023L, 2023L))
  expect_equal(out$month, c(1L, 1L))
  expect_equal(out$uf_source, c("AC", "AC"))
  # raw columns untouched (all character, as published)
  expect_type(out$DT_INTER, "character")
})

test_that(".sih_fetch falls back to datasus when the mirror yields nothing", {
  local_mocked_bindings(
    .sih_r2_fetch = function(...) {
      list(results = list(), failed_labels = "AC 2023/01")
    },
    .sih_download_loop = function(...) {
      list(
        data = tibble::tibble(
          year = 2023L,
          month = 1L,
          uf_source = "AC",
          N_AIH = "1"
        ),
        failed_labels = character(0)
      )
    }
  )
  expect_warning(
    res <- .sih_fetch(
      c("r2", "datasus"),
      2023,
      1,
      "AC",
      FALSE,
      tempdir(),
      NULL
    ),
    "falling back"
  )
  expect_equal(res$source, "datasus")
  expect_equal(nrow(res$data), 1)
})

test_that(".sih_fetch serves the mirror first and reports its source", {
  local_mocked_bindings(
    .sih_r2_fetch = function(...) {
      list(
        results = list(tibble::tibble(
          year = 2023L,
          month = 1L,
          uf_source = "AC",
          N_AIH = "1"
        )),
        failed_labels = character(0)
      )
    },
    .sih_download_loop = function(...) stop("must not be called")
  )
  res <- .sih_fetch(c("r2", "datasus"), 2023, 1, "AC", FALSE, tempdir(), NULL)
  expect_equal(res$source, "r2")
  expect_equal(res$data$N_AIH, "1")
})

test_that(".sih_fetch aborts when every source fails", {
  local_mocked_bindings(
    .sih_r2_fetch = function(...) {
      list(results = list(), failed_labels = "AC 2023/01")
    },
    .sih_download_loop = function(...) {
      cli::cli_abort("No data could be downloaded")
    }
  )
  expect_error(
    suppressWarnings(.sih_fetch(
      c("r2", "datasus"),
      2023,
      1,
      "AC",
      FALSE,
      tempdir(),
      NULL
    )),
    "No data could be downloaded"
  )
})

test_that(".sih_fetch reads the files the mirror lacks from the FTP", {
  asked <- NULL
  local_mocked_bindings(
    .sih_r2_fetch = function(...) {
      list(
        results = list(tibble::tibble(
          year = 2026L,
          month = 9L,
          uf_source = "AL",
          N_AIH = "1"
        )),
        failed_labels = "AC 2026/09"
      )
    },
    .sih_download_loop = function(..., combinations) {
      asked <<- combinations
      list(
        data = tibble::tibble(
          year = 2026L,
          month = 9L,
          uf_source = "AC",
          N_AIH = "2"
        ),
        failed_labels = character(0)
      )
    }
  )
  expect_warning(
    res <- .sih_fetch(
      c("r2", "datasus"),
      2026,
      9,
      c("AC", "AL"),
      FALSE,
      tempdir(),
      NULL
    ),
    "missing from source"
  )
  # only the missing file goes to the FTP
  expect_equal(asked$uf, "AC")
  expect_equal(asked$year, 2026L)
  expect_equal(asked$month, 9L)
  expect_equal(sort(res$data$uf_source), c("AC", "AL"))
  expect_equal(res$source, c("r2", "datasus"))
  expect_length(res$failed_labels, 0)
})

test_that(".sih_fetch does not send pre-2008 files to the FTP", {
  local_mocked_bindings(
    .sih_r2_fetch = function(...) {
      list(
        results = list(tibble::tibble(
          year = 2007L,
          month = 1L,
          uf_source = "AL",
          N_AIH = "1"
        )),
        failed_labels = "AC 2007/01"
      )
    },
    .sih_download_loop = function(...) stop("must not be called")
  )
  res <- .sih_fetch(
    c("r2", "datasus"),
    2007,
    1,
    c("AC", "AL"),
    FALSE,
    tempdir(),
    NULL
  )
  expect_equal(res$source, "r2")
  expect_equal(res$failed_labels, "AC 2007/01")
})

test_that(".sih_fetch keeps only the requested files of a source", {
  local_mocked_bindings(
    .sih_r2_fetch = function(...) {
      list(
        results = list(tibble::tibble(
          year = c(2023L, 2023L),
          month = c(1L, 2L),
          uf_source = c("AC", "AC"),
          N_AIH = c("1", "2")
        )),
        failed_labels = character(0)
      )
    }
  )
  res <- .sih_fetch("r2", 2023, 1, "AC", FALSE, tempdir(), NULL)
  expect_equal(res$data$N_AIH, "1")
})

test_that(".sih_r2_fetch reads open or stale partitions again, not from cache", {
  skip_if_not_installed("arrow")
  cache <- withr::local_tempdir()
  ds_name <- "sih_data"
  part <- function(m, value) {
    tibble::tibble(
      year = 2010L,
      month = m,
      uf_source = "AC",
      N_AIH = value
    )
  }
  .cache_append_partitioned(
    part(1L, "cached"),
    cache,
    ds_name,
    c("uf_source", "year", "month")
  )
  .cache_append_partitioned(
    part(2L, "stale"),
    cache,
    ds_name,
    c("uf_source", "year", "month")
  )
  # 2010-02 was cached while open: marked, so it must be read again
  .cache_mark_preliminary(cache, ds_name, .sih_cache_keys("AC", 2010, 2), TRUE)

  opened <- 0
  local_mocked_bindings(
    .r2_open_dataset = function(...) {
      opened <<- opened + 1
      tibble::tibble(mes = "02", uf = "AC", N_AIH = "fresh")
    }
  )
  res <- suppressMessages(.sih_r2_fetch(2010, 1:2, "AC", TRUE, cache, NULL))
  out <- dplyr::bind_rows(res$results)
  out <- out[order(out$month), ]

  expect_equal(opened, 1)
  expect_equal(out$N_AIH, c("cached", "fresh"))
  expect_length(res$failed_labels, 0)
  # 2010-02 is closed: the fresh copy is cached without the marker
  expect_false(.cache_is_preliminary(
    cache,
    ds_name,
    .sih_cache_keys("AC", 2010, 2)
  ))
})

# ---- live (HEALTHBR_INTEGRATION=true) -----------------------------------------

test_that("sih_data reads one competence from R2 with provenance", {
  skip_if_no_integration()
  skip_if_not_installed("arrow")
  cache <- withr::local_tempdir()
  st <- sih_status(cache_dir = cache)
  expected <- st$records[st$year == 2023 & st$month == 1 & st$uf == "RR"]
  expect_length(expected, 1)

  data <- sih_data(
    year = 2023,
    month = 1,
    uf = "RR",
    cache_dir = cache,
    parse = FALSE
  )
  expect_s3_class(data, "tbl_df")
  expect_equal(nrow(data), expected)
  expect_equal(names(data)[1:3], c("year", "month", "uf_source"))
  expect_equal(unique(data$uf_source), "RR")
  expect_true(all(nchar(data$DT_INTER) == 8))
  expect_equal(attr(data, "healthbr_source"), "r2")
  prov <- attr(data, "healthbr_provenance")
  expect_equal(nrow(prov), 1)
  expect_true(grepl("RDRR2301\\.dbc$", prov$source_url))
  expect_true(!is.na(prov$source_hash_md5))

  # second call is served from the shared local cache, same rows
  again <- sih_data(
    year = 2023,
    month = 1,
    uf = "RR",
    cache_dir = cache,
    parse = FALSE
  )
  expect_equal(nrow(again), expected)
})

test_that("sih_data parses types from the mirror like it does from the FTP", {
  skip_if_no_integration()
  skip_if_not_installed("arrow")
  cache <- withr::local_tempdir()
  data <- sih_data(
    year = 2023,
    month = 1,
    uf = "RR",
    cache_dir = cache,
    vars = c("DT_INTER", "VAL_TOT", "DIAS_PERM", "SEXO")
  )
  expect_s3_class(data$DT_INTER, "Date")
  expect_type(data$VAL_TOT, "double")
  expect_type(data$DIAS_PERM, "integer")
  expect_type(data$SEXO, "character")
})

test_that("sih_data(lazy = TRUE) is a remote dataset over the mirror", {
  skip_if_no_integration()
  skip_if_not_installed("arrow")
  cache <- withr::local_tempdir()
  st <- sih_status(cache_dir = cache)
  expected <- st$records[st$year == 2023 & st$month == 1 & st$uf == "RR"]

  ds <- sih_data(
    year = 2023,
    month = 1,
    uf = "RR",
    cache_dir = cache,
    lazy = TRUE,
    parse = FALSE
  )
  expect_false(is.data.frame(ds))
  expect_equal(names(ds)[1:3], c("year", "month", "uf_source"))
  n <- ds |> dplyr::count() |> dplyr::collect()
  expect_equal(n$n, expected)
})

test_that("sih_data(lazy = TRUE, backend = 'duckdb') works over the mirror", {
  skip_if_no_integration()
  skip_if_not_installed("arrow")
  skip_if_not_installed("duckdb")
  skip_if_not_installed("dbplyr")
  cache <- withr::local_tempdir()
  ds <- sih_data(
    year = 2023,
    month = 1,
    uf = "RR",
    cache_dir = cache,
    lazy = TRUE,
    backend = "duckdb",
    parse = FALSE
  )
  n <- ds |> dplyr::summarise(n = dplyr::n()) |> dplyr::collect()
  expect_gt(n$n, 0)
})

test_that("sih_status lists the published competences", {
  skip_if_no_integration()
  st <- sih_status(cache_dir = withr::local_tempdir())
  expect_gt(nrow(st), 10000)
  expect_true(all(nchar(st$uf) == 2))
  expect_true(all(st$month %in% 1:12))
  expect_true(all(!is.na(st$source_hash_md5)))
  expect_true(all(!is.na(st$parquet_sha256)))
  expect_true(all(grepl(
    "^sih/rd/ano=\\d{4}/mes=\\d{2}/uf=[A-Z]{2}/",
    st$parquet_path
  )))
  expect_match(attr(st, "last_updated"), "^\\d{4}-\\d{2}-\\d{2}")
})

test_that(".r2_trim_to_wanted keeps only the wanted partitions", {
  cached <- tibble::tibble(
    year = c(2023L, 2023L, 2024L, 2024L),
    month = c(1L, 2L, 1L, 2L),
    uf_source = "RR",
    N_AIH = c("a", "b", "c", "d")
  )
  by <- c("year", "month", "uf_source")
  # the coarse %in% read brought two combinations that were not asked for
  wanted <- tibble::tibble(
    year = c(2023L, 2024L),
    month = c(1L, 2L),
    uf_source = "RR"
  )
  expect_identical(.r2_trim_to_wanted(cached, wanted, by)$N_AIH, c("a", "d"))
  # every row wanted: returned untouched
  expect_identical(.r2_trim_to_wanted(cached, cached[by], by), cached)
})

test_that(".sih_r2_lazy opens only the requested years and prunes inside each", {
  skip_if_not_installed("arrow")
  root <- withr::local_tempdir()
  part <- function(y, m, uf, n, morte) {
    d <- file.path(
      root,
      "sih/rd",
      paste0("ano=", y),
      paste0("mes=", m),
      paste0("uf=", uf)
    )
    dir.create(d, recursive = TRUE)
    arrow::write_parquet(
      data.frame(N_AIH = paste0(y, m, uf, seq_len(n)), MORTE = morte),
      file.path(d, "part-0.parquet")
    )
  }
  part(2021, "01", "RR", 2, c("0", "1"))
  part(2022, "01", "RR", 3, c("1", "1", "0"))
  part(2022, "12", "RR", 1, "1")
  part(2022, "01", "AC", 4, rep("1", 4))
  part(2023, "01", "RR", 2, c("0", "0"))
  opened <- character(0)
  local_mocked_bindings(.r2_open_dataset = function(
    prefix,
    creds,
    partition_cols = NULL,
    unify_schemas = FALSE,
    schema = NULL
  ) {
    opened <<- c(opened, prefix)
    fields <- rep(list(arrow::utf8()), length(partition_cols))
    names(fields) <- partition_cols
    arrow::open_dataset(
      file.path(root, prefix),
      format = "parquet",
      partitioning = do.call(arrow::hive_partition, fields),
      schema = schema
    )
  })

  res <- .sih_r2_lazy(
    c(2022, 2023),
    months = 1,
    ufs = "RR",
    backend = "arrow",
    creds = NULL
  ) |>
    dplyr::collect() |>
    dplyr::arrange(.data$year, .data$N_AIH)

  # 2021 is never listed; the newest year is listed once, for the schema
  expect_setequal(opened, c("sih/rd/ano=2022", "sih/rd/ano=2023"))
  expect_length(opened, 2)
  expect_identical(
    names(res),
    c("year", "month", "uf_source", "N_AIH", "MORTE")
  )
  expect_identical(res$year, c(2022L, 2022L, 2022L, 2023L, 2023L))
  expect_true(all(res$month == 1L & res$uf_source == "RR"))
  expect_identical(sum(res$MORTE == "1"), 2L)
})

test_that("the SP manifest and dataset come from the sih/sp prefix", {
  paths <- character(0)
  local_mocked_bindings(.r2_manifest = function(path, ...) {
    paths <<- c(paths, path)
    fake_manifest
  })
  s <- .sih_r2_manifest_summary(tempdir(), "SP")
  expect_equal(paths, "sih/sp/manifest.json")
  expect_equal(unique(s$dataset), "sih_sp")
  expect_equal(.sih_r2_prefix("SP"), "sih/sp")
})

test_that("sih_status refuses RJ, which has no mirror", {
  expect_error(sih_status(type = "RJ"), "not on the healthbr-data mirror")
})
