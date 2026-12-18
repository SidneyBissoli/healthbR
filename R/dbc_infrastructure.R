# dbc infrastructure for healthbR package
# shared functions for reading DATASUS .dbc files
# used by SIM, SIH, SINASC, CNES, and other DATASUS modules

# ============================================================================
# .dbc2dbf - decompress .dbc to .dbf
# ============================================================================

#' Decompress a .dbc file to .dbf (internal)
#'
#' Calls the vendored C code (blast library) to decompress a DATASUS .dbc
#' file into a standard .dbf file.
#'
#' @param input_file Character. Path to the input .dbc file.
#' @param output_file Character. Path to the output .dbf file.
#'
#' @return Logical. TRUE if decompression succeeded, FALSE otherwise.
#'
#' @noRd
.dbc2dbf <- function(input_file, output_file) {
  if (!file.exists(input_file)) {
    cli::cli_abort("File not found: {.file {input_file}}")
  }

  result <- .C(
    "healthbR_dbc2dbf",
    input = as.character(normalizePath(input_file, mustWork = TRUE)),
    output = as.character(path.expand(output_file)),
    ret_code = as.integer(0L),
    error_str = as.character("")
  )

  if (result$ret_code != 0L) {
    cli::cli_warn(c(
      "DBC decompression failed.",
      "x" = "Error: {result$error_str}",
      "i" = "File: {.file {input_file}}"
    ))
    return(FALSE)
  }

  file.exists(output_file) && file.size(output_file) > 0
}


# ============================================================================
# .read_dbc - read a .dbc file into a tibble
# ============================================================================

#' Read a .dbc file into a tibble (internal)
#'
#' Decompresses a DATASUS .dbc file to a temporary .dbf, reads it with
#' foreign::read.dbf(), and converts all columns to character for safety.
#'
#' @param file Character. Path to the .dbc file.
#'
#' @return A tibble with all columns as character.
#'
#' @noRd
.read_dbc <- function(file) {
  if (!file.exists(file)) {
    cli::cli_abort("File not found: {.file {file}}")
  }

  # create temporary .dbf file
  temp_dbf <- tempfile(fileext = ".dbf")
  on.exit(if (file.exists(temp_dbf)) file.remove(temp_dbf), add = TRUE)

  # decompress .dbc to .dbf
  success <- .dbc2dbf(file, temp_dbf)

  if (!success) {
    cli::cli_abort(c(
      "Failed to decompress .dbc file.",
      "x" = "File: {.file {file}}",
      "i" = "The file may be corrupted or in an unexpected format."
    ))
  }

  # read .dbf with foreign::read.dbf (returns data.frame)
  df <- foreign::read.dbf(temp_dbf, as.is = TRUE)

  # convert all columns to character (preserves leading zeros, etc.)
  df[] <- lapply(df, function(x) .latin1_column_to_utf8(as.character(x)))

  # return as tibble
  tibble::as_tibble(df)
}

#' Re-encode the latin1 values of a character column as UTF-8
#'
#' DATASUS writes accented text in latin1, and foreign::read.dbf() returns the
#' bytes as they are: invalid UTF-8, which makes trimws() fail and DuckDB
#' refuse the cached parquet file. Valid values are left untouched. ISO-8859-1
#' maps all 256 bytes, so the masked CPF of the CNES professionals (bytes
#' 0x80-0x84) stay distinct.
#'
#' @param x Character vector.
#' @return Character vector, all valid UTF-8.
#' @noRd
.latin1_column_to_utf8 <- function(x) {
  bad <- !is.na(x) & !validUTF8(x)
  if (any(bad)) {
    x[bad] <- iconv(x[bad], from = "ISO-8859-1", to = "UTF-8")
  }
  x
}

# NOTE: .datasus_download() has been moved to R/utils-download.R
# It is still available to all package functions via the shared namespace.
