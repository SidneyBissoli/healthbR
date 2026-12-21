# Search PNS SIDRA tables

Searches PNS SIDRA tables by keyword in the table name (case- and
accent-insensitive). Every word of `keyword` must appear in the name.

## Usage

``` r
pns_sidra_search(keyword, year = NULL)
```

## Arguments

- keyword:

  Character. Search term (minimum 2 characters).

- year:

  Numeric. Filter tables containing data for this year. NULL returns
  all.

## Value

A tibble with matching tables (same structure as pns_sidra_tables()).

## Examples

``` r
pns_sidra_search("diabetes")
#> ℹ Found 143 table(s) matching 'diabetes'
#> # A tibble: 143 × 5
#>    table_code table_name                          theme years territorial_levels
#>    <chr>      <chr>                               <chr> <lis> <list>            
#>  1 4463       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#>  2 4468       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#>  3 4479       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#>  4 4487       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#>  5 4488       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#>  6 4489       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#>  7 4490       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#>  8 4491       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#>  9 4492       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#> 10 4493       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#> # ℹ 133 more rows
pns_sidra_search("hipertensao sexo")
#> ℹ Found 18 table(s) matching 'hipertensao sexo'
#> # A tibble: 18 × 5
#>    table_code table_name                          theme years territorial_levels
#>    <chr>      <chr>                               <chr> <lis> <list>            
#>  1 4418       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#>  2 4424       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#>  3 4425       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#>  4 4434       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#>  5 4443       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#>  6 4448       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#>  7 4452       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#>  8 4461       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#>  9 4467       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#> 10 4474       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#> 11 7802       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#> 12 7808       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#> 13 7814       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#> 14 7820       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#> 15 7826       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#> 16 7934       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#> 17 7940       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
#> 18 7948       "Pessoas de 18 anos ou mais de ida… Doen… <chr> <chr [6]>         
pns_sidra_search("fumantes")
#> ℹ Found 92 table(s) matching 'fumantes'
#> # A tibble: 92 × 5
#>    table_code table_name                          theme years territorial_levels
#>    <chr>      <chr>                               <chr> <lis> <list>            
#>  1 4165       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#>  2 4166       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#>  3 4167       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#>  4 4168       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#>  5 4171       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#>  6 4172       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#>  7 4173       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#>  8 4174       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#>  9 4175       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#> 10 4176       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#> # ℹ 82 more rows
```
