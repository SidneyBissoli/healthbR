# List PNS SIDRA tables

Returns every PNS table published on SIDRA (2,222), with the name,
subject, editions and territorial levels IBGE gives for it. The catalog
is built from IBGE's aggregates API by `data-raw/pns-sidra-catalog.R`.

## Usage

``` r
pns_sidra_tables(theme = NULL, year = NULL)
```

## Arguments

- theme:

  Character. Filter by IBGE subject, e.g. "Doencas cronicas" (case and
  accents ignored). NULL returns all. See
  `unique(pns_sidra_tables()$theme)`.

- year:

  Numeric. Filter tables that contain data for this year. NULL returns
  tables for all years.

## Value

A tibble with columns: `table_code`, `table_name`, `theme` (IBGE's
subject), `years` (list of editions) and `territorial_levels` (list of
SIDRA level codes: "1" Brazil, "2" region, "3" state, "6" municipality –
in the PNS, the state capitals only – and "22" the capitals together).

## Examples

``` r
# list all tables
pns_sidra_tables()
#> # A tibble: 2,222 × 5
#>    table_code table_name                          theme years territorial_levels
#>    <chr>      <chr>                               <chr> <lis> <list>            
#>  1 1102       Domicílios, por situação do domicí… Cara… <chr> <chr [6]>         
#>  2 4087       Pessoas que tiveram atendimento de… Uso … <chr> <chr [6]>         
#>  3 4088       Pessoas que tiveram atendimento de… Uso … <chr> <chr [6]>         
#>  4 4089       Pessoas que tiveram atendimento de… Uso … <chr> <chr [6]>         
#>  5 4090       Pessoas que tiveram atendimento de… Uso … <chr> <chr [6]>         
#>  6 4162       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#>  7 4163       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#>  8 4165       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#>  9 4166       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#> 10 4167       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#> # ℹ 2,212 more rows

# filter by theme
pns_sidra_tables(theme = "Doencas cronicas")
#> # A tibble: 487 × 5
#>    table_code table_name                          theme years territorial_levels
#>    <chr>      <chr>                               <chr> <lis> <list>            
#>  1 4407       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [1]>         
#>  2 4409       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#>  3 4410       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#>  4 4411       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#>  5 4413       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#>  6 4414       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#>  7 4415       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#>  8 4416       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#>  9 4417       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#> 10 4418       Pessoas de 18 anos ou mais de idad… Doen… <chr> <chr [6]>         
#> # ℹ 477 more rows

# tables with 2013 data
pns_sidra_tables(year = 2013)
#> # A tibble: 1,414 × 5
#>    table_code table_name                          theme years territorial_levels
#>    <chr>      <chr>                               <chr> <lis> <list>            
#>  1 1102       Domicílios, por situação do domicí… Cara… <chr> <chr [6]>         
#>  2 4087       Pessoas que tiveram atendimento de… Uso … <chr> <chr [6]>         
#>  3 4088       Pessoas que tiveram atendimento de… Uso … <chr> <chr [6]>         
#>  4 4089       Pessoas que tiveram atendimento de… Uso … <chr> <chr [6]>         
#>  5 4090       Pessoas que tiveram atendimento de… Uso … <chr> <chr [6]>         
#>  6 4162       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#>  7 4163       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#>  8 4165       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#>  9 4166       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#> 10 4167       Pessoas de 18 anos ou mais de idad… Taba… <chr> <chr [6]>         
#> # ℹ 1,404 more rows
```
