# List PNS variables

Returns the variables of the PNS microdata, one row each, from
[`pns_dictionary`](https://sidneybissoli.github.io/healthbR/reference/pns_dictionary.md).

## Usage

``` r
pns_variables(year = 2019, module = NULL, cache_dir = NULL, refresh = FALSE)
```

## Arguments

- year:

  Numeric. Year to get variables for (2013 or 2019). Default is 2019.

- module:

  Character. Filter by questionnaire module (e.g., "J", "K", "Q"); see
  [`pns_modules`](https://sidneybissoli.github.io/healthbR/reference/pns_modules.md).
  NULL returns all. Default is NULL.

- cache_dir:

  Character. Directory for caching downloaded files. Default uses
  `tools::R_user_dir("healthbR", "cache")`.

- refresh:

  Logical. If TRUE, re-download even if file exists in cache. Default is
  FALSE.

## Value

A tibble with columns `year`, `module`, `variable`, `question` and
`description`.

## Examples

``` r
if (FALSE) { # interactive()
# list all variables for 2019
pns_variables(year = 2019, cache_dir = tempdir())

# list variables for a specific module
pns_variables(year = 2019, module = "J", cache_dir = tempdir())
}
```
