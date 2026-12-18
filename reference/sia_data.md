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
  production), the only one before 2008. See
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
  `AP_PRIPAL` in the APAC types. Supports partial matching (prefix).
  Until 2007 the codes are not SIGTAP: see the section on 1994-2007. If
  NULL (default), returns all procedures. Example: `"0301"`
  (consultations).

- diagnosis:

  Character. CID-10 code pattern(s) to filter by principal diagnosis:
  `PA_CIDPRI` in type PA, `CIDPRI` in BI, PS and SAD, `AP_CIDPRI` in
  types AD, AM, AN, AQ and AR. An error in types AB, ABO, ACF, AMP and
  ATD, in which DATASUS does not fill the diagnosis, and before July
  1999, when the files do not have it. Until October 1999 it is missing
  in most states, with a warning. Supports partial matching (prefix). If
  NULL (default), returns all diagnoses. Example: `"J"` (respiratory
  diseases).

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

### July 1994 to December 2007

Before 2008 DATASUS publishes type PA only, in another layout, returned
with its own column names: use `sia_variables(year = 2007)` and
`sia_dictionary(year = 2007)`. What changes:

- The procedure is `PA_CODPRO`, in tables older than SIGTAP: 3 digits
  until October 1999 and 7 digits after it. `procedure` filters by it
  and cannot mix years before and after 2008. The labels are in
  `sia_dictionary("PA_CODPRO", year = 2007)`.

- There is no sex, race, exact age or municipality of residence. The age
  group is in `PA_FXETAR` from November 1999 on and, before it, in part
  of the codes of `PA_TIPATE`.

- Diagnoses (CID-10) are in APAC records only. The columns start in July
  1999 and are filled in every state from November 1999 on.

- `PA_MORFOL` has the morphology of the tumor until December 2006. From
  July 2007 on it has a few CID-10 codes instead.

- In 2006 many states have `"A"` (APAC) in `PA_DOCORIG` for BPA records
  too. The records of APAC are the ones with a number, not zeros, in
  `PA_NUMAPA`.

- The facility (`PA_CODUNI`) has a code of the SIA until July 2003 and
  then the CNES without its last digit (6 digits, not 7). Compare it
  with the first 6 digits of the CNES.

- The months are `PA_DATPR` (processing) and `PA_DATREF` (care),
  returned as AAAAMM in every year; the files until October 1999 have
  the year in two digits.

- Columns with the same name can have other codes: `PA_CONDIC`,
  `PA_TIPPRE` and `PA_DOCORIG`, for example.

- The type of management (`PA_CONDIC`) is missing in 13 files of SP and
  RR, from 1995 to 1997.

A few rows have codes or dates with typing errors, kept as they are in
the files. In July 1994 `PA_INDICA` also has codes 1, 2 and 3, without a
table, in rows with nothing approved. Every value is in reais, the
currency introduced in the first month of the series. The APAC files of
2001 to 2007, with one row per patient, are in another folder of the FTP
and are not read.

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
(`PA_CMP`). The same four columns exist since 1994, with the month in
`PA_DATPR`: group by it, because a few files of 1995 also have rows
processed in other months. In three of the files checked (MS 2001-05, MT
2002-03 and PB 2002-03) TabNet counts up to 8% more basic care
procedures than the public file has.

### Columns put back in place

DATASUS writes two file types with the values in the wrong columns, and
`sia_data()` puts them back, following the layout of the APAC records:

- **AB**, since April 2013: the records are the follow-up after
  bariatric surgery, under the columns of the older report. The result
  has the columns of type ABO, plus the weight loss (`AB_PESOPER`,
  `AB_KGPERD`). From January 2014 to July 2025, the last month of AB,
  both types have the same records and AB is more complete: ABO has no
  body mass index and only the first digit of `AB_ANOACOM`. After it,
  only ABO is published.

- **AMP**: the records are the multiprofessional follow-up of kidney
  disease, under the columns of the dialysis report. The start date of
  the treatment and the hemoglobin are not in the files (of the latter,
  only the first digit) and are not returned.

A warning tells when a file does not have the layout expected.

### Known problems of the source

The main diagnosis is not filled in types AB, ABO, ACF, AMP and ATD. The
provider type (`PA_TIPPRE` and equivalents) was last filled in 2015: use
the legal nature (`PA_NAT_JUR`). Measures typed by the facilities (body
mass index, weight, laboratory results) come as text, without a
consistent unit or decimal separator. The DATASUS layout gives
`AP_POLIVIT` and `AP_ATV_FIS` (multivitamin and physical activity) in
the opposite order to the ABO files; healthbR follows the ABO files.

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

# before 2008 the columns and the procedure codes are others
old <- sia_data(year = 2000, month = 1, uf = "AC", procedure = "0201")

# a large state: query the cached parquet instead of loading it
sp <- sia_data(year = 2024, month = 1, uf = "SP", lazy = TRUE)
}
```
