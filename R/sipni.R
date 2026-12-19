# sipni functions for healthbR package
# functions to access vaccination data from the SI-PNI (Sistema de Informacao
# do Programa Nacional de Imunizacoes). Default source is the healthbr-data
# R2 mirror (Parquet, byte-identical to the Ministry's files) with automatic
# fallback to DATASUS FTP (1994-2019) / OpenDataSUS CSV (2020+).
# R2 plumbing lives in sipni_r2.R and utils-r2.R.

# ============================================================================
# internal validation functions
# ============================================================================

#' Years currently considered available for SI-PNI
#'
#' Static range (1994 up to the last year known at release time) extended
#' with the microdata years actually published on the R2 mirror, when the
#' manifest has been read this session (e.g. via `sipni_status()`).
#' Never touches the network.
#' @noRd
.sipni_available_years <- function() {
  r2_years <- .sipni_r2_microdados_years()
  sort(union(sipni_available_years, r2_years))
}


#' Validate SI-PNI year parameter
#' @noRd
.sipni_validate_year <- function(year) {
  .validate_year(
    year,
    .sipni_available_years(),
    years_fn_hint = "sipni_years()"
  )
}


#' Validate SI-PNI type parameter
#' @noRd
.sipni_validate_type <- function(type) {
  type <- toupper(type)
  valid_codes <- sipni_valid_types$code

  if (!type %in% valid_codes) {
    cli::cli_abort(c(
      "Invalid SI-PNI type: {.val {type}}.",
      "i" = "Valid types: {.val {valid_codes}}",
      "i" = "DPNI = Doses aplicadas, CPNI = Cobertura vacinal, API = Microdados 2020+."
    ))
  }

  type
}


#' Validate SI-PNI UF parameter
#' @noRd
.sipni_validate_uf <- function(uf) {
  .validate_uf(uf, sipni_uf_list)
}


#' Validate SI-PNI vars parameter (warning only)
#' @noRd
.sipni_validate_vars <- function(vars, type = "DPNI") {
  meta <- switch(
    type,
    "CPNI" = sipni_variables_cpni,
    "API" = sipni_variables_microdados,
    sipni_variables_dpni
  )
  known_vars <- meta$variable
  invalid <- vars[!vars %in% known_vars]

  if (length(invalid) > 0) {
    cli::cli_warn(c(
      "Variable(s) {.val {invalid}} not in known SI-PNI ({type}) variables.",
      "i" = "Use {.code sipni_variables(type = \"{type}\")} to see available variables.",
      "i" = "Proceeding anyway (variables will be dropped if not found)."
    ))
  }
}


# ============================================================================
# internal helper functions (FTP path, 1994-2019)
# ============================================================================

#' Build FTP URL for SI-PNI .DBF file
#' @noRd
.sipni_build_ftp_url <- function(year, uf, type = "DPNI") {
  if (year < 1994L) {
    cli::cli_abort(
      "Year {.val {year}} is not supported. SI-PNI data starts in 1994."
    )
  }

  yy <- sprintf("%02d", year %% 100)

  stringr::str_c(
    "ftp://ftp.datasus.gov.br/dissemin/publicos/PNI/DADOS/",
    type,
    uf,
    yy,
    ".DBF"
  )
}


#' Get/create SI-PNI cache directory
#' @noRd
.sipni_cache_dir <- function(cache_dir = NULL) {
  .module_cache_dir("sipni", cache_dir)
}


#' Move identifier columns to the front (cache reads return them last)
#' @noRd
.sipni_front_cols <- function(df, cols) {
  cols <- intersect(cols, names(df))
  df[, c(cols, setdiff(names(df), cols)), drop = FALSE]
}


#' Read a plain .DBF file and return as tibble
#' @noRd
.sipni_read_dbf <- function(path) {
  data <- foreign::read.dbf(path, as.is = TRUE)
  data <- lapply(data, function(x) .latin1_column_to_utf8(as.character(x)))
  tibble::as_tibble(data)
}


#' Check FTP partitioned cache for SI-PNI data
#' @return Cached tibble or NULL if not found.
#' @noRd
.sipni_ftp_check_cache <- function(uf, year, type, cache, cache_dir) {
  dataset_name <- stringr::str_c("sipni_", tolower(type), "_data")
  target_year <- as.integer(year)

  if (
    !isTRUE(cache) ||
      !.has_arrow() ||
      !.has_partitioned_cache(cache_dir, dataset_name)
  ) {
    return(NULL)
  }

  # unify_schemas: cached years may have different column sets (schema per
  # source file); the default first-file schema would silently drop columns
  ds <- arrow::open_dataset(
    file.path(cache_dir, dataset_name),
    unify_schemas = TRUE
  )
  cached <- ds |>
    dplyr::filter(.data$uf_source == uf, .data$year == target_year) |>
    dplyr::collect() |>
    .sipni_front_cols(c("year", "uf_source"))

  if (nrow(cached) > 0) cached else NULL
}


#' Download and read a SI-PNI .DBF file for one UF/year/type (FTP, 1994-2019)
#' @noRd
.sipni_download_and_read <- function(
  year,
  uf,
  type = "DPNI",
  cache = TRUE,
  cache_dir = NULL
) {
  cache_dir <- .sipni_cache_dir(cache_dir)
  dataset_name <- stringr::str_c("sipni_", tolower(type), "_data")
  target_year <- as.integer(year)
  target_uf <- uf

  # 1. check partitioned cache first (preferred path)
  cached <- .sipni_ftp_check_cache(uf, year, type, cache, cache_dir)
  if (!is.null(cached)) {
    return(cached)
  }

  # 2. download from FTP
  url <- .sipni_build_ftp_url(year, uf, type)
  temp_dbf <- tempfile(fileext = ".DBF")
  on.exit(if (file.exists(temp_dbf)) file.remove(temp_dbf), add = TRUE)

  cli::cli_inform(c(
    "i" = "Downloading SI-PNI data: {type} {uf} {year}..."
  ))

  # try with .DBF extension first, fall back to .dbf
  download_ok <- tryCatch(
    {
      .datasus_download(url, temp_dbf)
      TRUE
    },
    error = function(e) {
      FALSE
    }
  )

  if (!download_ok) {
    url_lower <- sub("\\.DBF$", ".dbf", url)
    .datasus_download(url_lower, temp_dbf)
  }

  # check file exists and size
  if (!file.exists(temp_dbf) || file.size(temp_dbf) < 100) {
    size_info <- if (file.exists(temp_dbf)) file.size(temp_dbf) else 0
    cli::cli_abort(c(
      "Downloaded file appears corrupted (too small).",
      "x" = "File size: {size_info} bytes",
      "i" = "The DATASUS FTP may be experiencing issues. Try again later."
    ))
  }

  # read .DBF directly (no DBC decompression needed)
  data <- .sipni_read_dbf(temp_dbf)

  # fix CPNI coverage decimal separator (comma -> dot)
  if (type == "CPNI" && "COBERT" %in% names(data)) {
    data$COBERT <- gsub(",", ".", data$COBERT)
  }

  # add partition columns
  data$year <- target_year
  data$uf_source <- target_uf
  cols <- names(data)
  data <- data[, c("year", "uf_source", setdiff(cols, c("year", "uf_source")))]

  # 4. write to partitioned cache
  if (isTRUE(cache)) {
    .cache_append_partitioned(
      data,
      cache_dir,
      dataset_name,
      c("uf_source", "year")
    )
  }

  data
}


# ============================================================================
# internal helper functions (CSV path, 2020+)
# ============================================================================

#' Build OpenDataSUS CSV ZIP URL for a given year and month
#' @noRd
.sipni_csv_build_url <- function(year, month) {
  month_name <- sipni_month_names[month]
  stringr::str_c(
    sipni_csv_base_url,
    "/vacinacao_",
    month_name,
    "_",
    year,
    "_csv.zip"
  )
}


#' ETag of a national CSV at the Ministry, read once per session
#' @return Character, or NULL if the source is unreachable.
#' @noRd
.sipni_csv_source_etag <- function(year, month) {
  url <- .sipni_csv_build_url(year, month)
  key <- stringr::str_c("etag:", url)
  if (is.null(.r2_env[[key]])) {
    .r2_env[[key]] <- .r2_head_etag(url)
  }
  .r2_env[[key]]
}


#' Check partitioned cache for SI-PNI CSV data
#'
#' A month the Ministry republished after it was cached counts as not found.
#' @param etag Character or NULL. Current ETag of the source file; NULL
#'   accepts whatever is cached.
#' @return Cached tibble or NULL if not found.
#' @noRd
.sipni_csv_check_cache <- function(
  uf,
  year,
  month,
  cache,
  cache_dir,
  etag = NULL
) {
  dataset_name <- "sipni_csv_data"
  target_year <- as.integer(year)
  target_month <- as.integer(month)

  if (
    !isTRUE(cache) ||
      !.has_arrow() ||
      !.has_partitioned_cache(cache_dir, dataset_name)
  ) {
    return(NULL)
  }

  keys <- list(uf_source = uf, year = target_year, month = target_month)
  if (
    !dir.exists(.cache_partition_path(cache_dir, dataset_name, keys)) ||
      !.cache_matches_source(cache_dir, dataset_name, keys, etag)
  ) {
    return(NULL)
  }

  # unify_schemas: cached years may have different column sets (schema per
  # source file); the default first-file schema would silently drop columns
  ds <- arrow::open_dataset(
    file.path(cache_dir, dataset_name),
    unify_schemas = TRUE
  )
  cached <- ds |>
    dplyr::filter(
      .data$uf_source == uf,
      .data$year == target_year,
      .data$month == target_month
    ) |>
    dplyr::collect() |>
    .sipni_front_cols(c("year", "month", "uf_source"))

  if (nrow(cached) > 0) cached else NULL
}


#' Download ZIP and extract CSV for SI-PNI
#' @return A list with csv_path and temp_dir (caller must clean up temp_dir).
#' @noRd
.sipni_csv_download_zip <- function(year, month, zip_path) {
  month_name <- sipni_month_names[month]
  own_zip <- is.null(zip_path)

  if (own_zip) {
    url <- .sipni_csv_build_url(year, month)
    cli::cli_inform(c(
      "i" = "Downloading SI-PNI CSV: {month_name} {year} (national file)..."
    ))
    zip_path <- tempfile(fileext = ".zip")
    .http_download_resumable(url, zip_path, retries = 3L, timeout = 600L)
  }

  temp_dir <- tempfile("sipni_csv")
  dir.create(temp_dir, recursive = TRUE)

  utils::unzip(zip_path, exdir = temp_dir)
  # remove ZIP immediately to free disk space (only if we own it)
  if (own_zip && file.exists(zip_path)) {
    file.remove(zip_path)
  }

  csv_files <- list.files(
    temp_dir,
    pattern = "\\.csv$",
    full.names = TRUE,
    recursive = TRUE
  )
  if (length(csv_files) == 0) {
    cli::cli_abort("No CSV file found inside the downloaded ZIP.")
  }

  list(
    csv_path = csv_files[1],
    temp_dir = temp_dir,
    own_zip = own_zip,
    zip_path = zip_path
  )
}


#' Add the partition columns (year, month, uf_source) in front of a chunk
#' @noRd
.sipni_csv_add_partition_cols <- function(data, uf, year, month) {
  data$year <- as.integer(year)
  data$month <- as.integer(month)
  data$uf_source <- uf
  .sipni_front_cols(data, c("year", "month", "uf_source"))
}


#' Header of a national CSV and the column that carries the establishment UF
#'
#' Reads one line, not the file: until 0.4.0 an unrecognised header sent
#' every row to a pseudo-UF "ALL" and the caller got an empty tibble after
#' reading the whole file (#4: the 2021 files use sg_uf_estabelecimento,
#' which the reader did not know).
#' @return list(header = character, uf_col = character or NA)
#' @noRd
.sipni_csv_header <- function(csv_path) {
  first_line <- readLines(csv_path, n = 1L, encoding = "latin1", warn = FALSE)
  # a UTF-8 byte-order mark (EF BB BF), which readr used to strip for us
  bom <- rawToChar(as.raw(c(0xef, 0xbb, 0xbf)))
  Encoding(bom) <- "latin1"
  first_line <- sub(stringr::str_c("^", bom), "", first_line)
  header <- gsub('^"|"$', "", strsplit(first_line, ";", fixed = TRUE)[[1]])
  list(header = header, uf_col = intersect(sipni_csv_uf_columns, header)[1])
}


#' Re-encode a latin1 CSV to UTF-8, block by block, replacing the file
#'
#' Arrow's dataset scanner reads UTF-8 only (the `encoding` option of
#' `csv_read_options()` is honoured by `read_csv_arrow()`, not by
#' `open_dataset()`), and the Ministry publishes the CSV in latin1. The
#' conversion works on raw bytes, `block` bytes at a time (latin1 is a
#' single-byte encoding, so any boundary is safe), with vectorised base R
#' (`.latin1_to_utf8()`): no lines are parsed and no strings are built, so
#' it holds one block in memory and runs at ~100 MB/s (measured on the
#' June 2021 file; `iconv()` on the same blocks ran at 10 MB/s and
#' `file(encoding = "latin1")` connections at 0.1 MB/s).
#'
#' The output is a directory of pieces of about `piece_bytes` each, cut at
#' line ends and without the header line, so that arrow can be handed one
#' small file at a time: scanning the whole 21 GB file as one dataset let
#' arrow read ahead of the parquet writers without bound (39-49 GB of
#' process memory, measured), whatever the writer batching. The latin1 file
#' is removed as soon as the pieces are complete.
#' @return Path of the directory of UTF-8 pieces.
#' @noRd
.sipni_csv_to_utf8 <- function(csv_path, block = 1e6, piece_bytes = 256e6) {
  utf8_dir <- stringr::str_c(csv_path, ".utf8")
  dir.create(utf8_dir, showWarnings = FALSE)
  inp <- file(csv_path, open = "rb")
  out <- NULL
  n_piece <- 0L
  piece_written <- 0
  open_piece <- function() {
    n_piece <<- n_piece + 1L
    out <<- file(
      file.path(utf8_dir, sprintf("piece-%04d.csv", n_piece)),
      open = "wb"
    )
    piece_written <<- 0
  }
  on.exit(
    {
      try(close(inp), silent = TRUE)
      if (!is.null(out)) try(close(out), silent = TRUE)
    },
    add = TRUE
  )

  # pieces are opened lazily, so a cut right before the end of the file
  # never leaves an empty piece behind
  write_piece <- function(bytes) {
    if (is.null(out)) {
      open_piece()
    }
    writeBin(.latin1_to_utf8(bytes), out)
    piece_written <<- piece_written + length(bytes)
  }

  header_done <- FALSE
  newline <- as.raw(0x0a)
  repeat {
    bytes <- readBin(inp, what = "raw", n = block)
    if (length(bytes) == 0) {
      break
    }
    if (!header_done) {
      # the pieces carry no header line: the caller already read it
      nl <- which(bytes == newline)[1]
      if (is.na(nl)) {
        next
      }
      bytes <- bytes[-seq_len(nl)]
      header_done <- TRUE
      if (length(bytes) == 0) next
    }
    if (piece_written >= piece_bytes) {
      # cut at the end of the current line so every piece holds whole rows
      nl <- which(bytes == newline)[1]
      if (!is.na(nl)) {
        write_piece(bytes[seq_len(nl)])
        close(out)
        out <- NULL
        bytes <- bytes[-seq_len(nl)]
        if (length(bytes) == 0) next
      }
    }
    write_piece(bytes)
  }
  close(inp)
  if (!is.null(out)) {
    close(out)
  }
  out <- NULL
  file.remove(csv_path)
  utf8_dir
}


#' Re-encode a raw latin1 byte vector as UTF-8 (vectorised)
#'
#' Bytes below 0x80 are unchanged; each byte b >= 0x80 becomes the pair
#' (0xC0 | b >> 6, 0x80 | b & 0x3F). Byte-identical to
#' `iconv(list(x), "latin1", "UTF-8", toRaw = TRUE)[[1]]`, ten times faster.
#' @noRd
.latin1_to_utf8 <- function(bytes) {
  hi <- bytes > as.raw(127L)
  if (!any(hi)) {
    return(bytes)
  }
  out <- rep(bytes, times = 1L + hi)
  second <- cumsum(1L + hi)[hi] # output index of each pair's 2nd byte
  v <- as.integer(bytes[hi])
  out[second - 1L] <- as.raw(bitwOr(192L, bitwShiftR(v, 6L)))
  out[second] <- as.raw(bitwOr(128L, bitwAnd(v, 63L)))
  out
}


#' Open UTF-8 headerless CSV piece(s) as an arrow dataset: all utf8, ';'
#'
#' Same reading conventions as the readr fallback (all character, "" and
#' "NA" are missing), so the cache holds the same values whichever engine
#' filled it.
#' @param path One piece, or the directory of pieces.
#' @noRd
.sipni_csv_arrow_dataset <- function(path, header) {
  fields <- lapply(header, function(x) arrow::utf8())
  names(fields) <- header
  arrow::open_dataset(
    path,
    format = "csv",
    schema = arrow::schema(fields),
    read_options = arrow::csv_read_options(
      skip_rows = 0L,
      column_names = header
    ),
    parse_options = arrow::csv_parse_options(delimiter = ";"),
    convert_options = arrow::csv_convert_options(
      strings_can_be_null = TRUE,
      null_values = c("", "NA")
    )
  )
}


#' Stream the national CSV through arrow and return the requested UF
#'
#' Nothing of the file is materialized in R: the CSV is re-encoded to UTF-8
#' into pieces of ~256 MB (see `.sipni_csv_to_utf8()`, which removes the
#' latin1 original), then with `cache = TRUE` arrow scans one piece at a
#' time and appends it to the hive-partitioned parquet dataset (one
#' partition per UF) in a staging directory, which is then moved into the
#' cache; the requested UF is read back from the cache. With `cache = FALSE`
#' only the requested UF is collected. Peak memory is one piece plus arrow's
#' buffers and the requested UF, whatever the size of the file (the June
#' 2021 file has 41.8M rows / 21 GB).
#' @noRd
.sipni_csv_ingest_arrow <- function(
  csv_path,
  header,
  uf_col,
  uf,
  year,
  month,
  cache,
  cache_dir
) {
  target_year <- as.integer(year)
  target_month <- as.integer(month)
  utf8_dir <- .sipni_csv_to_utf8(csv_path)
  # arrow keeps a file open until the dataset object is collected; on
  # Windows an open file cannot be removed, so references are dropped and
  # gc() called before the removal below (the on.exit is only a fallback)
  on.exit(unlink(utf8_dir, recursive = TRUE), add = TRUE)
  pieces <- list.files(utf8_dir, pattern = "\\.csv$", full.names = TRUE)

  query <- function(path) {
    .sipni_csv_arrow_dataset(path, header) |>
      dplyr::mutate(
        uf_source = toupper(!!rlang::sym(uf_col)),
        year = !!target_year,
        month = !!target_month
      ) |>
      # rows with no establishment UF cannot be attributed to any state
      dplyr::filter(!is.na(.data$uf_source))
  }

  if (!isTRUE(cache)) {
    out <- query(utf8_dir) |>
      dplyr::filter(.data$uf_source == !!uf) |>
      dplyr::collect()
    invisible(gc(verbose = FALSE))
    return(.sipni_front_cols(
      tibble::as_tibble(out),
      c("year", "month", "uf_source")
    ))
  }

  staging_root <- file.path(cache_dir, "sipni_csv_staging")
  dir.create(staging_root, recursive = TRUE, showWarnings = FALSE)
  spill_dir <- tempfile("month_", tmpdir = staging_root)
  on.exit(
    {
      unlink(spill_dir, recursive = TRUE)
      if (
        length(list.files(staging_root, all.files = TRUE, no.. = TRUE)) == 0
      ) {
        unlink(staging_root, recursive = TRUE)
      }
    },
    add = TRUE
  )

  # one piece at a time: scanning the whole file as one dataset let arrow
  # read ahead of the parquet writers without bound (39-49 GB measured on
  # the June 2021 file, whatever the writer batching). Each piece gets its
  # own file basename, so a partition accumulates one file per piece.
  staged <- file.path(spill_dir, "sipni_csv_data")
  for (i in seq_along(pieces)) {
    arrow::write_dataset(
      query(pieces[i]),
      path = staged,
      format = "parquet",
      partitioning = c("uf_source", "year", "month"),
      basename_template = stringr::str_c("part-", i, "-{i}.parquet"),
      existing_data_behavior = "overwrite"
    )
    # arrow memory referenced from R: R's own allocations are too few to
    # trigger a collection by themselves
    invisible(gc(verbose = FALSE))
    file.remove(pieces[i])
  }
  .sipni_csv_spill_commit(spill_dir, cache_dir)

  cached <- .sipni_csv_check_cache(uf, year, month, TRUE, cache_dir)
  if (is.null(cached)) tibble::tibble() else cached
}


#' Fallback without arrow: readr in chunks, keeping only the requested UF
#'
#' The other UFs are discarded (the partitioned CSV cache cannot be written
#' or read without arrow). Until 0.4.0 this reader kept every UF in memory
#' until the end of the file (#4).
#' @noRd
.sipni_csv_ingest_readr <- function(
  csv_path,
  uf_col,
  uf,
  year,
  month,
  cache,
  cache_dir,
  chunk_size = 100000L
) {
  target_chunks <- list()
  callback <- readr::SideEffectChunkCallback$new(function(chunk, pos) {
    uf_vals <- toupper(chunk[[uf_col]])
    keep <- !is.na(uf_vals) & uf_vals == uf
    if (any(keep)) {
      target_chunks[[length(target_chunks) + 1L]] <<- chunk[
        keep,
        ,
        drop = FALSE
      ]
    }
    invisible(NULL)
  })

  readr::read_delim_chunked(
    csv_path,
    callback = callback,
    delim = ";",
    chunk_size = as.integer(chunk_size),
    locale = readr::locale(encoding = "latin1"),
    col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE,
    progress = FALSE
  )

  out <- dplyr::bind_rows(target_chunks)
  if (nrow(out) == 0) {
    return(tibble::tibble())
  }
  out <- .sipni_csv_add_partition_cols(out, uf, year, month)
  if (isTRUE(cache)) {
    .cache_append_partitioned(
      out,
      cache_dir,
      "sipni_csv_data",
      c("uf_source", "year", "month")
    )
  }
  out
}


#' Read one national CSV: find the UF column, pick the engine, warn if empty
#' @return A tibble for the requested UF (empty, with a warning, if none).
#' @noRd
.sipni_csv_ingest <- function(csv_path, uf, year, month, cache, cache_dir) {
  month_name <- sipni_month_names[month]
  hdr <- .sipni_csv_header(csv_path)

  if (is.na(hdr$uf_col)) {
    cli::cli_warn(c(
      "!" = "No UF column found in the SI-PNI CSV for {month_name} {year}.",
      "i" = "Looked for {.val {sipni_csv_uf_columns}}; the file has {length(hdr$header)} column{?s}: {.val {utils::head(hdr$header, 8)}}{if (length(hdr$header) > 8) ', ...' else ''}.",
      "i" = "Nothing can be returned for UF={uf}; please report this header at {.url https://github.com/SidneyBissoli/healthbR/issues}."
    ))
    return(tibble::tibble())
  }

  if (.has_arrow()) {
    cli::cli_inform(c(
      "i" = if (isTRUE(cache)) {
        "Reading {month_name} {year} into the cache (all UFs), then returning {uf}..."
      } else {
        "Reading {month_name} {year}, keeping only {uf}..."
      }
    ))
    result <- .sipni_csv_ingest_arrow(
      csv_path,
      hdr$header,
      hdr$uf_col,
      uf,
      year,
      month,
      cache,
      cache_dir
    )
  } else {
    cli::cli_inform(c(
      "i" = "Reading {month_name} {year}, keeping only {uf} (install {.pkg arrow} to cache the other UFs)..."
    ))
    result <- .sipni_csv_ingest_readr(
      csv_path,
      hdr$uf_col,
      uf,
      year,
      month,
      cache,
      cache_dir
    )
  }

  if (nrow(result) == 0) {
    cli::cli_warn(c(
      "!" = "No data found for UF={uf} in {month_name} {year}.",
      "i" = "The CSV may not contain data for this UF/month."
    ))
    return(tibble::tibble())
  }
  result
}


#' Move the staged partitions into the real cache dataset
#'
#' Only called after the whole CSV was read, so a partition is either absent
#' from the cache or complete -- an interrupted read never leaves a partial
#' UF behind that `.sipni_csv_check_cache()` would later serve as if whole.
#' @noRd
.sipni_csv_spill_commit <- function(spill_dir, cache_dir) {
  staged <- file.path(spill_dir, "sipni_csv_data")
  if (!dir.exists(staged)) {
    return(invisible(0L))
  }
  final <- file.path(cache_dir, "sipni_csv_data")

  # leaf partition directories: uf_source=XX/year=YYYY/month=M
  leaves <- list.dirs(staged, recursive = TRUE, full.names = FALSE)
  leaves <- leaves[grepl("^uf_source=[^/]+/year=[^/]+/month=[^/]+$", leaves)]

  n_moved <- 0L
  for (leaf in leaves) {
    dest <- file.path(final, leaf)
    dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
    # the staged copy is a complete month for that UF; it replaces whatever
    # an earlier run left there (e.g. the same UF written as a target before)
    if (dir.exists(dest)) {
      unlink(dest, recursive = TRUE)
    }
    if (file.rename(file.path(staged, leaf), dest)) {
      n_moved <- n_moved + 1L
    } else {
      cli::cli_warn(
        "Failed to move staged SI-PNI partition {.path {leaf}} into the cache."
      )
    }
  }
  invisible(n_moved)
}


#' Process national SI-PNI CSV for one month, caching ALL UFs
#'
#' Downloads the national monthly CSV ZIP from OpenDataSUS and hands the CSV
#' to `.sipni_csv_ingest()`. With `cache = TRUE` and arrow installed the
#' whole file is streamed into the partitioned cache (one partition per UF),
#' so a second request for a different UF of the same month is served from
#' the cache without downloading the ~1.4 GB ZIP again -- and, unlike before
#' #4, without ever holding the national file in RAM.
#'
#' @param year Integer. Year.
#' @param month Integer. Month (1-12).
#' @param uf Character. The UF to return.
#' @param cache Logical. Whether to use caching.
#' @param cache_dir Character or NULL. Cache directory.
#' @param zip_path Character or NULL. Path to an already-downloaded ZIP file.
#'   If provided, skips downloading. Used by `.sipni_csv_download_months()`
#'   for concurrent download + sequential processing.
#'
#' @return A tibble with data for the requested UF.
#' @noRd
.sipni_csv_process_national <- function(
  year,
  month,
  uf,
  cache = TRUE,
  cache_dir = NULL,
  zip_path = NULL
) {
  cache_dir <- .sipni_cache_dir(cache_dir)

  # 1. check partitioned cache first (preferred path)
  etag <- if (isTRUE(cache)) .sipni_csv_source_etag(year, month) else NULL
  cached <- .sipni_csv_check_cache(uf, year, month, cache, cache_dir, etag)
  if (!is.null(cached)) {
    return(cached)
  }

  # 2. download ZIP and extract CSV
  zip_info <- .sipni_csv_download_zip(year, month, zip_path)
  if (zip_info$own_zip) {
    on.exit(
      if (file.exists(zip_info$zip_path)) file.remove(zip_info$zip_path),
      add = TRUE
    )
  }
  on.exit(unlink(zip_info$temp_dir, recursive = TRUE), add = TRUE)

  # 3. stream the CSV (arrow: all UFs into the cache; readr: requested UF only)
  result <- .sipni_csv_ingest(
    zip_info$csv_path,
    uf,
    year,
    month,
    cache,
    cache_dir
  )
  if (isTRUE(cache)) {
    for (u in sipni_uf_list) {
      .cache_stamp(
        cache_dir,
        "sipni_csv_data",
        list(
          uf_source = u,
          year = as.integer(year),
          month = as.integer(month)
        ),
        etag
      )
    }
  }
  result
}


#' Check cache for multiple months, return cached results and months needing download
#' @return A list with cached_results (list of tibbles) and needs_download (integer).
#' @noRd
.sipni_csv_collect_cached <- function(months, uf, year, cache, cache_dir) {
  needs_download <- integer(0)
  cached_results <- list()

  for (m in months) {
    etag <- if (isTRUE(cache)) .sipni_csv_source_etag(year, m) else NULL
    cached <- .sipni_csv_check_cache(uf, year, m, cache, cache_dir, etag)
    if (!is.null(cached)) {
      cached_results <- c(cached_results, list(cached))
    } else {
      needs_download <- c(needs_download, m)
    }
  }

  list(cached_results = cached_results, needs_download = needs_download)
}


#' Download and process months that are not cached
#' @return A list of tibbles with downloaded data.
#' @noRd
.sipni_csv_fetch_needed <- function(
  needs_download,
  year,
  uf,
  cache,
  cache_dir
) {
  downloaded_results <- list()
  if (length(needs_download) == 0) {
    return(downloaded_results)
  }

  if (length(needs_download) > 1) {
    urls <- vapply(
      needs_download,
      function(m) {
        .sipni_csv_build_url(year, m)
      },
      character(1)
    )

    zip_paths <- vapply(
      needs_download,
      function(m) {
        tempfile(fileext = ".zip")
      },
      character(1)
    )

    cli::cli_inform(c(
      "i" = "Downloading {length(needs_download)} SI-PNI CSV file(s) concurrently..."
    ))
    dl_results <- .multi_download(
      urls,
      zip_paths,
      max_concurrent = 6L,
      timeout = 600L
    )

    for (idx in seq_along(needs_download)) {
      m <- needs_download[idx]
      if (dl_results$success[idx]) {
        tryCatch(
          {
            data <- .sipni_csv_process_national(
              year,
              m,
              uf,
              cache = cache,
              cache_dir = cache_dir,
              zip_path = zip_paths[idx]
            )
            if (nrow(data) > 0) {
              downloaded_results <- c(downloaded_results, list(data))
            }
          },
          error = function(e) {
            NULL
          }
        )
      }
      # clean up ZIP
      if (file.exists(zip_paths[idx])) file.remove(zip_paths[idx])
    }
  } else {
    # single month: use .sipni_csv_process_national directly (it downloads)
    tryCatch(
      {
        data <- .sipni_csv_process_national(
          year,
          needs_download[1],
          uf,
          cache = cache,
          cache_dir = cache_dir
        )
        if (nrow(data) > 0) {
          downloaded_results <- c(downloaded_results, list(data))
        }
      },
      error = function(e) {
        NULL
      }
    )
  }

  downloaded_results
}


#' Download multiple month ZIPs concurrently, then process each
#'
#' Uses `.multi_download()` to fetch all month ZIPs in parallel, then
#' processes each sequentially with `.sipni_csv_process_national()`.
#'
#' @param year Integer. Year.
#' @param months Integer vector. Months to download.
#' @param uf Character. UF to return.
#' @param cache Logical. Whether to use caching.
#' @param cache_dir Character or NULL. Cache directory.
#'
#' @return A tibble with data for the requested UF across all months.
#' @noRd
.sipni_csv_download_months <- function(
  year,
  months,
  uf,
  cache = TRUE,
  cache_dir = NULL
) {
  cache_dir <- .sipni_cache_dir(cache_dir)

  # check which months are cached vs need downloading
  cache_info <- .sipni_csv_collect_cached(months, uf, year, cache, cache_dir)

  # download months that are not cached
  downloaded_results <- .sipni_csv_fetch_needed(
    cache_info$needs_download,
    year,
    uf,
    cache,
    cache_dir
  )

  all_results <- c(cache_info$cached_results, downloaded_results)

  if (length(all_results) == 0) {
    return(tibble::tibble())
  }

  dplyr::bind_rows(all_results)
}


#' Download and read SI-PNI data from OpenDataSUS CSV for one UF/year
#' @noRd
.sipni_api_download_and_read <- function(
  year,
  uf,
  month = 1L:12L,
  cache = TRUE,
  cache_dir = NULL
) {
  .sipni_csv_download_months(
    year,
    month,
    uf,
    cache = cache,
    cache_dir = cache_dir
  )
}


# ============================================================================
# exported functions
# ============================================================================

#' List Available SI-PNI Years
#'
#' Returns an integer vector with years for which vaccination data are
#' available.
#'
#' @return An integer vector of available years (1994 onwards).
#'
#' @details
#' SI-PNI data come in two eras:
#' \itemize{
#'   \item **1994--2019**: Aggregated data (doses applied and coverage).
#'   \item **2020+**: Individual-level microdata (one row per vaccination
#'     dose), published monthly.
#' }
#' The returned vector is a static range extended with the microdata years
#' actually published on the healthbr-data R2 mirror once its manifest has
#' been read in the session (e.g. after calling
#' \code{\link{sipni_status}()}); this function itself never touches the
#' network. Use \code{\link{sipni_status}()} for month-level availability.
#'
#' @export
#' @family sipni
#'
#' @examples
#' sipni_years()
sipni_years <- function() {
  .sipni_available_years()
}


#' SI-PNI Module Information
#'
#' Displays information about the National Immunization Program Information
#' System (SI-PNI), including data sources, available years, file types,
#' and usage guidance.
#'
#' @return A list with module information (invisibly).
#'
#' @export
#' @family sipni
#'
#' @examples
#' sipni_info()
sipni_info <- function() {
  yr_range <- range(.sipni_available_years())

  cli::cli_h1(
    "SI-PNI \u2014 Sistema de Informa\u00e7\u00e3o do Programa Nacional de Imuniza\u00e7\u00f5es"
  )

  cli::cli_text("")
  cli::cli_text("Fonte:          Minist\u00e9rio da Sa\u00fade / DATASUS")
  cli::cli_text(
    "Acesso:         Espelho R2 healthbr-data (padr\u00e3o) com fallback DATASUS"
  )
  cli::cli_text(
    "Dados:          Agregados (1994-2019) e microdados individuais (2020+)"
  )
  cli::cli_text("Granularidade:  Anual/UF (agregados), Mensal/UF (microdados)")

  cli::cli_h2("Fontes de dados")
  cli::cli_bullets(c(
    "*" = "R2 healthbr-data (padr\u00e3o): Parquet id\u00eantico \u00e0 fonte, s\u00e9rie completa",
    "*" = "FTP DATASUS (1994\u20132019): Dados agregados (DPNI/CPNI) em .DBF",
    "*" = "OpenDataSUS CSV (2020+): Microdados individuais (1 linha por dose);",
    " " = "  arquivo nacional por m\u00eas, de 1 a 2 GB"
  ))

  cli::cli_h2("Dados dispon\u00edveis")
  cli::cli_bullets(c(
    "*" = "{.fun sipni_data}: Dados de vacina\u00e7\u00e3o (doses, cobertura ou microdados)",
    " " = "  Anos: {yr_range[1]}\u2013{yr_range[2]}",
    "*" = "{.fun sipni_variables}: Lista de vari\u00e1veis dispon\u00edveis",
    "*" = "{.fun sipni_dictionary}: Dicion\u00e1rio com categorias (FTP)"
  ))

  cli::cli_h2("Tipos de arquivo")
  for (i in seq_len(nrow(sipni_valid_types))) {
    cli::cli_text(
      "  {sipni_valid_types$code[i]}   {sipni_valid_types$name[i]} \u2014 {sipni_valid_types$description[i]}"
    )
  }

  cli::cli_h2("Vari\u00e1veis-chave (DPNI)")
  cli::cli_text("  IMUNO      C\u00f3digo do imunobiol\u00f3gico")
  cli::cli_text("  QT_DOSE    Quantidade de doses aplicadas")
  cli::cli_text(
    "  DOSE       Tipo de dose (1\u00aa, 2\u00aa, Refor\u00e7o, etc.)"
  )
  cli::cli_text("  FX_ETARIA  Faixa et\u00e1ria")
  cli::cli_text(
    "  MUNIC      Munic\u00edpio (IBGE; 7 d\u00edgitos at\u00e9 2012, 6 depois)"
  )

  cli::cli_h2("Vari\u00e1veis-chave (microdados 2020+, R2)")
  cli::cli_text("  ds_nome            Nome da vacina")
  cli::cli_text("  ds_tipo_dose       Descri\u00e7\u00e3o da dose")
  cli::cli_text("  tp_sexo_paciente   Sexo do paciente (M/F)")
  cli::cli_text("  nu_idade_paciente  Idade do paciente")
  cli::cli_text("  dt_vacina          Data da vacina\u00e7\u00e3o")

  cli::cli_text("")
  cli::cli_alert_info(
    "1994-2019: Dados agregados (contagens por munic\u00edpio/vacina/faixa)."
  )
  cli::cli_alert_info(
    "2020+: Microdados individuais (1 linha por dose aplicada)."
  )
  cli::cli_alert_info(
    "Use {.arg month} em {.fun sipni_data} para filtrar meses (2020+)."
  )
  cli::cli_alert_info(
    "Use {.fun sipni_status} para ver a disponibilidade real no espelho R2."
  )

  invisible(list(
    name = "SI-PNI - Sistema de Informa\u00e7\u00e3o do Programa Nacional de Imuniza\u00e7\u00f5es",
    source = "healthbr-data R2 (Parquet) + DATASUS FTP + OpenDataSUS CSV",
    years = .sipni_available_years(),
    n_types = nrow(sipni_valid_types),
    n_variables_dpni = nrow(sipni_variables_dpni),
    n_variables_cpni = nrow(sipni_variables_cpni),
    n_variables_api = nrow(sipni_variables_microdados),
    n_variables_microdados = nrow(sipni_variables_microdados),
    url_r2 = stringr::str_c(healthbr_r2_pub_domain, "/sipni/"),
    url_ftp = "ftp://ftp.datasus.gov.br/dissemin/publicos/PNI/",
    url_csv = sipni_csv_base_url
  ))
}


#' List SI-PNI Variables
#'
#' Returns a tibble with available variables in the SI-PNI data,
#' including descriptions and value types.
#'
#' @param type Character. File type to show variables for.
#'   \code{"DPNI"} (default) for doses applied (1994-2019),
#'   \code{"CPNI"} for coverage (1994-2019), or \code{"API"} for
#'   individual-level microdata (2020+).
#' @param search Character. Optional search term to filter variables by
#'   name or description. Case-insensitive and accent-insensitive.
#' @param source Character. \code{"r2"} (default) or \code{"datasus"}. Both
#'   sources have the same columns, so the result is the same.
#'
#' @return A tibble with columns: variable, description, type, section.
#'
#' @export
#' @family sipni
#'
#' @examples
#' sipni_variables()
#' sipni_variables(type = "CPNI")
#' sipni_variables(type = "API")
#' sipni_variables(type = "API", source = "datasus")
#' sipni_variables(search = "dose")
sipni_variables <- function(
  type = "DPNI",
  search = NULL,
  source = c("r2", "datasus")
) {
  type <- .sipni_validate_type(type)
  source <- match.arg(source)
  result <- switch(
    type,
    "CPNI" = sipni_variables_cpni,
    "API" = sipni_variables_microdados,
    sipni_variables_dpni
  )

  result <- .search_metadata(result, search, c("variable", "description"))

  result
}


#' SI-PNI Data Dictionary
#'
#' Returns a tibble with the data dictionary for the SI-PNI aggregated data
#' (1994--2019), including variable descriptions and category labels.
#'
#' @param variable Character. If provided, returns dictionary for a specific
#'   variable only. Default: NULL (returns all variables).
#' @param source Character vector. \code{"r2"} (default) reads the full
#'   dictionaries published by the healthbr-data mirror (converted from the
#'   Ministry's original .cnv/.dbf files, including the \code{source_codes}
#'   traceability column); \code{"datasus"} uses the abridged dictionary
#'   built into the package. With the default \code{c("r2", "datasus")},
#'   the built-in dictionary is used automatically if the mirror is
#'   unreachable.
#' @param cache Logical. If TRUE (default), caches the R2 dictionary
#'   locally after the first read.
#' @param cache_dir Character. Cache directory. Default:
#'   \code{tools::R_user_dir("healthbR", "cache")}.
#' @param lookup Logical. If TRUE, returns a **data-code lookup**: one row
#'   per value as it appears in the data columns (the .cnv
#'   \code{source_codes}, expanded), ready to join against
#'   \code{sipni_data()} results. Default FALSE returns the dictionaries in
#'   their published form. See Details -- for decoding data you almost
#'   always want \code{lookup = TRUE}.
#'
#' @return A tibble with columns: variable, description, code, label (and
#'   \code{source_codes} when served from R2 with \code{lookup = FALSE} --
#'   the original data codes each dictionary entry groups, for
#'   traceability to the .cnv files).
#'
#' @details
#' The dictionary covers aggregated data variables (DPNI/CPNI, 1994--2019):
#' IMUNO (separately for doses and coverage), DOSE, FX_ETARIA, ANO, MES.
#' API microdata (2020+) has description fields embedded in the data
#' itself (e.g., \code{ds_nome}, \code{no_raca_cor_paciente}),
#' so a separate dictionary is not needed.
#'
#' **code vs source_codes.** In the Ministry's .cnv dictionary files,
#' \code{code} is a sequential category code and \code{source_codes} holds
#' the value(s) actually found in the data -- possibly several per label
#' (comma-separated or ranges), reflecting code changes over the years.
#' Joining data against \code{code} silently decodes to the wrong labels.
#' Use \code{lookup = TRUE} to get one row per data code. When more than
#' one category claims the same data code, the more specific claim wins:
#' explicitly listed codes take precedence over codes that only fall
#' inside a range -- ranges are residual catch-alls by construction (e.g.
#' FX_ETARIA "Idade ignorada" spans \code{00-99} and must not override the
#' explicit age groups). The built-in fallback dictionary
#' (\code{source = "datasus"}) is already stored as a data-code lookup, so
#' \code{lookup} has no effect there.
#'
#' @export
#' @family sipni
#'
#' @examples
#' # built-in fallback dictionary: no network, no cache
#' sipni_dictionary(source = "datasus")
#' sipni_dictionary("IMUNO", source = "datasus")
#'
#' # join-ready lookup (data code -> label)
#' sipni_dictionary("IMUNO", source = "datasus", lookup = TRUE)
#' @examplesIf interactive()
#' # official .cnv dictionaries from the healthbr-data mirror (downloads once)
#' sipni_dictionary()
#' sipni_dictionary("DOSE")
sipni_dictionary <- function(
  variable = NULL,
  source = c("r2", "datasus"),
  cache = TRUE,
  cache_dir = NULL,
  lookup = FALSE
) {
  sources <- .resolve_sources(source)

  result <- NULL
  if ("r2" %in% sources && .has_arrow()) {
    result <- tryCatch(
      .sipni_fix_dictionary(
        .sipni_r2_dictionary(cache = cache, cache_dir = cache_dir)
      ),
      error = function(e) NULL
    )
    if (is.null(result) && !"datasus" %in% sources) {
      cli::cli_abort(c(
        "Could not read the SI-PNI dictionaries from the R2 mirror.",
        "i" = "Use {.code source = \"datasus\"} for the built-in dictionary."
      ))
    }
    if (is.null(result)) {
      cli::cli_warn(c(
        "!" = "R2 dictionaries unreachable; using the built-in dictionary."
      ))
    }
  }
  if (is.null(result)) {
    if (!"datasus" %in% sources && !"r2" %in% sources) {
      cli::cli_abort("No usable {.arg source} for the dictionary.")
    }
    if ("r2" %in% sources && !"datasus" %in% sources && !.has_arrow()) {
      .r2_check_arrow()
    }
    result <- sipni_dictionary_data
  }

  # data-code lookup: expand .cnv source_codes into one row per data code
  # (the built-in fallback is already stored in this shape)
  if (isTRUE(lookup) && "source_codes" %in% names(result)) {
    result <- .sipni_expand_dict_lookup(result)
  }

  if (!is.null(variable)) {
    variable <- toupper(variable)
    result <- result[result$variable %in% variable, ]

    if (nrow(result) == 0) {
      cli::cli_warn(c(
        "Variable {.val {variable}} not found in SI-PNI dictionary.",
        "i" = "Use {.code sipni_dictionary()} to see all available variables.",
        "i" = "Note: API data (2020+) has descriptions embedded in the data."
      ))
    }
  }

  result
}


# ============================================================================
# internal subfunctions for sipni_data (cyclomatic complexity reduction)
# ============================================================================

#' Resolve and validate all sipni_data parameters
#' @return Named list with ftp_years, api_years, type, month_vals,
#'   target_ufs, effective_type
#' @noRd
.sipni_resolve_params <- function(year, type, uf, month, vars, missing_type) {
  year <- .sipni_validate_year(year)
  if (!is.null(uf)) {
    uf <- .sipni_validate_uf(uf)
  }

  ftp_years <- year[year %in% sipni_ftp_years]
  api_years <- year[year %in% sipni_api_years]

  if (length(ftp_years) > 0) {
    type <- .sipni_validate_type(type)
  }

  if (
    length(api_years) > 0 &&
      !missing_type &&
      toupper(type) %in%
        c("DPNI", "CPNI")
  ) {
    cli::cli_warn(c(
      "!" = "{.arg type} is ignored for years >= 2020 (API microdata).",
      "i" = "API data is always individual-level microdata (no DPNI/CPNI)."
    ))
  }

  month_vals <- .validate_month(month)

  effective_type <- if (length(api_years) > 0) "API" else type
  if (!is.null(vars)) {
    .sipni_validate_vars(vars, type = effective_type)
  }

  target_ufs <- if (!is.null(uf)) toupper(uf) else sipni_uf_list

  list(
    year = year,
    ftp_years = ftp_years,
    api_years = api_years,
    type = type,
    month_vals = month_vals,
    target_ufs = target_ufs,
    uf = uf
  )
}


#' Try lazy return from FTP partitioned cache
#' @return Lazy query object or NULL.
#' @noRd
.sipni_lazy_ftp <- function(ftp_years, type, target_ufs, backend, cache_dir) {
  if (length(ftp_years) == 0) {
    return(NULL)
  }

  ftp_ds_name <- stringr::str_c("sipni_", tolower(type), "_data")
  .lazy_return(
    cache_dir,
    ftp_ds_name,
    backend,
    filters = list(year = ftp_years, uf_source = target_ufs),
    select_cols = NULL,
    complete = TRUE
  )
}


#' Try lazy return from CSV partitioned cache
#' @return Lazy query object or NULL.
#' @noRd
.sipni_lazy_csv <- function(
  api_years,
  target_ufs,
  month_vals,
  backend,
  cache_dir
) {
  if (length(api_years) == 0) {
    return(NULL)
  }

  # a month republished since it was cached has to be downloaded again
  combos <- expand.grid(
    uf_source = target_ufs,
    year = as.integer(api_years),
    month = as.integer(month_vals %||% 1:12),
    stringsAsFactors = FALSE
  )
  for (i in seq_len(nrow(combos))) {
    keys <- as.list(combos[i, ])
    cached <- dir.exists(
      .cache_partition_path(cache_dir, "sipni_csv_data", keys)
    )
    if (
      !cached ||
        !.cache_matches_source(
          cache_dir,
          "sipni_csv_data",
          keys,
          .sipni_csv_source_etag(keys$year, keys$month)
        )
    ) {
      return(NULL)
    }
  }

  csv_filters <- list(year = api_years, uf_source = target_ufs)
  if (!is.null(month_vals) && length(month_vals) < 12) {
    csv_filters$month <- as.integer(month_vals)
  }
  .lazy_return(
    cache_dir,
    "sipni_csv_data",
    backend,
    filters = csv_filters,
    select_cols = NULL,
    complete = TRUE
  )
}


#' Pre-download lazy evaluation check for sipni_data
#' @return Lazy query object or NULL
#' @noRd
.sipni_try_lazy_pre <- function(params, lazy, backend, cache_dir, parse) {
  if (!isTRUE(lazy)) {
    return(NULL)
  }

  if (isTRUE(parse)) {
    cli::cli_inform("{.arg parse} is ignored when {.arg lazy} is TRUE.")
  }

  cache_dir_resolved <- .sipni_cache_dir(cache_dir)

  # try FTP partitioned cache (years <= 2019)
  ftp_ds <- .sipni_lazy_ftp(
    params$ftp_years,
    params$type,
    params$target_ufs,
    backend,
    cache_dir_resolved
  )
  if (!is.null(ftp_ds) && length(params$api_years) == 0) {
    .sipni_warn_lazy(params, "datasus")
    return(ftp_ds)
  }

  # try CSV partitioned cache (years >= 2020)
  csv_ds <- .sipni_lazy_csv(
    params$api_years,
    params$target_ufs,
    params$month_vals,
    backend,
    cache_dir_resolved
  )
  if (!is.null(csv_ds) && length(params$ftp_years) == 0) {
    .sipni_warn_lazy(params, "datasus")
    return(csv_ds)
  }

  NULL
}


#' Download FTP batch for sipni_data
#' @return Named list with results (list of tibbles) and failed_labels (char)
#' @noRd
.sipni_download_ftp <- function(ftp_years, target_ufs, type, cache, cache_dir) {
  if (length(ftp_years) == 0) {
    return(list(results = list(), failed_labels = character(0)))
  }

  ftp_combos <- expand.grid(
    year = ftp_years,
    uf = target_ufs,
    stringsAsFactors = FALSE
  )

  n_ftp <- nrow(ftp_combos)
  if (n_ftp > 1) {
    cli::cli_inform(c(
      "i" = "Downloading {n_ftp} FTP file(s) ({length(unique(ftp_combos$uf))} UF(s) x {length(unique(ftp_combos$year))} year(s))..."
    ))
  }

  ftp_labels <- paste(ftp_combos$uf, ftp_combos$year)

  ftp_results <- .map_parallel(
    seq_len(n_ftp),
    .delay = 0.5,
    .progress = "Downloading",
    function(i) {
      tryCatch(
        {
          .sipni_download_and_read(
            ftp_combos$year[i],
            ftp_combos$uf[i],
            type = type,
            cache = cache,
            cache_dir = cache_dir
          )
        },
        error = function(e) NULL
      )
    }
  )

  ftp_succeeded <- !vapply(ftp_results, is.null, logical(1))

  list(
    results = ftp_results[ftp_succeeded],
    failed_labels = ftp_labels[!ftp_succeeded]
  )
}


#' Download API/CSV batch for sipni_data
#' @return Named list with results (list of tibbles) and failed_labels (char)
#' @noRd
.sipni_download_api <- function(
  api_years,
  target_ufs,
  month_vals,
  cache,
  cache_dir
) {
  if (length(api_years) == 0) {
    return(list(results = list(), failed_labels = character(0)))
  }

  api_combos <- expand.grid(
    year = api_years,
    uf = target_ufs,
    stringsAsFactors = FALSE
  )

  n_api <- nrow(api_combos)
  if (n_api > 0) {
    cli::cli_inform(c(
      "i" = "Downloading {n_api} CSV request(s) ({length(unique(api_combos$uf))} UF(s) x {length(unique(api_combos$year))} year(s))..."
    ))
  }

  api_labels <- paste(api_combos$uf, api_combos$year)

  api_results <- .map_parallel(
    seq_len(n_api),
    .progress = "Downloading",
    function(i) {
      tryCatch(
        {
          data <- .sipni_api_download_and_read(
            api_combos$year[i],
            api_combos$uf[i],
            month = month_vals,
            cache = cache,
            cache_dir = cache_dir
          )
          if (nrow(data) == 0) {
            return(NULL)
          }
          data
        },
        error = function(e) NULL
      )
    }
  )

  api_succeeded <- !vapply(api_results, is.null, logical(1))

  list(
    results = api_results[api_succeeded],
    failed_labels = api_labels[!api_succeeded]
  )
}


#' Fetch one era (aggregates 1994-2019 or microdata 2020+) trying each
#' source in priority order
#'
#' @param era "ftp" (aggregates) or "api" (microdata).
#' @param sources Character vector from `.resolve_sources()` (priority order).
#' @return list(results, failed_labels, source) -- `source` is the source
#'   that actually served the data (NA if all failed).
#' @noRd
.sipni_fetch_era <- function(era, params, sources, cache, cache_dir, creds) {
  empty <- list(
    results = list(),
    failed_labels = character(0),
    source = NA_character_
  )
  years <- if (era == "ftp") params$ftp_years else params$api_years
  if (length(years) == 0) {
    return(empty)
  }

  last <- empty
  for (i in seq_along(sources)) {
    s <- sources[i]
    res <- tryCatch(
      {
        if (s == "r2") {
          if (era == "ftp") {
            .sipni_r2_fetch_agregados(
              params$type,
              years,
              params$target_ufs,
              cache,
              cache_dir,
              creds
            )
          } else {
            .sipni_r2_fetch_microdados(
              years,
              params$month_vals,
              params$target_ufs,
              cache,
              cache_dir,
              creds
            )
          }
        } else {
          if (era == "ftp") {
            .sipni_download_ftp(
              years,
              params$target_ufs,
              params$type,
              cache,
              cache_dir
            )
          } else {
            .sipni_download_api(
              years,
              params$target_ufs,
              params$month_vals,
              cache,
              cache_dir
            )
          }
        }
      },
      error = function(e) {
        cli::cli_warn("Source {.val {s}} failed: {conditionMessage(e)}")
        NULL
      }
    )

    if (!is.null(res) && length(res$results) > 0) {
      res$source <- s
      return(res)
    }
    if (!is.null(res)) {
      last <- res
    }
    if (i < length(sources)) {
      cli::cli_warn(c(
        "!" = "No data from source {.val {s}}; falling back to {.val {sources[i + 1]}}."
      ))
    }
  }
  last$source <- NA_character_
  last
}


#' Bind FTP and API results separately then combine
#' @return Combined tibble
#' @noRd
.sipni_bind_results <- function(ftp_results, api_results) {
  all_results <- c(ftp_results, api_results)

  if (length(all_results) == 0) {
    cli::cli_abort(
      "No data could be downloaded for the requested year(s)/UF(s)."
    )
  }

  # bind within groups (same schema), then across groups if both present
  bound_parts <- list()
  if (length(ftp_results) > 0) {
    bound_parts <- c(bound_parts, list(dplyr::bind_rows(ftp_results)))
  }
  if (length(api_results) > 0) {
    bound_parts <- c(bound_parts, list(dplyr::bind_rows(api_results)))
  }

  dplyr::bind_rows(bound_parts)
}


#' Post-download lazy return for sipni_data
#' @return Lazy query object or NULL
#' @noRd
.sipni_try_lazy_post <- function(
  lazy,
  backend,
  year,
  type,
  uf,
  month,
  vars,
  cache_dir
) {
  if (!isTRUE(lazy)) {
    return(NULL)
  }

  cache_dir_resolved <- .sipni_cache_dir(cache_dir)
  target_ufs <- if (!is.null(uf)) toupper(uf) else sipni_uf_list

  if (all(year <= 2019)) {
    ds_name <- stringr::str_c("sipni_", tolower(type), "_data")
    select_cols <- if (!is.null(vars)) {
      unique(c("year", "uf_source", vars))
    } else {
      NULL
    }
    ds <- .lazy_return(
      cache_dir_resolved,
      ds_name,
      backend,
      filters = list(year = year, uf_source = target_ufs),
      select_cols = select_cols
    )
    if (!is.null(ds)) return(ds)
  } else if (all(year > 2019)) {
    csv_filters <- list(year = year, uf_source = target_ufs)
    if (!is.null(month)) {
      csv_filters$month <- as.integer(month)
    }
    select_cols <- if (!is.null(vars)) {
      unique(c("year", "month", "uf_source", vars))
    } else {
      NULL
    }
    ds <- .lazy_return(
      cache_dir_resolved,
      "sipni_csv_data",
      backend,
      filters = csv_filters,
      select_cols = select_cols
    )
    if (!is.null(ds)) return(ds)
  }

  NULL
}


#' Apply type parsing for sipni_data
#' @return Parsed tibble
#' @noRd
.sipni_apply_parsing <- function(
  combined,
  has_ftp,
  has_api,
  type,
  parse,
  col_types,
  lazy
) {
  if (!isTRUE(parse) || isTRUE(lazy)) {
    return(combined)
  }

  all_specs <- c()
  if (has_ftp) {
    ftp_meta <- if (toupper(type) == "CPNI") {
      sipni_variables_cpni
    } else {
      sipni_variables_dpni
    }
    all_specs <- c(all_specs, .build_type_spec(ftp_meta))
  }
  if (has_api) {
    all_specs <- c(all_specs, .build_type_spec(sipni_variables_microdados))
  }
  if (length(all_specs) > 0) {
    combined <- .parse_columns(combined, all_specs, col_types = col_types)
  }

  combined
}


#' Tell the user what the returned data cannot show by themselves
#'
#' Subtotal rows among the doses, states with no data in 1994-1996 and months
#' whose file is incomplete at the Ministry.
#' @param ftp,api Results of `.sipni_fetch_era()`.
#' @param etags Result of `.sipni_r2_month_etags()` or NULL.
#' @noRd
.sipni_warn_caveats <- function(params, ftp, api, etags = NULL) {
  .sipni_inform_no_data(params)

  has_subtotals <- toupper(params$type) != "CPNI" &&
    any(vapply(
      ftp$results,
      function(d) {
        # from 2006 to 2011, except 2009, these rows have no quantity
        all(c("IMUNO", "QT_DOSE") %in% names(d)) &&
          any(
            !is.na(d$QT_DOSE) &
              (is.na(d$IMUNO) | d$IMUNO %in% sipni_subtotal_codes)
          )
      },
      logical(1)
    ))
  if (has_subtotals) {
    .sipni_warn_subtotals()
  }

  .sipni_warn_incomplete(params, api$source, etags)
  invisible(NULL)
}


#' The same caveats for a lazy query, whose rows were not read yet
#'
#' What the files contain is known by year and month instead.
#' @param source Source of the query, "r2" or "datasus".
#' @inheritParams .sipni_warn_caveats
#' @noRd
.sipni_warn_lazy <- function(params, source, etags = NULL) {
  .sipni_inform_no_data(params)
  if (
    toupper(params$type) != "CPNI" &&
      any(params$ftp_years %in% sipni_subtotal_years)
  ) {
    .sipni_warn_subtotals()
  }
  .sipni_warn_incomplete(params, source, etags)
  invisible(NULL)
}


#' Name the requested states with no data in 1994-1996
#' @noRd
.sipni_inform_no_data <- function(params) {
  for (y in intersect(names(sipni_no_data_ufs), params$ftp_years)) {
    ufs <- intersect(sipni_no_data_ufs[[y]], params$target_ufs)
    if (length(ufs) > 0) {
      cli::cli_inform(c(
        "i" = "DATASUS has no SI-PNI data for {.val {ufs}} in {y}."
      ))
    }
  }
}


#' Warn about subtotal rows among the doses
#' @noRd
.sipni_warn_subtotals <- function() {
  cli::cli_warn(c(
    "!" = "Some rows are subtotals that repeat doses counted in other rows.",
    "i" = "They have no {.field IMUNO}, or a code not in {.code sipni_dictionary(\"IMUNO\", lookup = TRUE)}.",
    "i" = "Remove them before adding up {.field QT_DOSE}: see Details in {.help sipni_data}."
  ))
}


#' Warn about the months that are incomplete in the source being read
#'
#' The warning stops when the file at the source is no longer the one whose
#' rows were counted. An unknown ETag (source unreachable) still warns.
#' `etags` is evaluated only when a month of the list was requested.
#' @inheritParams .sipni_warn_lazy
#' @noRd
.sipni_warn_incomplete <- function(params, source, etags = NULL) {
  bad <- sipni_json_mismatch[
    sipni_json_mismatch$incomplete %in%
      source &
      sipni_json_mismatch$year %in% params$api_years &
      sipni_json_mismatch$month %in% params$month_vals,
  ]
  for (i in seq_len(nrow(bad))) {
    m <- bad[i, ]
    if (.sipni_republished(m, m$incomplete, m$source_etag, etags)) {
      next
    }
    month <- sprintf("%d-%02d", m$year, m$month)
    rows <- format(c(m$json_rows, m$csv_rows), big.mark = ",", trim = TRUE)
    other <- setdiff(c("r2", "datasus"), m$incomplete)
    cli::cli_warn(c(
      "!" = "{month} is incomplete in {.code source = \"{m$incomplete}\"}.",
      "i" = "The Ministry's JSON export, which the mirror copies, has {rows[1]} doses; its CSV export has {rows[2]}.",
      "i" = "Use {.code source = \"{other}\"} for this month."
    ))
  }

  short <- sipni_short_months[
    sipni_short_months$year %in%
      params$api_years &
      sipni_short_months$month %in% params$month_vals,
  ]
  # no source: every download failed, so there is no month to warn about
  if (!isTRUE(source %in% c("r2", "datasus"))) {
    return(invisible(NULL))
  }
  for (i in seq_len(nrow(short))) {
    m <- short[i, ]
    known <- if (source == "r2") m$json_etag else m$csv_etag
    if (.sipni_republished(m, source, known, etags)) {
      next
    }
    month <- sprintf("%d-%02d", m$year, m$month)
    cli::cli_warn(c(
      "!" = "{month} is incomplete in both sources.",
      "i" = "The files of the Ministry have {m$share} of the doses of its own tabulations, in every state."
    ))
  }
}


#' Is the file at the source no longer the one that was examined?
#' @param m One row with `year` and `month`.
#' @param known ETag of the file that was examined.
#' @inheritParams .sipni_warn_lazy
#' @noRd
.sipni_republished <- function(m, source, known, etags) {
  etag <- if (source == "r2") {
    .sipni_month_etag(etags, m$year, m$month)
  } else {
    .sipni_csv_source_etag(m$year, m$month)
  }
  !is.null(etag) && !is.na(etag) && !identical(etag, known)
}


#' Download SI-PNI Vaccination Data
#'
#' Downloads and returns vaccination data from SI-PNI. For years 1994--2019
#' the data are aggregated (doses applied / coverage); for years 2020+ they
#' are individual-level microdata (one row per vaccination dose).
#'
#' By default data are read from the **healthbr-data R2 mirror** (Parquet on
#' Cloudflare R2, values byte-identical to the Ministry's files, complete
#' 2020+ series), falling back automatically to the official DATASUS/
#' OpenDataSUS sources if the mirror is unreachable -- see \code{source}.
#' The result carries a \code{healthbr_source} attribute recording which
#' source actually served each era, and (for R2 reads) a
#' \code{healthbr_provenance} attribute with the processing timestamp and
#' Ministry source URL of each partition, taken from the mirror's manifests.
#'
#' @param year Integer. Year(s) of the data. Required.
#' @param type Character. File type for FTP data (1994--2019). Default:
#'   \code{"DPNI"} (doses applied). Use \code{"CPNI"} for vaccination coverage.
#'   Ignored for years >= 2020 (API data is always microdata).
#' @param uf Character. Two-letter state abbreviation(s) to download.
#'   If NULL (default), downloads all 27 states.
#'   Example: \code{"SP"}, \code{c("SP", "RJ")}.
#' @param month Integer. Month(s) to download (1--12). For years >= 2020
#'   (CSV), selects which monthly CSV files to download. For years <= 2019
#'   (FTP), this parameter is ignored (FTP files are annual).
#'   If NULL (default), downloads all 12 months.
#' @param vars Character vector. Variables to keep. If NULL (default),
#'   returns all available variables. Use \code{\link{sipni_variables}()} to see
#'   available variables.
#' @param parse Logical. If TRUE (default), converts columns to
#'   appropriate types (integer, double, Date) based on the variable
#'   metadata. Use \code{\link{sipni_variables}()} to see the target type for
#'   each variable. Set to FALSE for backward-compatible all-character output.
#' @param col_types Named list. Override the default type for specific
#'   columns. Names are column names, values are type strings:
#'   \code{"character"}, \code{"integer"}, \code{"double"},
#'   \code{"date_dmy"}, \code{"date_ymd"}, \code{"date_ym"}, \code{"date"}.
#'   Example: \code{list(QT_DOSE = "character")} to keep QT_DOSE as character.
#' @param cache Logical. If TRUE (default), caches downloaded data for
#'   faster future access.
#' @param cache_dir Character. Directory for caching. Default:
#'   \code{tools::R_user_dir("healthbR", "cache")}.
#' @param lazy Logical. If TRUE, returns a lazy query object instead of a
#'   tibble. Requires the \pkg{arrow} package. The lazy object supports
#'   dplyr verbs (filter, select, mutate, etc.) which are pushed down
#'   to the query engine before collecting into memory. Call
#'   \code{dplyr::collect()} to materialize the result. Default: FALSE.
#' @param backend Character. Backend for lazy evaluation: \code{"arrow"}
#'   (default) or \code{"duckdb"}. Only used when \code{lazy = TRUE}.
#'   DuckDB backend requires the \pkg{duckdb} package.
#' @param source Character vector. Data source(s) in priority order:
#'   \code{"r2"} (healthbr-data mirror on Cloudflare R2, Parquet) and/or
#'   \code{"datasus"} (DATASUS FTP for 1994--2019, OpenDataSUS CSV for
#'   2020+). The default \code{c("r2", "datasus")} tries the mirror first
#'   and falls back to the official source automatically; pass a single
#'   value to disable the fallback. The R2 backend requires the \pkg{arrow}
#'   package.
#' @param r2_credentials List or NULL. Credentials for the R2 backend. If
#'   NULL (default), uses the public read-only token of the healthbr-data
#'   bucket. To point at another S3-compatible bucket, pass
#'   \code{list(access_key_id =, secret_access_key =, endpoint =, bucket =)}.
#'
#' @return A tibble with vaccination data. Includes columns
#'   \code{year}, \code{uf_source} (and \code{month} for 2020+) to identify
#'   the source partition when multiple years/states are combined.
#'   Attributes: \code{healthbr_source} (which source served each era) and,
#'   for R2 reads, \code{healthbr_provenance} (per-partition processing
#'   timestamp and Ministry source URL from the mirror manifests).
#'
#'   **Output differs by year range, not by source:**
#'   \itemize{
#'     \item **1994--2019 (aggregated)**: DPNI (12 columns; 7 until
#'       2003) or CPNI (7 columns; 9 until 2012). Identical for both
#'       sources.
#'     \item **2020+ (microdata)**: 56 columns (\code{dt_vacina},
#'       \code{ds_nome}, \code{sg_uf_paciente}, ...). Use
#'       \code{sipni_variables(type = "API")} to see the list.
#'   }
#'   Columns are returned exactly as published by the Ministry;
#'   healthbR does not rename or remap them.
#'
#' @details
#' **Aggregated data (1994--2019):**
#' SI-PNI aggregated data (dose counts and coverage rates per municipality,
#' vaccine, and age group). Two file types: DPNI (doses) and CPNI
#' (coverage). Served from the R2 mirror as Parquet, or from DATASUS FTP
#' as plain .DBF files. The files have not changed since May 2019, so 2019
#' stops in May, and TabNet has later corrections to 2017 and 2018.
#'
#' *Subtotals in the doses, 2004--2016.* Some rows do not count a vaccine but
#' repeat doses of other rows, for the coverage calculation: \code{IMUNO} 73,
#' 74, 75, 80, 95, 98, X150 to X160, XX or empty. They are not in the
#' vaccine table of DATASUS (IMUNO.CNV): the numeric ones are only in its
#' coverage tables, as groups of vaccines, and the others are in no table.
#' Adding up \code{QT_DOSE} with them inflates the total by up to
#' 69% (2016). Keep only the codes of the dictionary:
#' \code{subset(x, IMUNO \%in\% sipni_dictionary("IMUNO", lookup = TRUE)$code)}.
#' The result is the TabNet total of every state from 1994 to 2016 (two doses
#' apart in Sergipe in 2008), except in 2004, 2005, 2009 and 2012, when TabNet
#' also adds code 75, as "Ignorado".
#' The rows are returned because they are in the files.
#'
#' *Coverage.* For more than one municipality use
#' \code{100 * sum(QT_DOSE) / sum(POP)}, as TabNet does, and not the mean of
#' \code{COBERT}.
#'
#' *Municipality codes.* \code{MUNIC} has seven digits until 2012 and six from
#' 2013 on; use \code{substr(MUNIC, 1, 6)} to compare years.
#'
#' *States without data.* Twelve states sent nothing in 1994 (AL, AP, DF, MG,
#' MS, PB, PR, RJ, RS, SE, SP, TO), three in 1995 (MG, MS, TO) and one in 1996
#' (MG).
#'
#' **Microdata (2020+):**
#' Individual-level microdata (one row per vaccination dose). The
#' \code{type} parameter is ignored for these years. Via R2 the data come
#' from the Ministry's JSON exports (no CSV serialization artifacts) and
#' only the requested UF/month partitions are transferred. Via DATASUS the
#' national monthly CSV ZIP (~1.4 GB) is downloaded and, with \pkg{arrow}
#' installed, streamed straight into the local cache with one partition per
#' state (so other states of that month cost no further download); without
#' \pkg{arrow} only the requested state is kept. Either way the file is
#' never held whole in memory.
#'
#' **Months are republished.** The Ministry rewrites the files of any month,
#' old ones included. A cached month is compared with the source at each call
#' and read again if it changed. \code{\link{sipni_status}()} shows which
#' months the mirror has and when they were processed.
#'
#' **Two incomplete months.** In May 2025 the Ministry's JSON export, which the
#' mirror copies, has 5.9 million doses and the CSV has 32.7 million: use
#' \code{source = "datasus"}. In October 2025 the CSV has 10.0 million and the
#' JSON 13.3 million: use the mirror. The function warns when it reads the
#' incomplete one, until the Ministry republishes it.
#'
#' **Three months incomplete in both sources.** August 2021 has about 60% of
#' the doses, and June and December 2020 about half. The function warns when it
#' reads them.
#'
#' **Agreement with the official tabulations.** Checked in December 2026,
#' incomplete months aside.
#' \itemize{
#'   \item \emph{From 2021 on}, the doses by month of the Ministry's
#'     vaccination panel are matched to within about 2\%, except in the
#'     current month, which the panel updates daily. The panel leaves out doses
#'     copied from a vaccination card (\code{co_origem_registro == "01"}) and
#'     has routine vaccines only from 2023 on. The microdata have slightly more
#'     doses because some are recorded twice: one row per
#'     \code{co_paciente}, \code{co_vacina} and \code{co_dose_vacina} in the
#'     month gave the panel's count to within 0.03\% in three of the four
#'     states checked.
#'   \item \emph{Routine vaccines in 2020 to 2022} do not match TabNet.
#'     Without influenza and card copies, the months of 2020 have 77\% to
#'     101\% of its doses, and those of 2021 and 2022 have 87\% to 106\%.
#'     TabNet has little influenza in these years: 0.8 million doses in 2021,
#'     against 11.6 million in the microdata.
#'     By year, the microdata have 143\% to 149\% of its hepatitis B doses and
#'     40\% to 45\% of its BCG doses, for reasons not known.
#' }
#' The tables by state and by vaccine are in
#' \url{https://sidneybissoli.github.io/healthbR/articles/sipni-agreement.html}.
#'
#' **Lazy evaluation with R2:** with \code{lazy = TRUE} and the default
#' source, the function returns the remote arrow dataset itself -- dplyr
#' verbs are pushed down and only the touched partitions are transferred.
#' In this mode the partition columns keep the bucket layout names
#' (\code{ano}, \code{mes}, \code{uf}, as strings) instead of
#' \code{year}/\code{month}/\code{uf_source}.
#'
#' ## Parallel downloads
#' When downloading multiple files (e.g., several years or states), install
#' \pkg{furrr} and \pkg{future} and set a parallel plan to speed up downloads:
#' `future::plan(future::multisession, workers = 4)`. See
#' `vignette("healthbR")` for details.
#'
#' @export
#' @family sipni
#'
#' @seealso \code{\link{sipni_info}()} for type descriptions,
#'   \code{\link{censo_populacao}()} for population denominators.
#'
#' @examplesIf interactive()
#' # FTP: doses applied in Acre, 2019
#' ac_doses <- sipni_data(year = 2019, uf = "AC")
#'
#' # FTP: vaccination coverage in Acre, 2019
#' ac_cob <- sipni_data(year = 2019, type = "CPNI", uf = "AC")
#'
#' # API: microdata for Acre, January 2024
#' ac_api <- sipni_data(year = 2024, uf = "AC", month = 1)
#'
#' # API: select specific variables
#' sipni_data(year = 2024, uf = "AC", month = 1,
#'            vars = c("ds_nome", "tp_sexo_paciente", "dt_vacina"))
sipni_data <- function(
  year,
  type = "DPNI",
  uf = NULL,
  month = NULL,
  vars = NULL,
  parse = TRUE,
  col_types = NULL,
  cache = TRUE,
  cache_dir = NULL,
  lazy = FALSE,
  backend = c("arrow", "duckdb"),
  source = c("r2", "datasus"),
  r2_credentials = NULL
) {
  # 1. resolve and validate all parameters
  sources <- .resolve_sources(source)
  if ("r2" %in% sources && !.has_arrow()) {
    if (length(sources) > 1) {
      cli::cli_inform(c(
        "i" = "Package {.pkg arrow} is not installed; using DATASUS directly.",
        "i" = "Install {.pkg arrow} to enable the (faster) R2 backend."
      ))
      sources <- setdiff(sources, "r2")
    } else {
      .r2_check_arrow()
    }
  }
  creds <- if ("r2" %in% sources) .r2_credentials(r2_credentials) else NULL

  params <- .sipni_resolve_params(
    year,
    type,
    uf,
    month,
    vars,
    missing_type = missing(type)
  )
  backend <- match.arg(backend)

  # 2. lazy return: remote R2 dataset (nothing downloaded), else local cache
  if (isTRUE(lazy) && sources[1] == "r2") {
    ds <- tryCatch(.sipni_r2_lazy(params, backend, creds), error = function(e) {
      NULL
    })
    if (!is.null(ds)) {
      if (isTRUE(parse)) {
        cli::cli_inform("{.arg parse} is ignored when {.arg lazy} is TRUE.")
      }
      .sipni_warn_lazy(
        params,
        "r2",
        .sipni_r2_month_etags(.sipni_cache_dir(cache_dir), creds)
      )
      return(ds)
    }
  }
  lazy_result <- .sipni_try_lazy_pre(params, lazy, backend, cache_dir, parse)
  if (!is.null(lazy_result)) {
    return(lazy_result)
  }

  # 3. fetch each era through the source priority chain
  #    (aggregates 1994-2019; microdata 2020+)
  ftp <- .sipni_fetch_era("ftp", params, sources, cache, cache_dir, creds)
  api <- .sipni_fetch_era("api", params, sources, cache, cache_dir, creds)

  .sipni_warn_caveats(
    params,
    ftp,
    api,
    if (identical(api$source, "r2")) {
      .sipni_r2_month_etags(.sipni_cache_dir(cache_dir), creds)
    }
  )

  # 4. bind results (aggregates + microdata separately, then combine)
  combined <- .sipni_bind_results(ftp$results, api$results)

  # 5. try lazy return (post-download, local cache)
  lazy_result <- .sipni_try_lazy_post(
    lazy,
    backend,
    params$year,
    params$type,
    params$uf,
    month,
    vars,
    cache_dir
  )
  if (!is.null(lazy_result)) {
    return(lazy_result)
  }

  # 6. parse column types
  combined <- .sipni_apply_parsing(
    combined,
    has_ftp = length(ftp$results) > 0,
    has_api = length(api$results) > 0,
    type = params$type,
    parse = parse,
    col_types = col_types,
    lazy = lazy
  )

  # 7. select variables if requested
  if (!is.null(vars)) {
    keep_cols <- unique(c("year", "month", "uf_source", vars))
    keep_cols <- intersect(keep_cols, names(combined))
    combined <- combined[, keep_cols, drop = FALSE]
  }

  # 8. report failures
  all_failed <- c(ftp$failed_labels, api$failed_labels)
  combined <- .report_download_failures(combined, all_failed, "SI-PNI")
  combined <- tibble::as_tibble(combined)

  # 9. record which source served each era + manifest provenance
  src <- c(aggregated = ftp$source, microdata = api$source)
  attr(combined, "healthbr_source") <- src[!is.na(src)]
  prov <- .sipni_r2_provenance(
    ftp$source,
    api$source,
    params,
    .sipni_cache_dir(cache_dir)
  )
  if (!is.null(prov)) {
    attr(combined, "healthbr_provenance") <- prov
  }

  combined
}


#' Show SI-PNI Cache Status
#'
#' Shows information about cached SI-PNI data files.
#'
#' @param cache_dir Character. Cache directory path. Default:
#'   \code{tools::R_user_dir("healthbR", "cache")}.
#'
#' @return A tibble with cache file information (invisibly).
#'
#' @export
#' @family sipni
#'
#' @examples
#' sipni_cache_status()
sipni_cache_status <- function(cache_dir = NULL) {
  .cache_status("sipni", "SI-PNI", .sipni_cache_dir(cache_dir))
}


#' Clear SI-PNI Cache
#'
#' Deletes cached SI-PNI data files.
#'
#' @param cache_dir Character. Cache directory path. Default:
#'   \code{tools::R_user_dir("healthbR", "cache")}.
#'
#' @return Invisible NULL.
#'
#' @export
#' @family sipni
#'
#' @examplesIf interactive()
#' sipni_clear_cache()
sipni_clear_cache <- function(cache_dir = NULL) {
  .clear_cache("sipni", "SI-PNI", .sipni_cache_dir(cache_dir))
}
