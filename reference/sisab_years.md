# List Available SISAB Years

Returns an integer vector with the years for which SISAB coverage data
are available from the relatorioaps API.

## Usage

``` r
sisab_years(type = NULL)
```

## Arguments

- type:

  Character. Report type. If NULL (default), returns the years covered
  by at least one type. See
  [`sisab_info()`](https://sidneybissoli.github.io/healthbR/reference/sisab_info.md)
  for all types.

## Value

An integer vector of available years.

## Details

Availability by report type:

- `aps`: APS potential coverage (2021–present)

- `sb`: Oral health coverage (2023–present)

- `acs`: Community health agents (July 2007–present)

- `pns`: APS coverage in the National Health Plan (December 2020–May
  2024)

- `ab`: Primary care coverage, previous method (July 2007–December 2020)

- `sb_v1`: Oral health coverage, previous method (July 2007–December
  2024)

The Ministry publishes each month with a lag of two to three months.

## See also

Other sisab:
[`sisab_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/sisab_cache_status.md),
[`sisab_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/sisab_clear_cache.md),
[`sisab_data()`](https://sidneybissoli.github.io/healthbR/reference/sisab_data.md),
[`sisab_info()`](https://sidneybissoli.github.io/healthbR/reference/sisab_info.md),
[`sisab_variables()`](https://sidneybissoli.github.io/healthbR/reference/sisab_variables.md)

## Examples

``` r
sisab_years()
#>  [1] 2007 2008 2009 2010 2011 2012 2013 2014 2015 2016 2017 2018 2019 2020 2021
#> [16] 2022 2023 2024 2025 2026
sisab_years(type = "aps")
#> [1] 2021 2022 2023 2024 2025 2026
```
