# SINAN Data Dictionary

Returns a tibble with the codes and labels of the categorical variables
of a disease, from the code tables DATASUS publishes for TabWin.

## Usage

``` r
sinan_dictionary(variable = NULL, disease = "DENG")
```

## Arguments

- variable:

  Character. If provided, returns dictionary for a specific variable
  only. Default: NULL (returns all variables).

- disease:

  Character. Disease code. Default: `"DENG"` (dengue). See
  [`sinan_diseases()`](https://sidneybissoli.github.io/healthbR/reference/sinan_diseases.md).

## Value

A tibble with columns: variable, description, code, label.

## Details

The same code means different things in different diseases. `CLASSI_FIN`
`"2"` is a discarded case in most of them, but a case confirmed by
clinical and epidemiological criteria in viral hepatitis; in dengue and
chikungunya, discarded cases are `"5"`. Always pass the disease of the
data being read.

The tables describe the forms in use since 2007. In dengue, confirmed
cases are `CLASSI_FIN` 10 to 12 since 2014. Until 2013 they are 1 to 4,
and some files also have a few 10 to 12, so select both sets. `CRITERIO`
`"3"` meant clinical criterion until 2010. In `NU_IDADE_N` the first
digit is the unit and the other three the amount: `"4025"` is 25 years.

## See also

Other sinan:
[`sinan_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/sinan_cache_status.md),
[`sinan_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/sinan_clear_cache.md),
[`sinan_data()`](https://sidneybissoli.github.io/healthbR/reference/sinan_data.md),
[`sinan_diseases()`](https://sidneybissoli.github.io/healthbR/reference/sinan_diseases.md),
[`sinan_info()`](https://sidneybissoli.github.io/healthbR/reference/sinan_info.md),
[`sinan_variables()`](https://sidneybissoli.github.io/healthbR/reference/sinan_variables.md),
[`sinan_years()`](https://sidneybissoli.github.io/healthbR/reference/sinan_years.md)

## Examples

``` r
sinan_dictionary("CLASSI_FIN")
#> # A tibble: 16 × 4
#>    variable   description                 code  label                       
#>    <chr>      <chr>                       <chr> <chr>                       
#>  1 CLASSI_FIN Classificação final do caso 01    Dengue Clássico             
#>  2 CLASSI_FIN Classificação final do caso 02    Dengue com complicações     
#>  3 CLASSI_FIN Classificação final do caso 03    Febre Hemorrágica do Dengue 
#>  4 CLASSI_FIN Classificação final do caso 04    Síndrome do Choque do Dengue
#>  5 CLASSI_FIN Classificação final do caso 05    Descartado                  
#>  6 CLASSI_FIN Classificação final do caso 08    Inconclusivo                
#>  7 CLASSI_FIN Classificação final do caso 1     Dengue Clássico             
#>  8 CLASSI_FIN Classificação final do caso 10    Dengue                      
#>  9 CLASSI_FIN Classificação final do caso 11    Dengue com sinais de alarme 
#> 10 CLASSI_FIN Classificação final do caso 12    Dengue grave                
#> 11 CLASSI_FIN Classificação final do caso 2     Dengue com complicações     
#> 12 CLASSI_FIN Classificação final do caso 3     Febre Hemorrágica do Dengue 
#> 13 CLASSI_FIN Classificação final do caso 4     Síndrome do Choque do Dengue
#> 14 CLASSI_FIN Classificação final do caso 5     Descartado                  
#> 15 CLASSI_FIN Classificação final do caso 8     Inconclusivo                
#> 16 CLASSI_FIN Classificação final do caso 99    Ignorado                    
sinan_dictionary("CLASSI_FIN", disease = "HEPA")
#> # A tibble: 6 × 4
#>   variable   description                 code  label                            
#>   <chr>      <chr>                       <chr> <chr>                            
#> 1 CLASSI_FIN Classificação final do caso 1     Confirmação laboratorial         
#> 2 CLASSI_FIN Classificação final do caso 2     Confirmação clínico-epidemiológi…
#> 3 CLASSI_FIN Classificação final do caso 3     Descartado                       
#> 4 CLASSI_FIN Classificação final do caso 4     Cicatriz sorológica              
#> 5 CLASSI_FIN Classificação final do caso 8     Inconclusivo                     
#> 6 CLASSI_FIN Classificação final do caso 9     Ignorado                         
sinan_dictionary(disease = "TUBE")
#> # A tibble: 334 × 4
#>    variable   description                                code  label   
#>    <chr>      <chr>                                      <chr> <chr>   
#>  1 AGRAVAIDS  Aids                                       1     Sim     
#>  2 AGRAVAIDS  Aids                                       2     Não     
#>  3 AGRAVAIDS  Aids                                       9     Ignorado
#>  4 AGRAVALCOO Doenças e agravos associados Alcoolismo    1     Sim     
#>  5 AGRAVALCOO Doenças e agravos associados Alcoolismo    2     Não     
#>  6 AGRAVALCOO Doenças e agravos associados Alcoolismo    9     Ignorado
#>  7 AGRAVDIABE Doenças e agravos associados Diabetes      1     Sim     
#>  8 AGRAVDIABE Doenças e agravos associados Diabetes      2     Não     
#>  9 AGRAVDIABE Doenças e agravos associados Diabetes      9     Ignorado
#> 10 AGRAVDOENC Doenças e agravos associados Doença Mental 1     Sim     
#> # ℹ 324 more rows
```
