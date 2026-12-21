# Download PNS variable dictionary

Downloads and returns IBGE's variable dictionary for the PNS microdata,
one row per variable and answer category.

## Usage

``` r
pns_dictionary(year = 2019, cache_dir = NULL, refresh = FALSE)
```

## Arguments

- year:

  Numeric. Year to get dictionary for (2013 or 2019). Default is 2019.

- cache_dir:

  Character. Directory for caching downloaded files. Default uses
  `tools::R_user_dir("healthbR", "cache")`.

- refresh:

  Logical. If TRUE, re-download even if file exists in cache. Default is
  FALSE.

## Value

A tibble with columns `year`, `module` (questionnaire module letter;
`NA` for identification, sampling and derived variables), `section`
(IBGE's heading), `variable`, `position`, `length`, `question` (number
in the questionnaire), `description`, `category` (answer code) and
`category_label`. Variables without listed answers (ages, weights) have
one row with `NA` category.

## Data source

Dictionaries are downloaded from the IBGE FTP server:
`https://ftp.ibge.gov.br/PNS/`

## Examples

``` r
if (FALSE) { # interactive()
# get dictionary for 2019
dict <- pns_dictionary(year = 2019, cache_dir = tempdir())

# get dictionary for 2013
dict_2013 <- pns_dictionary(year = 2013, cache_dir = tempdir())
}
```
