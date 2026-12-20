# Shared cache utilities for healthbR
# Provides consistent caching (parquet with RDS fallback) across all modules

# ============================================================================
# arrow availability check
# ============================================================================

#' Check if arrow package is available
#'
#' @return Logical. TRUE if arrow is installed and loadable.
#'
#' @noRd
.has_arrow <- function() {
  requireNamespace("arrow", quietly = TRUE)
}


# ============================================================================
# module cache directory
# ============================================================================

#' Get or create a module-specific cache directory
#'
#' @param module Character. Module name (e.g., "sim", "sih", "sipni").
#' @param cache_dir Character or NULL. Custom cache directory. If NULL,
#'   uses the default user cache directory under the module name.
#'
#' @return Character. Path to the module cache directory (created if needed).
#'
#' @noRd
.module_cache_dir <- function(module, cache_dir = NULL) {
  if (is.null(cache_dir)) {
    cache_dir <- file.path(tools::R_user_dir("healthbR", "cache"), module)
  }
  dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
  cache_dir
}


# ============================================================================
# flat cache read/write (parquet > RDS)
# ============================================================================

#' Read data from cache (parquet preferred, RDS fallback)
#'
#' @param cache_dir Character. Path to the cache directory.
#' @param cache_base Character. Base name for the cache file (without extension).
#'
#' @return A tibble if cache hit, or NULL if cache miss.
#'
#' @noRd
.cache_read <- function(cache_dir, cache_base) {
  cache_parquet <- file.path(cache_dir, paste0(cache_base, ".parquet"))
  cache_rds <- file.path(cache_dir, paste0(cache_base, ".rds"))

  if (file.exists(cache_parquet) && .has_arrow()) {
    # a memory-mapped file cannot be written over on Windows, and a cached file
    # that is out of date has to be
    return(arrow::read_parquet(cache_parquet, mmap = FALSE))
  }

  if (file.exists(cache_rds)) {
    return(readRDS(cache_rds))
  }

  NULL
}


#' Write data to cache (parquet preferred, RDS fallback)
#'
#' @param data A data frame to cache.
#' @param cache_dir Character. Path to the cache directory.
#' @param cache_base Character. Base name for the cache file (without extension).
#'
#' @return Invisible NULL. Called for side effect.
#'
#' @noRd
.cache_write <- function(data, cache_dir, cache_base) {
  cache_parquet <- file.path(cache_dir, paste0(cache_base, ".parquet"))
  cache_rds <- file.path(cache_dir, paste0(cache_base, ".rds"))

  if (.has_arrow()) {
    tryCatch(
      arrow::write_parquet(data, cache_parquet),
      error = function(e) {
        cli::cli_warn("Failed to write parquet cache: {e$message}")
        saveRDS(data, cache_rds)
      }
    )
  } else {
    saveRDS(data, cache_rds)
  }

  invisible(NULL)
}


# ============================================================================
# duckdb availability check
# ============================================================================

#' Check if duckdb package is available
#'
#' @return Logical. TRUE if duckdb is installed and loadable.
#'
#' @noRd
.has_duckdb <- function() {
  requireNamespace("duckdb", quietly = TRUE) &&
    requireNamespace("dbplyr", quietly = TRUE)
}


# ============================================================================
# lazy evaluation helper
# ============================================================================

#' Open a partitioned cache as a lazy query object
#'
#' Opens a partitioned dataset for lazy evaluation. The returned object
#' supports dplyr verbs (filter, select, mutate, etc.) which are pushed
#' down to the query engine before collecting into memory.
#'
#' @param cache_dir Character. Path to the module cache directory.
#' @param dataset_name Character. Name of the dataset subdirectory.
#' @param lazy Logical. If TRUE, returns a lazy object. If FALSE, returns
#'   NULL (caller should use eager path).
#' @param backend Character. "arrow" or "duckdb". Which backend to use
#'   for lazy evaluation.
#'
#' @return An Arrow Dataset (backend="arrow"), a DuckDB lazy tbl
#'   (backend="duckdb"), or NULL if lazy=FALSE or no cache.
#'
#' @noRd
.cache_open_lazy <- function(
  cache_dir,
  dataset_name,
  lazy = FALSE,
  backend = c("arrow", "duckdb")
) {
  if (!isTRUE(lazy)) {
    return(NULL)
  }

  backend <- match.arg(backend)

  if (backend == "arrow") {
    if (!.has_arrow()) {
      cli::cli_abort(c(
        "Package {.pkg arrow} is required for {.code lazy = TRUE}.",
        "i" = "Install with: {.code install.packages('arrow')}"
      ))
    }
    if (!.has_partitioned_cache(cache_dir, dataset_name)) {
      return(NULL)
    }
    # unify_schemas: cached years may carry different column sets
    return(arrow::open_dataset(
      file.path(cache_dir, dataset_name),
      unify_schemas = TRUE
    ))
  }

  if (backend == "duckdb") {
    if (!.has_duckdb()) {
      cli::cli_abort(c(
        "Package {.pkg duckdb} is required for {.code backend = \"duckdb\"}.",
        "i" = "Install with: {.code install.packages('duckdb')}"
      ))
    }
    if (!.has_arrow()) {
      cli::cli_abort(c(
        "Package {.pkg arrow} is required for DuckDB backend.",
        "i" = "Install with: {.code install.packages('arrow')}"
      ))
    }
    if (!.has_partitioned_cache(cache_dir, dataset_name)) {
      return(NULL)
    }

    ds <- arrow::open_dataset(
      file.path(cache_dir, dataset_name),
      unify_schemas = TRUE
    )
    return(arrow::to_duckdb(ds))
  }

  NULL
}


# ============================================================================
# lazy return helper (filter + select on lazy dataset)
# ============================================================================

#' Open partitioned cache lazily and apply filters
#'
#' Convenience wrapper: opens a partitioned cache, applies partition-level
#' filters, optionally selects columns, and returns the lazy query object.
#'
#' @param cache_dir Character. Module cache directory.
#' @param dataset_name Character. Name of the dataset subdirectory.
#' @param backend Character. "arrow" or "duckdb".
#' @param filters Named list. Each name is a partition column, each value
#'   is a vector to filter on (using `%in%`).
#' @param select_cols Character vector or NULL. Columns to select (pushed down).
#'
#' @param complete Logical. If TRUE, returns NULL unless every requested
#'   partition is cached. Used before downloading: a partial cache would give a
#'   query with missing rows and no warning.
#' @param row_filters Named list. Each name is a column, each value a vector
#'   of code prefixes (as `cause`, `diagnosis`, `procedure`, `anomaly`); rows
#'   are kept when the column starts with one of them, as the eager path does
#'   with `.code_prefix_pattern()`. NULL values are skipped.
#'
#' @return A lazy query object (Arrow Dataset or DuckDB tbl), or NULL
#'   if no partitioned cache exists.
#'
#' @noRd
.lazy_return <- function(
  cache_dir,
  dataset_name,
  backend,
  filters = list(),
  select_cols = NULL,
  complete = FALSE,
  row_filters = list()
) {
  if (complete && !.cache_has_partitions(cache_dir, dataset_name, filters)) {
    return(NULL)
  }
  ds <- .cache_open_lazy(
    cache_dir,
    dataset_name,
    lazy = TRUE,
    backend = backend
  )
  if (is.null(ds)) {
    return(NULL)
  }

  for (col_name in names(filters)) {
    values <- filters[[col_name]]
    if (!is.null(values)) {
      ds <- ds |> dplyr::filter(.data[[col_name]] %in% !!values)
    }
  }

  # row filters before select: the filtered column may not be in `vars`
  ds <- .lazy_filter_rows(ds, row_filters)

  if (!is.null(select_cols)) {
    select_cols <- intersect(select_cols, .lazy_colnames(ds))
    if (length(select_cols) > 0) {
      ds <- ds |> dplyr::select(dplyr::all_of(select_cols))
    }
  }

  ds
}


#' Regular expression matching any of the given code prefixes
#'
#' Shared by the eager and lazy paths of the code filters (`cause`,
#' `diagnosis`, `procedure`, `anomaly`), so both keep the same rows.
#'
#' @param codes Character vector of code prefixes.
#' @return A single regular expression anchored at the start.
#' @noRd
.code_prefix_pattern <- function(codes) {
  stringr::str_c("^(", stringr::str_c(codes, collapse = "|"), ")")
}


#' Column names of a lazy query
#'
#' `names()` of a dbplyr tbl (DuckDB backend) gives the object's fields
#' (`src`, `lazy_query`), not its columns, and `colnames()` of a filtered
#' arrow query is NULL; each backend needs its own accessor.
#'
#' @param ds A lazy query (Arrow Dataset or query, or DuckDB tbl).
#' @return Character vector of column names.
#' @noRd
.lazy_colnames <- function(ds) {
  if (inherits(ds, "tbl_lazy")) colnames(ds) else names(ds)
}


#' Apply code-prefix row filters to a lazy query
#'
#' The lazy counterpart of the eager code filters: without it a lazy query
#' read from the cache would return every row, whatever `cause`, `diagnosis`,
#' `procedure` or `anomaly` asked for. `grepl()` is translated by arrow and
#' by dbplyr (DuckDB `REGEXP_MATCHES`); missing values are dropped, as in
#' the eager path.
#'
#' @param ds A lazy query (Arrow Dataset or DuckDB tbl).
#' @param row_filters Named list: column name -> code prefixes. NULL values
#'   are skipped.
#' @return The filtered lazy query.
#' @noRd
.lazy_filter_rows <- function(ds, row_filters) {
  for (col_name in names(row_filters)) {
    codes <- row_filters[[col_name]]
    if (is.null(codes)) {
      next
    }
    if (col_name %in% .lazy_colnames(ds)) {
      pattern <- .code_prefix_pattern(codes)
      ds <- ds |> dplyr::filter(grepl(!!pattern, .data[[col_name]]))
    } else {
      cli::cli_warn(
        "Column {.var {col_name}} not found in cached data. Rows were not \\
         filtered by it."
      )
    }
  }
  ds
}


# ============================================================================
# shared lazy/eager return helpers
# ============================================================================

#' Try returning from lazy cache (pre-download check)
#'
#' Convenience wrapper for the pre-download lazy check that every DATASUS
#' module performs. Returns a lazy query object if cache exists, or NULL
#' to signal the caller should proceed with eager download.
#'
#' @param lazy Logical. If FALSE, returns NULL immediately.
#' @param backend Character. "arrow" or "duckdb".
#' @param cache_dir Character. Module cache directory.
#' @param dataset_name Character. Name of the dataset subdirectory.
#' @param filters Named list. Partition-level filters.
#' @param select_cols Character vector or NULL. Columns to select.
#' @param parse Logical. If TRUE and lazy is TRUE, emits an informational
#'   message that parse is ignored.
#' @param row_filters Named list of code-prefix filters, see `.lazy_return()`.
#'
#' @return A lazy query object, or NULL.
#'
#' @noRd
.try_lazy_cache <- function(
  lazy,
  backend,
  cache_dir,
  dataset_name,
  filters,
  select_cols,
  parse = FALSE,
  row_filters = list()
) {
  if (!isTRUE(lazy)) {
    return(NULL)
  }
  if (isTRUE(parse)) {
    cli::cli_inform("{.arg parse} is ignored when {.arg lazy} is TRUE.")
  }
  backend <- match.arg(backend, c("arrow", "duckdb"))
  .lazy_return(
    cache_dir,
    dataset_name,
    backend,
    filters = filters,
    select_cols = select_cols,
    complete = TRUE,
    row_filters = row_filters
  )
}


#' Return data with optional lazy fallback, column selection, and reporting
#'
#' Unified return path for DATASUS modules. Handles:
#' 1. Post-download lazy return (if lazy=TRUE and cache exists)
#' 2. Column selection (vars)
#' 3. Download failure reporting
#' 4. Conversion to tibble
#'
#' @param data A data frame (the downloaded + processed results).
#' @param lazy Logical. If TRUE, attempts lazy return from cache first.
#' @param backend Character. "arrow" or "duckdb".
#' @param cache_dir Character or NULL. Module cache directory.
#' @param dataset_name Character or NULL. Dataset subdirectory name.
#' @param filters Named list. Partition-level filters for lazy return.
#' @param select_cols Character vector or NULL. Columns to select.
#' @param failed_labels Character vector. Labels of failed downloads.
#' @param module_name Character. Module name for failure reporting.
#' @param row_filters Named list of code-prefix filters for the lazy return,
#'   see `.lazy_return()`. The eager `data` must already be filtered.
#'
#' @return A tibble (eager) or lazy query object.
#'
#' @noRd
.data_return <- function(
  data,
  lazy = FALSE,
  backend = "arrow",
  cache_dir = NULL,
  dataset_name = NULL,
  filters = list(),
  select_cols = NULL,
  failed_labels = character(0),
  module_name = "",
  row_filters = list()
) {
  # post-download lazy return: the query reads the cache, not `data`, so
  # the row filters applied to `data` must be applied again here
  if (isTRUE(lazy) && !is.null(cache_dir) && !is.null(dataset_name)) {
    backend <- match.arg(backend, c("arrow", "duckdb"))
    ds <- .lazy_return(
      cache_dir,
      dataset_name,
      backend,
      filters = filters,
      select_cols = select_cols,
      row_filters = row_filters
    )
    if (!is.null(ds)) return(ds)
  }

  # column selection
  if (!is.null(select_cols)) {
    keep_cols <- intersect(select_cols, names(data))
    data <- data[, keep_cols, drop = FALSE]
  }

  # report failures and return as tibble
  data <- .report_download_failures(data, failed_labels, module_name)
  tibble::as_tibble(data)
}


# ============================================================================
# partitioned cache read/write (Hive-style directories)
# ============================================================================

#' Write data to a Hive-style partitioned cache
#'
#' Uses `arrow::write_dataset()` to write data partitioned by the specified
#' columns. Falls back to a flat parquet/RDS write if arrow is unavailable.
#'
#' @param data A data frame to cache.
#' @param cache_dir Character. Path to the module cache directory.
#' @param dataset_name Character. Name for the dataset subdirectory
#'   (e.g., "sim_data", "sih_data").
#' @param partitioning Character vector. Column names to partition by
#'   (e.g., c("uf_source", "year")).
#'
#' @return Invisible path to the partitioned dataset directory, or NULL
#'   if arrow is not available and RDS fallback was used.
#'
#' @noRd
.cache_write_partitioned <- function(
  data,
  cache_dir,
  dataset_name,
  partitioning
) {
  dataset_dir <- file.path(cache_dir, dataset_name)

  if (!.has_arrow()) {
    # fallback: save as flat RDS
    rds_path <- file.path(cache_dir, paste0(dataset_name, ".rds"))
    saveRDS(data, rds_path)
    return(invisible(NULL))
  }

  # ensure directory exists (remove old if present to avoid stale partitions)
  if (dir.exists(dataset_dir)) {
    unlink(dataset_dir, recursive = TRUE)
  }

  tryCatch(
    {
      arrow::write_dataset(
        data,
        path = dataset_dir,
        format = "parquet",
        partitioning = partitioning
      )
      invisible(dataset_dir)
    },
    error = function(e) {
      cli::cli_warn("Failed to write partitioned cache: {e$message}")
      rds_path <- file.path(cache_dir, paste0(dataset_name, ".rds"))
      saveRDS(data, rds_path)
      invisible(NULL)
    }
  )
}


#' Check if a partitioned cache directory exists and has content
#'
#' @param cache_dir Character. Path to the module cache directory.
#' @param dataset_name Character. Name of the dataset subdirectory.
#'
#' @return Logical. TRUE if the partitioned cache exists with subdirectories.
#'
#' @noRd
.has_partitioned_cache <- function(cache_dir, dataset_name) {
  dataset_dir <- file.path(cache_dir, dataset_name)
  dir.exists(dataset_dir) &&
    length(list.dirs(dataset_dir, recursive = FALSE)) > 0
}


#' Open a partitioned cache as an Arrow Dataset (lazy)
#'
#' Returns an Arrow Dataset object that supports lazy evaluation —
#' filter/select operations are pushed down before reading data into memory.
#' Falls back to reading the flat RDS if arrow is not available.
#'
#' @param cache_dir Character. Path to the module cache directory.
#' @param dataset_name Character. Name of the dataset subdirectory.
#'
#' @return An Arrow Dataset (if arrow available and partitioned cache exists),
#'   a tibble (if only flat RDS exists), or NULL (no cache).
#'
#' @noRd
.cache_open_dataset <- function(cache_dir, dataset_name) {
  dataset_dir <- file.path(cache_dir, dataset_name)

  if (.has_arrow() && .has_partitioned_cache(cache_dir, dataset_name)) {
    return(arrow::open_dataset(dataset_dir, unify_schemas = TRUE))
  }

  # fallback: try flat RDS
  rds_path <- file.path(cache_dir, paste0(dataset_name, ".rds"))
  if (file.exists(rds_path)) {
    return(readRDS(rds_path))
  }

  NULL
}


#' Check that every requested partition is cached
#'
#' @param cache_dir Character. Module cache directory.
#' @param dataset_name Character. Name of the dataset subdirectory.
#' @param filters Named list of requested values per partition column. Every
#'   combination must exist. NULL entries are ignored.
#' @return Logical.
#' @noRd
.cache_has_partitions <- function(cache_dir, dataset_name, filters) {
  files <- list.files(
    file.path(cache_dir, dataset_name),
    pattern = "\\.parquet$",
    recursive = TRUE
  )
  # partitions marked as preliminary never count as cached
  markers <- list.files(
    file.path(cache_dir, dataset_name),
    pattern = "^\\.preliminary$",
    recursive = TRUE,
    all.files = TRUE
  )
  files <- files[!dirname(files) %in% dirname(markers)]
  filters <- purrr::compact(filters)
  if (length(files) == 0 || length(filters) == 0) {
    return(length(files) > 0)
  }

  # cached and requested combinations as "year=2020/uf_source=AC"
  cached <- purrr::map_chr(
    strsplit(unique(dirname(files)), "/", fixed = TRUE),
    function(parts) {
      keys <- sub("=.*", "", parts)
      stringr::str_c(parts[match(names(filters), keys)], collapse = "/")
    }
  )
  wanted <- purrr::imap(filters, \(x, key) stringr::str_c(key, "=", x))
  wanted <- do.call(stringr::str_c, c(expand.grid(wanted), sep = "/"))
  all(wanted %in% cached)
}

#' Read one partition of a partitioned cache
#'
#' Opens only the directory of that partition. Opening the whole dataset would
#' take the columns of its first file, dropping those that exist only in other
#' partitions (survey editions and layouts change over the years).
#'
#' @param cache_dir Character. Module cache directory.
#' @param dataset_name Character. Name of the dataset subdirectory.
#' @param keys Named list with one value per partition column, in the order
#'   used to write the cache.
#'
#' @return A tibble with the partition columns at the end, or NULL if the
#'   partition does not exist or is empty.
#'
#' @noRd
.cache_read_partition <- function(cache_dir, dataset_name, keys) {
  partition <- stringr::str_c(names(keys), "=", unlist(keys), collapse = "/")
  path <- file.path(cache_dir, dataset_name, partition)
  if (!dir.exists(path)) {
    return(NULL)
  }
  data <- arrow::open_dataset(path, unify_schemas = TRUE) |>
    dplyr::collect()
  if (nrow(data) == 0) {
    return(NULL)
  }
  dplyr::mutate(data, !!!keys)
}

#' Append new data to an existing partitioned cache
#'
#' Writes new partition files without removing existing ones. Useful when
#' downloading data incrementally (e.g., one UF at a time).
#'
#' @param data A data frame to append.
#' @param cache_dir Character. Path to the module cache directory.
#' @param dataset_name Character. Name of the dataset subdirectory.
#' @param partitioning Character vector. Column names to partition by.
#'
#' @return Invisible path to the dataset directory, or NULL.
#'
#' @noRd
.cache_append_partitioned <- function(
  data,
  cache_dir,
  dataset_name,
  partitioning
) {
  dataset_dir <- file.path(cache_dir, dataset_name)

  if (!.has_arrow()) {
    # fallback: append to flat RDS
    rds_path <- file.path(cache_dir, paste0(dataset_name, ".rds"))
    if (file.exists(rds_path)) {
      existing <- readRDS(rds_path)
      data <- dplyr::bind_rows(existing, data)
    }
    saveRDS(data, rds_path)
    return(invisible(NULL))
  }

  # ensure base directory exists
  dir.create(dataset_dir, recursive = TRUE, showWarnings = FALSE)

  # "overwrite" replaces files with the SAME name inside a partition (arrow
  # names them part-{i}.parquet) and keeps the others: a partition written
  # twice by this function ends up with the second write only
  tryCatch(
    {
      arrow::write_dataset(
        data,
        path = dataset_dir,
        format = "parquet",
        partitioning = partitioning,
        existing_data_behavior = "overwrite"
      )
      invisible(dataset_dir)
    },
    error = function(e) {
      cli::cli_warn("Failed to append partitioned cache: {e$message}")
      invisible(NULL)
    }
  )
}

#' Mark or unmark a cached partition as preliminary
#'
#' Preliminary source files are rewritten without notice until the year
#' closes, so a cached copy goes stale. The marker is an empty
#' `.preliminary` file inside the partition directory (arrow skips files
#' starting with "."). A marked partition is never served from cache: not
#' while the year is preliminary, nor after it turns final.
#'
#' @param cache_dir Character. Module cache directory.
#' @param dataset_name Character. Name of the dataset subdirectory.
#' @param keys Named list with one value per partition column, in the order
#'   used to write the cache.
#' @param preliminary Logical. TRUE writes the marker, FALSE removes it.
#' @return Invisible NULL.
#' @noRd
.cache_mark_preliminary <- function(
  cache_dir,
  dataset_name,
  keys,
  preliminary
) {
  partition <- stringr::str_c(names(keys), "=", unlist(keys), collapse = "/")
  path <- file.path(cache_dir, dataset_name, partition)
  marker <- file.path(path, ".preliminary")
  if (isTRUE(preliminary) && dir.exists(path)) {
    file.create(marker)
  } else if (!isTRUE(preliminary) && file.exists(marker)) {
    file.remove(marker)
  }
  invisible(NULL)
}

#' Stamp a cached partition with the ETag of the source file it came from
#'
#' For sources that republish any file at any time, where no waiting period
#' tells when a copy is final. The stamp is a `.source_etag` file inside the
#' partition directory (arrow skips files starting with ".").
#'
#' @inheritParams .cache_mark_preliminary
#' @param etag Character or NULL. ETag of the source file; NULL writes nothing.
#' @return Invisible NULL.
#' @noRd
.cache_stamp <- function(cache_dir, dataset_name, keys, etag) {
  path <- .cache_partition_path(cache_dir, dataset_name, keys)
  if (!is.null(etag) && !is.na(etag) && dir.exists(path)) {
    writeLines(etag, file.path(path, ".source_etag"))
  }
  invisible(NULL)
}


#' Does a cached partition still match its source file?
#'
#' @inheritParams .cache_stamp
#' @param etag Character or NULL. Current ETag of the source file. When it is
#'   unknown (source unreachable), the cached copy is used.
#' @return Logical. FALSE for a partition without a stamp.
#' @noRd
.cache_matches_source <- function(cache_dir, dataset_name, keys, etag) {
  if (is.null(etag) || is.na(etag)) {
    return(TRUE)
  }
  stamp <- file.path(
    .cache_partition_path(cache_dir, dataset_name, keys),
    ".source_etag"
  )
  file.exists(stamp) && identical(readLines(stamp, warn = FALSE)[1], etag)
}


#' Directory of a cached partition
#' @noRd
.cache_partition_path <- function(cache_dir, dataset_name, keys) {
  partition <- stringr::str_c(names(keys), "=", unlist(keys), collapse = "/")
  file.path(cache_dir, dataset_name, partition)
}


#' Is a monthly competence still being rewritten by DATASUS?
#'
#' @param year,month Integer competence.
#' @param open_months Integer. Months after the competence during which the
#'   source still rewrites the file.
#' @param today Date used as "now" (injectable for tests).
#' @return Logical, vectorised over `year` and `month`.
#' @noRd
.competence_open <- function(year, month, open_months, today = Sys.Date()) {
  now <- as.integer(format(today, "%Y")) * 12L + as.integer(format(today, "%m"))
  competence <- as.integer(year) * 12L + as.integer(month)
  now - competence <= open_months
}


#' Is a cached partition marked as preliminary?
#' @inheritParams .cache_mark_preliminary
#' @return Logical.
#' @noRd
.cache_is_preliminary <- function(cache_dir, dataset_name, keys) {
  partition <- stringr::str_c(names(keys), "=", unlist(keys), collapse = "/")
  file.exists(file.path(cache_dir, dataset_name, partition, ".preliminary"))
}


# ============================================================================
# Shared cache status / clear helpers (DATASUS modules)
# ============================================================================

#' Report cache status for a module
#' @param module_name Lowercase prefix used in filenames (e.g. "sim", "sih").
#' @param module_label Display label for messages (e.g. "SIM", "SIH").
#' @param cache_dir Resolved cache directory path.
#' @return Invisible tibble with file, size_mb, modified columns.
#' @noRd
.cache_status <- function(module_name, module_label, cache_dir) {
  files <- list.files(
    cache_dir,
    pattern = paste0("^", module_name, "_.*\\.(parquet|rds)$"),
    full.names = TRUE
  )

  # hive-partitioned dataset directories (e.g. sim_data/, sipni_r2_data/)
  dirs <- list.dirs(cache_dir, recursive = FALSE)
  dirs <- dirs[grepl(paste0("^", module_name, "_"), basename(dirs))]

  if (length(files) == 0 && length(dirs) == 0) {
    cli::cli_inform("No cached {module_label} files found.")
    return(invisible(tibble::tibble(
      file = character(),
      size_mb = numeric(),
      modified = as.POSIXct(character())
    )))
  }

  info <- file.info(files)
  result <- tibble::tibble(
    file = basename(files),
    size_mb = round(info$size / 1e6, 2),
    modified = info$mtime
  )

  if (length(dirs) > 0) {
    dir_rows <- lapply(dirs, function(d) {
      inner <- list.files(d, recursive = TRUE, full.names = TRUE)
      tibble::tibble(
        file = paste0(basename(d), "/ (", length(inner), " partition file(s))"),
        size_mb = round(sum(file.info(inner)$size) / 1e6, 2),
        modified = file.info(d)$mtime
      )
    })
    result <- dplyr::bind_rows(result, dplyr::bind_rows(dir_rows))
  }

  cli::cli_inform(c(
    "i" = "{module_label} cache: {nrow(result)} entr{?y/ies}, {round(sum(result$size_mb), 2)} MB total",
    "i" = "Cache directory: {.file {cache_dir}}"
  ))

  invisible(result)
}

#' Clear cached files for a module
#' @param module_name Lowercase prefix used in filenames (e.g. "sim", "sih").
#' @param module_label Display label for messages (e.g. "SIM", "SIH").
#' @param cache_dir Resolved cache directory path.
#' @return Invisible NULL.
#' @noRd
.clear_cache <- function(module_name, module_label, cache_dir) {
  files <- list.files(
    cache_dir,
    pattern = paste0("^", module_name, "_.*\\.(parquet|rds)$"),
    full.names = TRUE
  )

  # hive-partitioned dataset directories (e.g. sih_data/, sipni_r2_data/) --
  # the same set .cache_status() reports. They were left behind until
  # 2026-09-05: sih_clear_cache() answered "No cached SIH files to clear"
  # while sih_cache_status() listed the partitions, and a "cold" download
  # measured right after clearing was in fact served from the cache.
  dirs <- list.dirs(cache_dir, recursive = FALSE)
  dirs <- dirs[grepl(paste0("^", module_name, "_"), basename(dirs))]

  if (length(files) == 0 && length(dirs) == 0) {
    cli::cli_inform("No cached {module_label} files to clear.")
    return(invisible(NULL))
  }

  n_removed <- if (length(files) > 0) sum(file.remove(files)) else 0L
  n_partitions <- 0L
  if (length(dirs) > 0) {
    n_partitions <- sum(vapply(
      dirs,
      function(d) {
        length(list.files(d, recursive = TRUE))
      },
      integer(1)
    ))
    unlink(dirs, recursive = TRUE)
  }

  msg <- "Removed {n_removed} cached {module_label} file(s)"
  if (n_partitions > 0) {
    msg <- paste0(
      msg,
      " and {n_partitions} partition file(s) in ",
      "{length(dirs)} dataset director{?y/ies}"
    )
  }
  cli::cli_inform(c("v" = paste0(msg, ".")))

  invisible(NULL)
}
