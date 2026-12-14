# Download SIH Hospital Admission Microdata

Returns hospital admission microdata. By default the SIH-RD files ("AIH
reduzida"), one row per approved hospital admission record (AIH); `type`
reads the professional-services (SP) or rejected-AIH (RJ) files instead.
Data is organized monthly – one file per state (UF) per billing
competence (month).

## Usage

``` r
sih_data(
  year,
  month = NULL,
  vars = NULL,
  uf = NULL,
  diagnosis = NULL,
  parse = TRUE,
  col_types = NULL,
  cache = TRUE,
  cache_dir = NULL,
  lazy = FALSE,
  backend = c("arrow", "duckdb"),
  source = c("r2", "datasus"),
  r2_credentials = NULL,
  type = "RD"
)
```

## Arguments

- year:

  Integer. Year(s) of the data. Required.

- month:

  Integer. Month(s) of the data (1-12). If NULL (default), downloads all
  12 months. Example: `1` (January), `1:6` (first semester).

- vars:

  Character vector. Variables to keep. If NULL (default), returns all
  available variables. Use
  [`sih_variables()`](https://sidneybissoli.github.io/healthbR/reference/sih_variables.md)
  to see available variables.

- uf:

  Character. Two-letter state abbreviation(s) to download. If NULL
  (default), downloads all 27 states. Example: `"SP"`, `c("SP", "RJ")`.

- diagnosis:

  Character. CID-10 code pattern(s) to filter by principal diagnosis
  (`DIAG_PRINC`; `SP_CIDPRI` in SP files). Supports partial matching
  (prefix). If NULL (default), returns all diagnoses. Example: `"I21"`
  (acute myocardial infarction), `"J"` (respiratory).

- parse:

  Logical. If TRUE (default), converts columns to appropriate types
  (integer, double, Date) based on the variable metadata. Use
  [`sih_variables()`](https://sidneybissoli.github.io/healthbR/reference/sih_variables.md)
  to see the target type for each variable. Set to FALSE for
  backward-compatible all-character output.

- col_types:

  Named list. Override the default type for specific columns. Names are
  column names, values are type strings: `"character"`, `"integer"`,
  `"double"`, `"date_dmy"`, `"date_ymd"`, `"date_ym"`, `"date"`.
  Example: `list(VAL_TOT = "character")` to keep VAL_TOT as character.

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

- source:

  Character. Source priority: `c("r2", "datasus")` (default) reads from
  the healthbr-data R2 mirror and falls back to the DATASUS FTP if the
  mirror yields nothing; `"r2"` or `"datasus"` alone pins a source. The
  R2 source requires the arrow package; without it the package uses the
  FTP directly.

- r2_credentials:

  List or NULL. Credentials for the R2 bucket (`access_key_id`,
  `secret_access_key`, optionally `endpoint` and `bucket`). NULL
  (default) uses the public read-only token of the healthbr-data mirror.

- type:

  Character. Which SIH file to read: `"RD"` (default, approved AIHs, one
  row per AIH, 1992-), `"SP"` (professional services, one row per act
  billed inside an AIH, 1997-) or `"RJ"` (rejected AIHs, 2006-). See the
  section "File types".

## Value

A tibble with hospital admission microdata. Includes columns `year`,
`month`, and `uf_source` to identify the source file when multiple
years/months/states are combined: `year`/`month` are the BILLING
COMPETENCE of the AIH (the month the account was processed), not the
admission date, which is `DT_INTER`; `uf_source` is the state of the
hospital, not of the patient's residence (`MUNIC_RES`). Two attributes
record where the data came from: `attr(x, "healthbr_source")` (`"r2"`,
`"datasus"`, or `c("r2", "datasus")` when the mirror lacked some files
and they were read from the FTP) and, when the mirror served rows,
`attr(x, "healthbr_provenance")`, a tibble with one row per mirror file
(competence, UF, DATASUS URL, MD5, size, record count and processing
timestamp) – see
[`sih_status()`](https://sidneybissoli.github.io/healthbR/reference/sih_status.md).

## Details

By default data are read from the **healthbr-data R2 mirror** (Parquet
on Cloudflare R2, values byte-identical to the Ministry's `.dbc` files,
with provenance metadata for every file) and the package falls back to
the DATASUS FTP if the mirror is unreachable – see `source`. Both
transports share the same local cache, because the content is the same
by construction.

### File types

DATASUS publishes three files per state and competence, all read the
same way (same sources, cache rules and `year`/`month`/`uf_source`
columns):

- **RD** (default): approved AIHs, one row per AIH. Mirror 1992-, FTP
  2008-.

- **SP**: professional services, one row per act (procedure, exam, ICU
  day, prosthesis...) billed inside an AIH – about 11 rows per AIH, so a
  month of a large state has millions of rows. Joins to RD by
  `SP_NAIH == N_AIH`; `SP_U_AIH == "1"` marks one row per AIH (their
  count equals the RD rows of the same file, measured on Acre 2025-01).
  Mirror 1997-, FTP 2008-.

- **RJ**: AIHs rejected in processing. RD layout (without the
  federal/manager supplements, UCI and the nine secondary diagnoses)
  plus `ST_SITUAC`, `ST_BLOQ` and `ST_MOT_BLO`, whose codes DATASUS does
  not publish. Not on the mirror: always read from the FTP, 2006-. Some
  AIHs reappear in RD after correction (4.6\\

A state without rejected AIHs in a month has no RJ file; it is reported
as a failed download.

### Sources

The mirror stores each DATASUS file `RD{UF}{yy}{mm}.dbc` as one Parquet
partition `sih/rd/ano=YYYY/mes=MM/uf=XX/`, all columns as character, and
publishes a manifest with the MD5 and size of every source file. Reading
from it needs no decompression and transfers only the columns actually
used. The FTP path downloads the `.dbc` (decompressed internally with
vendored C code from the blast library; no external dependencies). A
file the mirror does not have yet (it is updated weekly) is read from
the FTP, from 2008 on.

### Recent competences change

DATASUS rewrites each file every month for about 13 months after its
competence, adding late AIHs and revising values (measured in December
2026: Amazonas 2026-09 went from 19,722 to 21,983 AIHs in one rewrite).
Files of the last 14 competences are therefore never served from the
local cache: they are read again from the source on every call, and the
copy cached once the competence closes is kept. The mirror follows the
FTP weekly, so for the newest competences `source = "datasus"` can be a
few days ahead of it.

### Counting like TabNet

Each row is one approved AIH ("AIH pagas" in TabNet). TabNet's
"Internacoes" excludes long-stay continuation AIHs (`IDENT == "5"`):
count `IDENT != "5"` to reproduce it. "Valor total" is the sum of
`VAL_TOT`, in the currency of the competence (cruzeiros in 1992, not
deflated). By state, TabNet's "local de internacao" tables match
`uf_source`. Measured against TabNet for AC, AM and SE in 1992-01,
1995-06, 2000-12, 2007-07, 2008-01, 2012-06, 2019-03, 2023-07 and
2025-01: equal counts and values.

### Competence versus admission date

A file of competence `2023-01` holds the admissions billed in January
2023, including admissions that started months earlier; conversely the
admissions of December 2023 are spread over the competences of December
2023 to April 2024. Measured on the whole mirror (2016-2026), the four
competences following a year close 99.7-99.9% of that year's admissions.
To count admissions by the date they started, filter on `DT_INTER` after
reading a window of competences.

### Lazy evaluation with R2

With `lazy = TRUE` and the R2 source first, the returned object is a
remote dataset over the mirror: nothing is downloaded until
[`dplyr::collect()`](https://dplyr.tidyverse.org/reference/compute.html),
and filters/column selections are pushed down to the Parquet files.
Listing the mirror takes a few seconds. With `source = "datasus"`, lazy
evaluation works over the local cache as before.

SIH data is monthly, so an entire year for all states means 324 files
(27 UFs x 12 months). Use `uf` and `month` to limit reads.

### Parallel downloads

When downloading multiple files (e.g., several months or states),
install furrr and future and set a parallel plan to speed up downloads:
`future::plan(future::multisession, workers = 4)`. See
[`vignette("healthbR")`](https://sidneybissoli.github.io/healthbR/articles/healthbR.md)
for details.

## See also

[`censo_populacao()`](https://sidneybissoli.github.io/healthbR/reference/censo_populacao.md)
for population denominators to calculate hospitalization rates.

Other sih:
[`sih_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/sih_cache_status.md),
[`sih_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/sih_clear_cache.md),
[`sih_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/sih_dictionary.md),
[`sih_info()`](https://sidneybissoli.github.io/healthbR/reference/sih_info.md),
[`sih_status()`](https://sidneybissoli.github.io/healthbR/reference/sih_status.md),
[`sih_variables()`](https://sidneybissoli.github.io/healthbR/reference/sih_variables.md),
[`sih_years()`](https://sidneybissoli.github.io/healthbR/reference/sih_years.md)

## Examples

``` r
if (FALSE) { # interactive()
# all admissions in Acre, January 2022
ac_jan <- sih_data(year = 2022, month = 1, uf = "AC")

# heart attacks in Sao Paulo, first semester 2022
infarct_sp <- sih_data(year = 2022, month = 1:6, uf = "SP",
                        diagnosis = "I21")

# professional services (acts) of the Acre AIHs of January 2022
sp_ac <- sih_data(year = 2022, month = 1, uf = "AC", type = "SP")

# rejected AIHs, Acre, January 2022 (FTP only)
rj_ac <- sih_data(year = 2022, month = 1, uf = "AC", type = "RJ")

# only key variables, Rio de Janeiro, March 2022
sih_data(year = 2022, month = 3, uf = "RJ",
         vars = c("DIAG_PRINC", "DT_INTER", "SEXO",
                  "IDADE", "MORTE", "VAL_TOT"))
}
```
