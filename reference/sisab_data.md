# Download SISAB Coverage Data

Downloads and returns primary care coverage data from the SISAB
relatorioaps API. Data is aggregated (coverage indicators per geographic
unit and period), not individual-level microdata.

## Usage

``` r
sisab_data(
  year,
  type = "aps",
  level = "uf",
  month = NULL,
  uf = NULL,
  vars = NULL,
  cache = TRUE,
  cache_dir = NULL
)
```

## Arguments

- year:

  Integer. Year(s) of the data. Required.

- type:

  Character. Report type to download. Default: `"aps"` (APS coverage).
  See
  [`sisab_info()`](https://sidneybissoli.github.io/healthbR/reference/sisab_info.md)
  for all types.

- level:

  Character. Geographic aggregation level. Default: `"uf"`. One of:
  `"brazil"`, `"region"`, `"uf"`, `"municipality"`.

- month:

  Integer. Month(s) to download (1–12). If NULL (default), downloads all
  the months the source has for the year.

- uf:

  Character. Two-letter state abbreviation to filter by when `level` is
  `"uf"` or `"municipality"`. If NULL (default), returns all states.
  Example: `"SP"`, `c("SP", "RJ")`.

- vars:

  Character vector. Variables to keep. If NULL (default), returns all
  available variables. Use
  [`sisab_variables()`](https://sidneybissoli.github.io/healthbR/reference/sisab_variables.md)
  to see available variables.

- cache:

  Logical. If TRUE (default), caches downloaded data for faster future
  access.

- cache_dir:

  Character. Directory for caching. Default:
  `tools::R_user_dir("healthbR", "cache")`.

## Value

A tibble with coverage data. Includes columns `year`, `month` and `type`
to identify the source when multiple years/types are combined. The other
column names are preserved from the API (camelCase).

## Details

Data is fetched from the relatorioaps REST API
(`https://relatorioaps.saude.gov.br`), the public reporting portal for
primary care in Brazil.

Six report types are available:

- `"aps"` (default): APS potential coverage – people the primary care
  teams (eSF, eAP, eSFR, eCR, eAPP) can serve, over the population.
  From 2021. It can exceed 100\\

- `"sb"`: Oral health coverage – dental care teams. From 2023.

- `"acs"`: Community health agents – 575 people per agent. From July
  2007.

- `"pns"`: APS coverage as monitored in the National Health Plan (*Plano
  Nacional de Saude*; it is not the National Health Survey of
  [`pns_data()`](https://sidneybissoli.github.io/healthbR/reference/pns_data.md))
  – people registered with teams paid by the Ministry. December 2020 to
  May 2024.

- `"ab"`: Primary care and family health coverage by the previous
  method. July 2007 to December 2020.

- `"sb_v1"`: Oral health coverage by the previous method. July 2007 to
  December 2024.

### Comparing types and years

Each type has its own method, so do not join them in one series. An eSF
team counts as 3,450 people in `"ab"`, which stops at 100\\ `"aps"`,
which does not. In December 2023, oral health coverage was 61.2\\ also
moves when the Ministry adopts a new population: `"aps"` went from
87.8\\ fell from 213.3 to 203.1 million.

### Months that are incomplete at the source

`sisab_data()` warns when a month has no teams, agents or registered
people at the source. In December 2026 that was the case of July 2007
(`"acs"`), May 2024 (`"pns"`), October 2024 (`"sb_v1"`) and several
months of 2026 (`"aps"` and `"sb"`).

### Cache

The Ministry recalculates past months without notice. Cached data are
read from the source again after 30 days, or after one day when a
requested month had not been published.

For municipality-level data, it is recommended to filter by UF using the
`uf` parameter to avoid large downloads.

### Parallel downloads

When downloading multiple months, install furrr and future and set a
parallel plan to speed up downloads:
`future::plan(future::multisession, workers = 4)`. See
[`vignette("healthbR")`](https://sidneybissoli.github.io/healthbR/articles/healthbR.md)
for details.

## See also

[`sisab_info()`](https://sidneybissoli.github.io/healthbR/reference/sisab_info.md)
for report type descriptions,
[`censo_populacao()`](https://sidneybissoli.github.io/healthbR/reference/censo_populacao.md)
for population denominators.

Other sisab:
[`sisab_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/sisab_cache_status.md),
[`sisab_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/sisab_clear_cache.md),
[`sisab_info()`](https://sidneybissoli.github.io/healthbR/reference/sisab_info.md),
[`sisab_variables()`](https://sidneybissoli.github.io/healthbR/reference/sisab_variables.md),
[`sisab_years()`](https://sidneybissoli.github.io/healthbR/reference/sisab_years.md)

## Examples

``` r
if (FALSE) { # interactive()
# APS coverage by state, January 2024
sisab_data(year = 2024, month = 1)

# National total, full year 2023
sisab_data(year = 2023, level = "brazil")

# Oral health coverage by UF
sisab_data(year = 2024, type = "sb", month = 6)

# Primary care coverage before 2021, by the previous method
sisab_data(year = 2019, type = "ab", month = 12)

# Municipality level for Sao Paulo
sisab_data(year = 2024, level = "municipality", uf = "SP", month = 1)
}
```
