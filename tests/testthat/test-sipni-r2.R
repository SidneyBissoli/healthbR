# tests for the SI-PNI R2 backend (utils-r2.R + sipni_r2.R)

# ============================================================================
# .resolve_sources
# ============================================================================

test_that(".resolve_sources keeps priority order and deduplicates", {
  expect_equal(.resolve_sources(c("r2", "datasus")), c("r2", "datasus"))
  expect_equal(.resolve_sources(c("datasus", "r2")), c("datasus", "r2"))
  expect_equal(.resolve_sources("datasus"), "datasus")
  expect_equal(.resolve_sources(c("r2", "r2", "datasus")), c("r2", "datasus"))
})

test_that(".resolve_sources rejects invalid values", {
  expect_error(.resolve_sources("ftp"), "Invalid")
  expect_error(.resolve_sources(character(0)), "Invalid")
  expect_error(.resolve_sources(c("r2", "s3")), "Invalid")
})


# ============================================================================
# .r2_credentials
# ============================================================================

test_that(".r2_credentials defaults to the public healthbr-data token", {
  creds <- .r2_credentials()
  expect_equal(creds$bucket, "healthbr-data")
  expect_match(creds$endpoint, "r2\\.cloudflarestorage\\.com")
  expect_true(nzchar(creds$access_key_id))
  expect_true(nzchar(creds$secret_access_key))
})

test_that(".r2_credentials accepts custom credentials", {
  creds <- .r2_credentials(list(
    access_key_id = "AK",
    secret_access_key = "SK",
    endpoint = "https://example.com",
    bucket = "meu-bucket"
  ))
  expect_equal(creds$access_key_id, "AK")
  expect_equal(creds$secret_access_key, "SK")
  expect_equal(creds$endpoint, "https://example.com")
  expect_equal(creds$bucket, "meu-bucket")
})

test_that(".r2_credentials fills endpoint/bucket defaults", {
  creds <- .r2_credentials(list(access_key_id = "AK", secret_access_key = "SK"))
  expect_equal(creds$bucket, "healthbr-data")
  expect_match(creds$endpoint, "cloudflarestorage")
})

test_that(".r2_credentials rejects incomplete credentials", {
  expect_error(.r2_credentials(list(access_key_id = "AK")), "r2_credentials")
  expect_error(.r2_credentials(list()), "r2_credentials")
})


# ============================================================================
# sipni source validation in sipni_data
# ============================================================================

test_that("sipni_data rejects invalid source", {
  expect_error(sipni_data(year = 2024, source = "ftp"), "Invalid")
})


# ============================================================================
# sipni_variables_microdados metadata table
# ============================================================================

test_that("sipni_variables_microdados has 56 unique variables", {
  expect_equal(nrow(sipni_variables_microdados), 56)
  expect_equal(anyDuplicated(sipni_variables_microdados$variable), 0)
  expect_true(all(
    c("variable", "description", "type", "section") %in%
      names(sipni_variables_microdados)
  ))
})

test_that("sipni_variables_microdados has expected key variables and types", {
  v <- sipni_variables_microdados
  expect_true(all(
    c(
      "dt_vacina",
      "ds_nome",
      "co_vacina",
      "sg_uf_paciente",
      "tp_sexo_paciente",
      "nu_idade_paciente",
      "co_municipio_estabelecimento"
    ) %in%
      v$variable
  ))
  expect_equal(v$type[v$variable == "dt_vacina"], "date")
  expect_equal(v$type[v$variable == "nu_idade_paciente"], "integer")
  expect_equal(v$type[v$variable == "ds_nome"], "character")
})

test_that("the microdata have the same variables in both sources", {
  r2 <- sipni_variables(type = "API")
  expect_identical(sipni_variables(type = "API", source = "datasus"), r2)
  # names of the Ministry's PDF dictionary that no file has
  pdf <- c("sg_vacina", "ds_vacina", "ds_dose_vacina")
  expect_false(any(pdf %in% r2$variable))
  expect_warning(.sipni_validate_vars("ds_vacina", "API"), "not in known")
})


# ============================================================================
# .sipni_r2_shape_microdados
# ============================================================================

test_that(".sipni_r2_shape_microdados maps partition columns", {
  df <- tibble::tibble(
    dt_vacina = c("2024-01-15", "2024-01-16"),
    mes = c("01", "01"),
    uf = c("AC", "AC")
  )
  out <- .sipni_r2_shape_microdados(df, 2024)
  expect_equal(names(out)[1:3], c("year", "month", "uf_source"))
  expect_equal(out$year, c(2024L, 2024L))
  expect_equal(out$month, c(1L, 1L))
  expect_equal(out$uf_source, c("AC", "AC"))
  expect_false("mes" %in% names(out))
  expect_false("uf" %in% names(out))
  expect_true("dt_vacina" %in% names(out))
})


# ============================================================================
# .sipni_r2_cached_combos
# ============================================================================

test_that(".sipni_r2_cached_combos returns typed empty tibble without cache", {
  tmp <- withr::local_tempdir()
  out <- .sipni_r2_cached_combos(
    tmp,
    "sipni_r2_data",
    c("year", "month", "uf_source")
  )
  expect_equal(nrow(out), 0)
  expect_type(out$year, "integer")
  expect_type(out$month, "integer")
  expect_type(out$uf_source, "character")
})


# ============================================================================
# .r2_manifest local-cache behaviour (offline, mocked HEAD)
# ============================================================================

test_that(".r2_manifest uses the cached copy when offline", {
  tmp <- withr::local_tempdir()
  manifest_path <- "sipni/manifest.json"
  slug <- gsub("[^a-z0-9]+", "_", tolower(manifest_path))
  json_path <- file.path(tmp, paste0("r2_", slug))
  writeLines(
    '{"dataset": "sipni-microdados", "partitions": {
    "2024-01": {"processing_timestamp": "2026-01-01 00:00:00",
                 "source_url": "https://example.com/x.zip",
                 "total_records": 10}}}',
    json_path
  )

  local_mocked_bindings(.r2_head_etag = function(url) NULL)
  # clear any session memo from other tests
  rm(
    list = ls(envir = .r2_env)[grepl("^manifest:", ls(envir = .r2_env))],
    envir = .r2_env
  )

  m <- .r2_manifest(manifest_path, tmp)
  expect_type(m, "list")
  expect_equal(m$dataset, "sipni-microdados")
  expect_true("2024-01" %in% names(m$partitions))
})

test_that(".r2_manifest returns NULL offline with no cached copy", {
  tmp <- withr::local_tempdir()
  local_mocked_bindings(.r2_head_etag = function(url) NULL)
  expect_null(.r2_manifest("nao/existe/manifest.json", tmp))
})


# ============================================================================
# .sipni_r2_manifest_summary (offline, from cached fixture)
# ============================================================================

test_that(".sipni_r2_manifest_summary parses microdados partition keys", {
  tmp <- withr::local_tempdir()
  slug <- gsub("[^a-z0-9]+", "_", "sipni/manifest.json")
  writeLines(
    '{"partitions": {
    "2020-01": {"processing_timestamp": "2026-02-23 09:45:30",
                 "source_url": "https://example.com/jan.zip",
                 "total_records": 100},
    "2024-12": {"processing_timestamp": "2026-03-01 10:00:00",
                 "source_url": "https://example.com/dez.zip",
                 "total_records": 200}}}',
    file.path(tmp, paste0("r2_", slug))
  )

  local_mocked_bindings(.r2_head_etag = function(url) NULL)
  rm(
    list = ls(envir = .r2_env)[grepl("^manifest:", ls(envir = .r2_env))],
    envir = .r2_env
  )

  s <- .sipni_r2_manifest_summary("microdados", tmp)
  expect_s3_class(s, "tbl_df")
  expect_equal(nrow(s), 2)
  expect_equal(s$year, c(2020L, 2024L))
  expect_equal(s$month, c(1L, 12L))
  expect_true(all(is.na(s$uf)))
  expect_equal(s$records, c(100, 200))

  # microdata years get memoized for dynamic year validation
  expect_true(all(c(2020L, 2024L) %in% .sipni_r2_microdados_years()))
  expect_true(all(c(2020L, 2024L) %in% sipni_years()))
})

test_that(".sipni_r2_manifest_summary parses aggregate partition keys", {
  tmp <- withr::local_tempdir()
  slug <- gsub("[^a-z0-9]+", "_", "sipni/agregados/doses/manifest.json")
  writeLines(
    '{"partitions": {
    "1994-AC": {"processing_timestamp": "2026-02-26 21:22:33",
                 "source_url": "ftp://ftp.datasus.gov.br/DPNIAC94.DBF",
                 "total_records": 1639}}}',
    file.path(tmp, paste0("r2_", slug))
  )

  local_mocked_bindings(.r2_head_etag = function(url) NULL)
  rm(
    list = ls(envir = .r2_env)[grepl("^manifest:", ls(envir = .r2_env))],
    envir = .r2_env
  )

  s <- .sipni_r2_manifest_summary("doses", tmp)
  expect_equal(s$year, 1994L)
  expect_equal(s$uf, "AC")
  expect_true(is.na(s$month))
})


# ============================================================================
# .sipni_expand_dict_lookup / sipni_dictionary(lookup = TRUE)
# ============================================================================

test_that(".sipni_expand_dict_lookup expands commas, ranges and reuse", {
  d <- tibble::tibble(
    variable = c("IMUNO", "IMUNO", "DOSE", "IMUNO", "IMUNO"),
    description = "x",
    code = c("01", "02", "03", "04", "05"),
    label = c("A", "B", "Tratamento", "C", "D"),
    source_codes = c("08,82", "11-13", NA, "99", "99")
  )
  lk <- .sipni_expand_dict_lookup(d)

  # comma-separated codes -> one row each
  expect_setequal(lk$code[lk$label == "A"], c("08", "82"))
  # ranges expand with zero padding
  expect_true(all(c("11", "12", "13") %in% lk$code[lk$label == "B"]))
  # NA source_codes -> code passes through unchanged
  expect_true("03" %in% lk$code[lk$variable == "DOSE"])
  # a data code claimed twice resolves to the FIRST entry (TabWin order)
  expect_equal(lk$label[lk$code == "99"], "C")
  expect_equal(names(lk), c("variable", "description", "code", "label"))
})

test_that(".sipni_expand_dict_lookup: catch-all ranges do not override", {
  # mimics FX_ETARIA: the "Idade ignorada" 00-99 catch-all comes FIRST in
  # the published file — explicit codes must still win (specificity rule)
  d <- tibble::tibble(
    variable = "FX_ETARIA",
    description = "x",
    code = c("99", "10", "36"),
    label = c("Idade ignorada", "Menor de 1 ano", "5 a 9 anos"),
    source_codes = c("00-99", "50", "67")
  )
  lk <- .sipni_expand_dict_lookup(d)
  expect_equal(lk$label[lk$code == "50"], "Menor de 1 ano")
  expect_equal(lk$label[lk$code == "67"], "5 a 9 anos")
  # unclaimed codes fall through to the catch-all
  expect_equal(lk$label[lk$code == "07"], "Idade ignorada")
  expect_false(any(grepl(" | ", lk$label, fixed = TRUE)))
})

test_that("local partitioned cache reads unify schemas across years", {
  skip_if_not_installed("arrow")

  # years with different column sets (schema per source file, like DPNI
  # 1994 = 7 cols vs 2019 = 12 cols); without unify_schemas the read
  # projected everything to the first file's schema, dropping columns
  tmp <- withr::local_tempdir()
  old <- tibble::tibble(
    year = 1994L,
    uf_source = "AC",
    ANO = "1994",
    QT_DOSE = "1"
  )
  new <- tibble::tibble(
    year = 2019L,
    uf_source = "AC",
    ANO = "2019",
    QT_DOSE = "2",
    ANOMES = "201901"
  )
  .cache_append_partitioned(old, tmp, "sipni_dpni_data", c("uf_source", "year"))
  .cache_append_partitioned(new, tmp, "sipni_dpni_data", c("uf_source", "year"))

  got <- .sipni_ftp_check_cache(
    "AC",
    2019,
    "DPNI",
    cache = TRUE,
    cache_dir = tmp
  )
  expect_true("ANOMES" %in% names(got))
  expect_equal(got$ANOMES, "201901")

  res <- .sipni_r2_fetch_agregados(
    "DPNI",
    years = c(1994L, 2019L),
    ufs = "AC",
    cache = TRUE,
    cache_dir = tmp,
    creds = NULL
  )
  combined <- dplyr::bind_rows(res$results)
  expect_equal(nrow(combined), 2)
  expect_true("ANOMES" %in% names(combined))
})

test_that("sipni_dictionary(lookup = TRUE) is a no-op on the built-in dict", {
  expect_identical(
    sipni_dictionary(source = "datasus"),
    sipni_dictionary(source = "datasus", lookup = TRUE)
  )
})

test_that("built-in dictionary follows the official .cnv data codes", {
  d <- sipni_dictionary(source = "datasus")
  # regenerated from the Ministry's .cnv files: data code 02 = BCG,
  # 09 = Hib (the 0.2.0 hand-written table mislabeled these)
  expect_match(d$label[d$variable == "IMUNO" & d$code == "02"][1], "BCG")
  expect_match(d$label[d$variable == "IMUNO" & d$code == "09"][1], "Hib")
  # range-encoded DOSE codes (11-31 = Tratamento) are expanded
  expect_equal(
    unique(d$label[d$variable == "DOSE" & d$code == "11"]),
    "Tratamento"
  )
  expect_true(all(
    c("IMUNO", "DOSE", "FX_ETARIA", "ANO", "MES") %in%
      d$variable
  ))
})


# ============================================================================
# integration tests (require internet + HEALTHBR_INTEGRATION=true)
# ============================================================================

test_that("sipni_dictionary lookup decodes real aggregate data codes", {
  skip_if_no_integration()

  lk <- sipni_dictionary(
    "IMUNO",
    lookup = TRUE,
    cache_dir = tempfile("sipni_lk_test")
  )
  agg <- sipni_data(
    year = 2019,
    uf = "AC",
    parse = FALSE,
    cache_dir = tempfile("sipni_lk_data")
  )
  expect_true(all(unique(agg$IMUNO) %in% lk$code))
})

test_that("sipni_status reads the live manifests", {
  skip_if_no_integration()

  status <- sipni_status(cache_dir = tempfile("sipni_status_test"))
  expect_s3_class(status, "tbl_df")
  expect_true(all(c("microdados", "doses", "cobertura") %in% status$dataset))
  micro <- status[status$dataset == "microdados", ]
  expect_true(all(c(2020L, 2024L) %in% micro$year))
  expect_true(all(micro$records > 0, na.rm = TRUE))
})

test_that("sipni_data reads microdata from R2 (default source)", {
  skip_if_no_integration()

  cache_dir <- tempfile("sipni_r2_micro_test")
  dir.create(cache_dir, recursive = TRUE)
  on.exit(unlink(cache_dir, recursive = TRUE))

  data <- sipni_data(
    year = 2024,
    uf = "AC",
    month = 1,
    cache_dir = cache_dir,
    parse = FALSE
  )
  expect_s3_class(data, "tbl_df")
  expect_gt(nrow(data), 0)
  expect_equal(names(data)[1:3], c("year", "month", "uf_source"))
  expect_true("dt_vacina" %in% names(data))
  expect_equal(unname(attr(data, "healthbr_source")["microdata"]), "r2")
  prov <- attr(data, "healthbr_provenance")
  expect_s3_class(prov, "tbl_df")
  expect_true(all(!is.na(prov$processing_timestamp)))
})

test_that("sipni_data reads aggregates from R2 (default source)", {
  skip_if_no_integration()

  cache_dir <- tempfile("sipni_r2_aggr_test")
  dir.create(cache_dir, recursive = TRUE)
  on.exit(unlink(cache_dir, recursive = TRUE))

  data <- sipni_data(
    year = 2019,
    uf = "AC",
    cache_dir = cache_dir,
    parse = FALSE
  )
  expect_gt(nrow(data), 0)
  expect_true(all(
    c("year", "uf_source", "IMUNO", "QT_DOSE") %in%
      names(data)
  ))
  expect_equal(unname(attr(data, "healthbr_source")["aggregated"]), "r2")

  # CPNI with the decimal comma fix
  cob <- sipni_data(
    year = 2019,
    type = "CPNI",
    uf = "AC",
    cache_dir = cache_dir,
    parse = TRUE
  )
  expect_true("COBERT" %in% names(cob))
  expect_type(cob$COBERT, "double")
})

test_that("sipni_data R2 local cache serves the second call", {
  skip_if_no_integration()

  cache_dir <- tempfile("sipni_r2_cache_test")
  dir.create(cache_dir, recursive = TRUE)
  on.exit(unlink(cache_dir, recursive = TRUE))

  d1 <- sipni_data(year = 2019, uf = "AC", cache_dir = cache_dir, parse = FALSE)
  d2 <- sipni_data(year = 2019, uf = "AC", cache_dir = cache_dir, parse = FALSE)
  expect_equal(nrow(d1), nrow(d2))
})

test_that("sipni_data lazy = TRUE returns the remote dataset", {
  skip_if_no_integration()
  skip_if_not_installed("arrow")

  ds <- sipni_data(year = 2019, uf = "AC", lazy = TRUE, parse = FALSE)
  expect_true(inherits(ds, c("Dataset", "arrow_dplyr_query")))
  df <- ds |> dplyr::collect()
  expect_gt(nrow(df), 0)
  expect_true("ano" %in% names(df) || "uf" %in% names(df))
})

test_that("sipni_dictionary reads the R2 dictionaries", {
  skip_if_no_integration()

  dict <- sipni_dictionary(cache_dir = tempfile("sipni_dict_test"))
  expect_s3_class(dict, "tbl_df")
  expect_true(all(
    c("variable", "description", "code", "label", "source_codes") %in%
      names(dict)
  ))
  expect_true(all(
    c("IMUNO", "DOSE", "FX_ETARIA", "ANO", "MES") %in%
      dict$variable
  ))
  expect_gt(nrow(dict), 200)
})


# ============================================================================
# cache revalidation, subtotals and incomplete months
# ============================================================================

test_that("a cached partition is served only while its source is the same", {
  tmp <- withr::local_tempdir()
  keys <- list(uf_source = "AC", year = 2024L, month = 1L)
  dir.create(.cache_partition_path(tmp, "ds", keys), recursive = TRUE)

  # no stamp: cached before stamps existed
  expect_false(.cache_matches_source(tmp, "ds", keys, "v1"))
  .cache_stamp(tmp, "ds", keys, "v1")
  expect_true(.cache_matches_source(tmp, "ds", keys, "v1"))
  expect_false(.cache_matches_source(tmp, "ds", keys, "v2"))
  # source unreachable: the cached copy is better than nothing
  expect_true(.cache_matches_source(tmp, "ds", keys, NULL))
  expect_true(.cache_matches_source(tmp, "ds", keys, NA_character_))
})

test_that("microdata republished by the mirror are read again", {
  skip_if_not_installed("arrow")
  bucket <- withr::local_tempdir()
  tmp <- withr::local_tempdir()
  version <- "v1"
  publish <- function(doc) {
    arrow::write_dataset(
      tibble::tibble(co_documento = doc, mes = "01", uf = "AC"),
      bucket,
      partitioning = c("mes", "uf")
    )
  }
  local_mocked_bindings(
    .sipni_r2_month_etags = function(...) c("2024-01" = version),
    .r2_open_dataset = function(...) {
      arrow::open_dataset(
        bucket,
        partitioning = arrow::hive_partition(
          mes = arrow::utf8(),
          uf = arrow::utf8()
        )
      )
    }
  )
  fetch <- function() {
    res <- suppressMessages(
      .sipni_r2_fetch_microdados(2024L, 1L, "AC", TRUE, tmp, NULL)
    )
    dplyr::bind_rows(res$results)$co_documento
  }

  publish("a")
  expect_equal(fetch(), "a")
  publish(c("b", "c"))
  expect_equal(fetch(), "a")
  version <- "v2"
  expect_setequal(fetch(), c("b", "c"))
  expect_setequal(fetch(), c("b", "c"))
})

test_that("a CSV month is cached with the ETag of its file", {
  skip_if_not_installed("arrow")
  tmp <- withr::local_tempdir()
  row <- tibble::tibble(
    dt_vacina = "2024-01-15",
    uf_source = "AC",
    year = 2024L,
    month = 1L
  )
  .cache_append_partitioned(
    row,
    tmp,
    "sipni_csv_data",
    c("uf_source", "year", "month")
  )
  check <- function(etag) {
    .sipni_csv_check_cache("AC", 2024, 1, TRUE, tmp, etag)
  }
  expect_null(check("v1"))
  .cache_stamp(
    tmp,
    "sipni_csv_data",
    list(uf_source = "AC", year = 2024L, month = 1L),
    "v1"
  )
  expect_equal(nrow(check("v1")), 1)
  expect_null(check("v2"))
  expect_equal(nrow(check(NULL)), 1)
})

test_that("month ETags come from the public manifest only", {
  local_mocked_bindings(
    .r2_manifest = function(...) {
      list(partitions = list("2025-05" = list(source_etag = "x")))
    }
  )
  etags <- .sipni_r2_month_etags(tempdir(), .r2_credentials())
  expect_equal(.sipni_month_etag(etags, 2025, 5), "x")
  expect_null(.sipni_month_etag(etags, 2025, 6))
  other <- list(endpoint = "https://example.com", bucket = "b")
  expect_null(.sipni_r2_month_etags(tempdir(), other))
})

test_that("subtotal rows and states without data are announced", {
  params <- list(
    ftp_years = 2012L,
    api_years = integer(0),
    month_vals = 1:12,
    target_ufs = "AC",
    type = "DPNI"
  )
  era <- function(imuno, qt = "5") {
    list(results = list(tibble::tibble(IMUNO = imuno, QT_DOSE = qt)))
  }
  none <- list(results = list(), source = NA_character_)

  expect_warning(.sipni_warn_caveats(params, era("75"), none), "subtotals")
  expect_warning(.sipni_warn_caveats(params, era(NA), none), "subtotals")
  expect_no_warning(.sipni_warn_caveats(params, era("02"), none))
  expect_no_warning(.sipni_warn_caveats(params, era("75", NA), none))
  params$type <- "CPNI"
  expect_no_warning(.sipni_warn_caveats(params, era("075"), none))

  params$ftp_years <- 1994L
  params$target_ufs <- c("AC", "SP")
  expect_message(.sipni_warn_caveats(params, era("02"), none), "SP")
})

test_that("an incomplete month warns in its source until republished", {
  params <- function(month) {
    list(
      ftp_years = integer(0),
      api_years = 2025L,
      month_vals = month,
      target_ufs = "AC",
      type = "DPNI"
    )
  }
  ftp <- list(results = list())
  r2 <- list(results = list(1), source = "r2")
  csv <- list(results = list(1), source = "datasus")
  etag <- sipni_json_mismatch$source_etag
  live <- etag[2]
  local_mocked_bindings(.sipni_csv_source_etag = function(...) live)

  # May: the JSON, which the mirror copies, is the incomplete one
  expect_warning(
    .sipni_warn_caveats(params(5L), ftp, r2, c("2025-05" = etag[1])),
    "2025-05 is incomplete.*5,895,917"
  )
  expect_no_warning(
    .sipni_warn_caveats(params(5L), ftp, r2, c("2025-05" = "republished"))
  )
  expect_no_warning(.sipni_warn_caveats(params(5L), ftp, csv))

  # October: the CSV is
  expect_warning(
    .sipni_warn_caveats(params(10L), ftp, csv),
    "2025-10 is incomplete.*9,973,489"
  )
  expect_no_warning(.sipni_warn_caveats(params(10L), ftp, r2))
  live <- "republished"
  expect_no_warning(.sipni_warn_caveats(params(10L), ftp, csv))
  # source unreachable: the file is taken to be the same
  live <- NULL
  expect_warning(.sipni_warn_caveats(params(10L), ftp, csv), "incomplete")
})

test_that("a month short in both exports warns in both sources", {
  params <- function(year, month) {
    list(api_years = year, month_vals = month)
  }
  s <- sipni_short_months
  live <- s$csv_etag[3]
  local_mocked_bindings(.sipni_csv_source_etag = function(...) live)

  for (i in seq_len(nrow(s))) {
    etags <- stats::setNames(
      s$json_etag[i],
      sprintf("%d-%02d", s$year[i], s$month[i])
    )
    p <- params(s$year[i], s$month[i])
    expect_warning(.sipni_warn_incomplete(p, "r2", etags), "both sources")
    etags[] <- "republished"
    expect_no_warning(.sipni_warn_incomplete(p, "r2", etags))
  }
  aug <- params(2021L, 8L)
  expect_warning(.sipni_warn_incomplete(aug, "datasus"), "2021-08.*60%")
  live <- "republished"
  expect_no_warning(.sipni_warn_incomplete(aug, "datasus"))
  expect_no_warning(.sipni_warn_incomplete(aug, NA_character_))
  expect_no_warning(.sipni_warn_incomplete(params(2021L, 7L), "r2"))
})

test_that("lazy queries on the mirror carry the same warnings", {
  local_mocked_bindings(
    .has_arrow = function() TRUE,
    .sipni_r2_lazy = function(...) "query",
    .sipni_r2_month_etags = function(...) NULL
  )
  lazy <- function(...) {
    sipni_data(..., uf = "SP", lazy = TRUE, parse = FALSE, source = "r2")
  }
  for (y in sipni_subtotal_years) {
    expect_warning(res <- lazy(y), "subtotals")
    expect_equal(res, "query")
  }
  expect_no_warning(lazy(c(2003, 2006:2008, 2010, 2011, 2017)))
  expect_no_warning(lazy(2016, type = "CPNI"))
  expect_message(lazy(1994), "no SI-PNI data")
  expect_warning(lazy(2025, month = 5), "2025-05 is incomplete")
  expect_no_warning(lazy(2025, month = c(6, 10)))
})

test_that("the month ETags are asked for only when a listed month is", {
  local_mocked_bindings(
    .has_arrow = function() TRUE,
    .sipni_r2_lazy = function(...) "query",
    .sipni_r2_month_etags = function(...) stop("manifest read")
  )
  lazy <- function(m) {
    sipni_data(
      2025,
      uf = "SP",
      month = m,
      lazy = TRUE,
      parse = FALSE,
      source = "r2"
    )
  }
  expect_equal(lazy(6), "query")
  expect_error(lazy(5), "manifest read")
})

test_that("lazy queries on the local cache carry the same warnings", {
  skip_if_not_installed("arrow")
  tmp <- withr::local_tempdir()
  etag <- sipni_json_mismatch$source_etag[2]
  local_mocked_bindings(.sipni_csv_source_etag = function(...) etag)
  root <- .sipni_cache_dir(tmp)
  .cache_append_partitioned(
    tibble::tibble(IMUNO = "75", QT_DOSE = "5", uf_source = "AC", year = 2016L),
    root,
    "sipni_dpni_data",
    c("uf_source", "year")
  )
  .cache_append_partitioned(
    tibble::tibble(ds_nome = "x", uf_source = "AC", year = 2025L, month = 10L),
    root,
    "sipni_csv_data",
    c("uf_source", "year", "month")
  )
  .cache_stamp(
    root,
    "sipni_csv_data",
    list(uf_source = "AC", year = 2025L, month = 10L),
    etag
  )
  lazy <- function(...) {
    sipni_data(
      ...,
      uf = "AC",
      lazy = TRUE,
      parse = FALSE,
      source = "datasus",
      cache_dir = tmp
    )
  }
  expect_warning(ds <- lazy(2016), "subtotals")
  expect_equal(nrow(dplyr::collect(ds)), 1)
  expect_warning(ds <- lazy(2025, month = 10), "2025-10 is incomplete")
  expect_equal(nrow(dplyr::collect(ds)), 1)
})

test_that("the dictionary labels code 30 and the coverage codes", {
  raw <- tibble::tibble(
    variable = "IMUNO",
    description = sipni_r2_dict_files$description[1:2],
    code = c("57", "072"),
    label = c("Imunoglobulina (IGHVZ) 30", "BCG"),
    source_codes = NA_character_
  )
  lk <- .sipni_expand_dict_lookup(.sipni_fix_dictionary(raw))
  expect_equal(lk$label[lk$code == "30"], "Imunoglobulina (IGHVZ)")
  expect_false("57" %in% lk$code)
  expect_equal(lk$label[lk$code == "076"], sipni_coverage_labels[["076"]])
  expect_equal(sum(lk$code == "072"), 1)

  # no subtotal of the dose files has a label of its own
  built_in <- sipni_dictionary("IMUNO", source = "datasus", lookup = TRUE)
  expect_true(all(c("30", "059", "076") %in% built_in$code))
  expect_false(any(sipni_subtotal_codes %in% built_in$code))
})
