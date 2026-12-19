# List Available SINAN Years

Returns an integer vector with the years for which microdata of a
notifiable disease are available from DATASUS FTP.

## Usage

``` r
sinan_years(status = "final", disease = "DENG")
```

## Arguments

- status:

  Character. Filter by data status. One of:

  - `"final"`: Definitive data only (default).

  - `"preliminary"`: Preliminary data only.

  - `"all"`: All available data (definitive + preliminary).

- disease:

  Character. Disease code. Default: `"DENG"` (dengue). See
  [`sinan_diseases()`](https://sidneybissoli.github.io/healthbR/reference/sinan_diseases.md).

## Value

An integer vector of available years.

## Details

Each disease closes its years on its own schedule: in December 2026
dengue was final up to 2025 and tuberculosis up to 2019. Some diseases
(AIDS, HIV, viral hepatitis, syphilis and others) have only preliminary
files, so their final years are an empty vector.

## See also

Other sinan:
[`sinan_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/sinan_cache_status.md),
[`sinan_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/sinan_clear_cache.md),
[`sinan_data()`](https://sidneybissoli.github.io/healthbR/reference/sinan_data.md),
[`sinan_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/sinan_dictionary.md),
[`sinan_diseases()`](https://sidneybissoli.github.io/healthbR/reference/sinan_diseases.md),
[`sinan_info()`](https://sidneybissoli.github.io/healthbR/reference/sinan_info.md),
[`sinan_variables()`](https://sidneybissoli.github.io/healthbR/reference/sinan_variables.md)

## Examples

``` r
sinan_years()
#>  [1] 2000 2001 2002 2003 2004 2005 2006 2007 2008 2009 2010 2011 2012 2013 2014
#> [16] 2015 2016 2017 2018 2019 2020 2021 2022 2023 2024 2025
sinan_years(status = "all")
#>  [1] 2000 2001 2002 2003 2004 2005 2006 2007 2008 2009 2010 2011 2012 2013 2014
#> [16] 2015 2016 2017 2018 2019 2020 2021 2022 2023 2024 2025 2026
sinan_years(status = "preliminary", disease = "TUBE")
#> [1] 2020 2021 2022 2023 2024 2025 2026
```
