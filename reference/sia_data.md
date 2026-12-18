# Download SIA Outpatient Production Microdata

Downloads and returns outpatient production microdata from DATASUS FTP.
Each row represents one outpatient production record. Data is organized
monthly – one .dbc file per type, state (UF), and month.

## Usage

``` r
sia_data(
  year,
  type = "PA",
  month = NULL,
  vars = NULL,
  uf = NULL,
  procedure = NULL,
  diagnosis = NULL,
  parse = TRUE,
  col_types = NULL,
  cache = TRUE,
  cache_dir = NULL,
  lazy = FALSE,
  backend = c("arrow", "duckdb")
)
```

## Arguments

- year:

  Integer. Year(s) of the data. Required.

- type:

  Character. File type to download. Default: `"PA"` (outpatient
  production). See
  [`sia_info()`](https://sidneybissoli.github.io/healthbR/reference/sia_info.md)
  for all 14 types.

- month:

  Integer. Month(s) of the data (1-12). If NULL (default), downloads all
  12 months. Example: `1` (January), `1:6` (first semester).

- vars:

  Character vector. Variables to keep. If NULL (default), returns all
  available variables. Use
  [`sia_variables()`](https://sidneybissoli.github.io/healthbR/reference/sia_variables.md)
  with the same `type` to see available variables.

- uf:

  Character. Two-letter state abbreviation(s) to download. If NULL
  (default), downloads all 27 states. Example: `"SP"`, `c("SP", "RJ")`.

- procedure:

  Character. SIGTAP procedure code pattern(s) to filter by: `PA_PROC_ID`
  in types PA, PS and SAD, `PROC_ID` in BI and the main procedure
  `AP_PRIPAL` in the APAC types. Supports partial matching (prefix). If
  NULL (default), returns all procedures. Example: `"0301"`
  (consultations).

- diagnosis:

  Character. CID-10 code pattern(s) to filter by principal diagnosis:
  `PA_CIDPRI` in type PA, `CIDPRI` in BI, PS and SAD, `AP_CIDPRI` in the
  APAC types and `CO_CIDPRIM` in ABO. Supports partial matching
  (prefix). If NULL (default), returns all diagnoses. Example: `"J"`
  (respiratory diseases).

- parse:

  Logical. If TRUE (default), converts columns to appropriate types
  (integer, double, Date) based on the variable metadata. Use
  [`sia_variables()`](https://sidneybissoli.github.io/healthbR/reference/sia_variables.md)
  to see the target type for each variable. Set to FALSE for
  backward-compatible all-character output.

- col_types:

  Named list. Override the default type for specific columns. Names are
  column names, values are type strings: `"character"`, `"integer"`,
  `"double"`, `"date_dmy"`, `"date_ymd"`, `"date_ym"`, `"date"`.
  Example: `list(PA_VALAPR = "character")` to keep PA_VALAPR as
  character.

- cache:

  Logical. If TRUE (default), caches downloaded data for faster future
  access.

- cache_dir:

  Character. Directory for caching. Default:
  `tools::R_user_dir("healthbR", "cache")`.

- lazy:

  Logical. If TRUE, returns a lazy query object instead of a tibble.
  Requires the arrow package. The lazy object supports dplyr verbs
  (filter, select, mutate, etc.) which are pushed down to the query
  engine before collecting into memory. Call
  [`dplyr::collect()`](https://dplyr.tidyverse.org/reference/compute.html)
  to materialize the result. Default: FALSE.

- backend:

  Character. Backend for lazy evaluation: `"arrow"` (default) or
  `"duckdb"`. Only used when `lazy = TRUE`. DuckDB backend requires the
  duckdb package.

## Value

A tibble with outpatient production microdata. Includes columns `year`,
`month`, and `uf_source` to identify the source when multiple
years/months/states are combined.

## Details

Data is downloaded from DATASUS FTP as .dbc files (one per
type/state/month). The .dbc format is decompressed internally using
vendored C code from the blast library. No external dependencies are
required.

SIA data is monthly, so downloading an entire year for all states
requires 324 files (27 UFs x 12 months) per type. Use `uf` and `month`
to limit downloads.

The SIA has 14 file types. The default `"PA"` (outpatient production)
has the whole production; the others detail part of it. Not every type
exists for every state and month. Use
[`sia_info()`](https://sidneybissoli.github.io/healthbR/reference/sia_info.md)
to see all types.

### Files split in parts

DATASUS splits the largest files: PA of SP since December 2011, of MG
and RJ since 2021 and of RS and PR in some months of 2025 and 2026, and
BI of MG, RJ and SP since May 2023. The parts are downloaded and
returned together, and if one of them fails the month is reported as
failed. These months have millions of rows: use `lazy = TRUE` or few
months at a time.

### Recent months

DATASUS rewrites each file for about 14 months after its competence. The
cached copy of a month inside this window is downloaded again on the
next call; after it, the cache is used.

### Counting like TabNet

Sum `PA_QTDAPR` (approved) or `PA_QTDPRO` (presented) for quantities and
`PA_VALAPR` or `PA_VALPRO` for values: rows are not procedures. The
month is the one of processing (`PA_MVM`), not the one of care
(`PA_CMP`).

### Known problems of the source

In the AB files from April 2013 on, most `AB_*` values are in the wrong
column; type ABO has the same records in order since January 2014. In
the AMP files the values of the `AMP_*` columns do not match their
names. Both are returned as they come, as text. The diagnoses of ABO are
not filled (`0000`). The provider type (`PA_TIPPRE` and equivalents) is
`00` in recent years (last filled in 2015).

### Parallel downloads

When downloading multiple files (e.g., several months or states),
install furrr and future and set a parallel plan to speed up downloads:
`future::plan(future::multisession, workers = 4)`. See
[`vignette("healthbR")`](https://sidneybissoli.github.io/healthbR/articles/healthbR.md)
for details.

## See also

[`sia_info()`](https://sidneybissoli.github.io/healthbR/reference/sia_info.md)
for file type descriptions,
[`censo_populacao()`](https://sidneybissoli.github.io/healthbR/reference/censo_populacao.md)
for population denominators.

Other sia:
[`sia_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/sia_cache_status.md),
[`sia_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/sia_clear_cache.md),
[`sia_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/sia_dictionary.md),
[`sia_info()`](https://sidneybissoli.github.io/healthbR/reference/sia_info.md),
[`sia_variables()`](https://sidneybissoli.github.io/healthbR/reference/sia_variables.md),
[`sia_years()`](https://sidneybissoli.github.io/healthbR/reference/sia_years.md)

## Examples

``` r
if (FALSE) { # interactive()
# all outpatient production in Acre, January 2022
ac_jan <- sia_data(year = 2022, month = 1, uf = "AC")

# filter by procedure code
consult <- sia_data(year = 2022, month = 1, uf = "AC",
                    procedure = "0301")

# filter by diagnosis (CID-10)
resp <- sia_data(year = 2022, month = 1, uf = "AC",
                 diagnosis = "J")

# only key variables
sia_data(year = 2022, month = 1, uf = "AC",
         vars = c("PA_PROC_ID", "PA_CIDPRI", "PA_SEXO",
                  "PA_IDADE", "PA_VALAPR"))

# different file type (APAC Medicamentos)
med <- sia_data(year = 2022, month = 1, uf = "AC", type = "AM")

# a large state: query the cached parquet instead of loading it
sp <- sia_data(year = 2024, month = 1, uf = "SP", lazy = TRUE)
}
```
