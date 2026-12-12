# Download SINASC Live Birth Microdata

Downloads and returns live birth microdata from DATASUS FTP. Each row
represents one live birth record (Declaracao de Nascido Vivo). Data is
downloaded per state (UF) as compressed .dbc files, decompressed
internally, and returned as a tibble.

## Usage

``` r
sinasc_data(
  year,
  vars = NULL,
  uf = NULL,
  anomaly = NULL,
  parse = TRUE,
  col_types = NULL,
  cache = TRUE,
  cache_dir = NULL,
  lazy = FALSE,
  backend = c("arrow", "duckdb"),
  preliminary = FALSE
)
```

## Arguments

- year:

  Integer. Year(s) of the data. Required.

- vars:

  Character vector. Variables to keep. If NULL (default), returns all
  available variables. Use
  [`sinasc_variables()`](https://sidneybissoli.github.io/healthbR/reference/sinasc_variables.md)
  to see available variables.

- uf:

  Character. Two-letter state abbreviation(s) of the mother's state of
  residence. If NULL (default), downloads all 27 states. `"EX"` reads
  births in Brazil to mothers residing abroad (from 2014), which are in
  no state file and are never included by default. Example: `"SP"`,
  `c("SP", "RJ")`, `"EX"`.

- anomaly:

  Character. CID-10 code pattern(s) to filter by congenital anomaly
  (`CODANOMAL`). Supports partial matching (prefix). If NULL (default),
  returns all records. Example: `"Q90"` (Down syndrome), `"Q"` (all
  anomalies).

- parse:

  Logical. If TRUE (default), converts columns to appropriate types
  (integer, double, Date) based on the variable metadata. Use
  [`sinasc_variables()`](https://sidneybissoli.github.io/healthbR/reference/sinasc_variables.md)
  to see the target type for each variable. Set to FALSE for
  backward-compatible all-character output.

- col_types:

  Named list. Override the default type for specific columns. Names are
  column names, values are type strings: `"character"`, `"integer"`,
  `"double"`, `"date_dmy"`, `"date_ymd"`, `"date_ym"`, `"date"`.
  Example: `list(PESO = "character")` to keep PESO as character.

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

- preliminary:

  Logical. If FALSE (default), only final years are accepted and asking
  for a preliminary year is an error. Set to TRUE to read preliminary
  years too (see
  [`sinasc_years()`](https://sidneybissoli.github.io/healthbR/reference/sinasc_years.md)
  with `status = "preliminary"`).

## Value

A tibble with live birth microdata. Includes columns `year` and
`uf_source` to identify the source when multiple years/states are
combined.

## Details

Data is downloaded from DATASUS FTP as .dbc files (one per state per
year). The .dbc format is decompressed internally using vendored C code
from the blast library. No external dependencies are required.

When `uf` is specified, only the requested state(s) are downloaded,
making the operation much faster than downloading the entire country.

### 1994-1995

Before 1996 the files follow another layout, returned as published:
several columns have other names (`DATA_NASC`, `MUNI_MAE`, `MUNI_OCOR`,
`LOCAL_OCOR`, `TIPO_PARTO`, `TIPO_GRAV`, `IDADE_MAE`, `INSTR_MAE`,
`RACCOR`, `PRE_NATAL` instead of `DTNASC`, `CODMUNRES`, `CODMUNNASC`,
`LOCNASC`, `PARTO`, `GRAVIDEZ`, `IDADEMAE`, `ESCMAE`, `RACACOR`,
`CONSULTAS`). `DATA_NASC` is `yyyymmdd` and the day or month is
sometimes `00` (not recorded), so it stays character. Codes of
categorical columns may differ from those in
[`sinasc_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/sinasc_dictionary.md),
which describes the current layout. Births with unknown state of
residence in 1995 (a separate DATASUS file) are not read, as they are
not in the TabNet totals.

### Mothers residing abroad

Births in Brazil to mothers residing abroad are in a file of their own
(`uf = "EX"`, from 2014; about 700 a year). They are in no state file
and TabNet leaves them out of its totals by residence and by place of
birth, so `uf = NULL` does not read them; `CODMUNNASC` gives the
municipality of birth and `CODPAISRES` the country of residence.

### Preliminary years

DATASUS closes year N around December of N+1. Until then, N and N+1 are
published as preliminary data, which the Ministry of Health rewrites
without notice. Preliminary years are read only with
`preliminary = TRUE`; they are always downloaded again (the cache never
serves them), and a partition cached while a year was preliminary is
downloaded again once the year turns final.

### Parallel downloads

When downloading multiple files (e.g., several years or states), install
furrr and future and set a parallel plan to speed up downloads:
`future::plan(future::multisession, workers = 4)`. See
[`vignette("healthbR")`](https://sidneybissoli.github.io/healthbR/articles/healthbR.md)
for details.

## See also

[`censo_populacao()`](https://sidneybissoli.github.io/healthbR/reference/censo_populacao.md)
for population denominators to calculate birth rates.

Other sinasc:
[`sinasc_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/sinasc_cache_status.md),
[`sinasc_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/sinasc_clear_cache.md),
[`sinasc_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/sinasc_dictionary.md),
[`sinasc_info()`](https://sidneybissoli.github.io/healthbR/reference/sinasc_info.md),
[`sinasc_variables()`](https://sidneybissoli.github.io/healthbR/reference/sinasc_variables.md),
[`sinasc_years()`](https://sidneybissoli.github.io/healthbR/reference/sinasc_years.md)

## Examples

``` r
if (FALSE) { # interactive()
# all births in Acre, 2022
ac_2022 <- sinasc_data(year = 2022, uf = "AC")

# births with anomalies in Sao Paulo, 2020-2022
anomalies_sp <- sinasc_data(year = 2020:2022, uf = "SP", anomaly = "Q")

# only key variables, Rio de Janeiro, 2022
sinasc_data(year = 2022, uf = "RJ",
            vars = c("DTNASC", "SEXO", "PESO",
                     "IDADEMAE", "PARTO", "CONSULTAS"))

# births in Brazil to mothers residing abroad, 2024
sinasc_data(year = 2024, uf = "EX")

# older layout, own column names
sinasc_data(year = 1995, uf = "AC")

# preliminary data (may still be rewritten by the Ministry of Health)
sinasc_data(year = max(sinasc_years("preliminary")), uf = "AC",
            preliminary = TRUE)
}
```
