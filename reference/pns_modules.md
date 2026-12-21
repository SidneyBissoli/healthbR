# List PNS survey modules

Returns the questionnaire modules of each PNS edition, as headed in
IBGE's variable dictionaries. Module letters are not stable across
editions: medical care is X in 2013 and H in 2019; violence, part of O
in 2013, is its own module V in 2019.

## Usage

``` r
pns_modules(year = NULL)
```

## Arguments

- year:

  Numeric. Year to get modules for (2013 or 2019). NULL returns modules
  for all years. Default is NULL.

## Value

A tibble with columns `module`, `name`, `name_en`, `year_2013` and
`year_2019` (whether the edition has the module).

## Examples

``` r
pns_modules()
#> # A tibble: 26 × 5
#>    module name                                       name_en year_2013 year_2019
#>    <chr>  <chr>                                      <chr>   <lgl>     <lgl>    
#>  1 A      Informações do domicílio                   Househ… TRUE      TRUE     
#>  2 B      Visitas domiciliares de equipe de Saúde d… Home v… TRUE      TRUE     
#>  3 C      Características gerais dos moradores       Genera… TRUE      TRUE     
#>  4 D      Características de educação dos moradores  Educat… TRUE      TRUE     
#>  5 E      Trabalho dos moradores                     Work    TRUE      TRUE     
#>  6 F      Rendimentos                                Income  TRUE      TRUE     
#>  7 G      Pessoas com deficiências                   Person… TRUE      TRUE     
#>  8 H      Atendimento médico                         Medica… FALSE     TRUE     
#>  9 I      Cobertura de plano de saúde                Health… TRUE      TRUE     
#> 10 J      Utilização de serviços de saúde            Health… TRUE      TRUE     
#> # ℹ 16 more rows
pns_modules(year = 2019)
#> # A tibble: 25 × 5
#>    module name                                       name_en year_2013 year_2019
#>    <chr>  <chr>                                      <chr>   <lgl>     <lgl>    
#>  1 A      Informações do domicílio                   Househ… TRUE      TRUE     
#>  2 B      Visitas domiciliares de equipe de Saúde d… Home v… TRUE      TRUE     
#>  3 C      Características gerais dos moradores       Genera… TRUE      TRUE     
#>  4 D      Características de educação dos moradores  Educat… TRUE      TRUE     
#>  5 E      Trabalho dos moradores                     Work    TRUE      TRUE     
#>  6 F      Rendimentos                                Income  TRUE      TRUE     
#>  7 G      Pessoas com deficiências                   Person… TRUE      TRUE     
#>  8 H      Atendimento médico                         Medica… FALSE     TRUE     
#>  9 I      Cobertura de plano de saúde                Health… TRUE      TRUE     
#> 10 J      Utilização de serviços de saúde            Health… TRUE      TRUE     
#> # ℹ 15 more rows
```
