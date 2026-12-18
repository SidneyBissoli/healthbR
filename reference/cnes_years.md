# List Available CNES Years

Returns an integer vector with years for which health facility registry
data are available from DATASUS FTP.

## Usage

``` r
cnes_years(status = "final")
```

## Arguments

- status:

  Character. Filter by data status. One of:

  - `"final"`: Definitive data (default), which is every year.

  - `"preliminary"`: No year. DATASUS publishes each CNES month once,
    usually 1 to 4 months later, and has no preliminary files.

  - `"all"`: The same as `"final"`.

## Value

An integer vector of available years.

## Details

The series starts in August 2005 for most file types, in October 2005
for beds and in 2007 for teams, accreditations, contractual rules,
incentives, teaching and philanthropic facilities and targets. The
current year only has the months already published.

## See also

Other cnes:
[`cnes_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/cnes_cache_status.md),
[`cnes_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/cnes_clear_cache.md),
[`cnes_data()`](https://sidneybissoli.github.io/healthbR/reference/cnes_data.md),
[`cnes_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/cnes_dictionary.md),
[`cnes_info()`](https://sidneybissoli.github.io/healthbR/reference/cnes_info.md),
[`cnes_variables()`](https://sidneybissoli.github.io/healthbR/reference/cnes_variables.md)

## Examples

``` r
cnes_years()
#>  [1] 2005 2006 2007 2008 2009 2010 2011 2012 2013 2014 2015 2016 2017 2018 2019
#> [16] 2020 2021 2022 2023 2024 2025 2026
cnes_years(status = "all")
#>  [1] 2005 2006 2007 2008 2009 2010 2011 2012 2013 2014 2015 2016 2017 2018 2019
#> [16] 2020 2021 2022 2023 2024 2025 2026
```
