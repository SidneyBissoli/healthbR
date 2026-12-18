# CNES Data Dictionary

Returns a tibble with the codes and labels of the categorical variables
of a CNES file type, from the code tables DATASUS publishes for TabWin.

## Usage

``` r
cnes_dictionary(variable = NULL, type = "ST")
```

## Arguments

- variable:

  Character. If provided, returns dictionary for a specific variable
  only. Default: NULL (returns all variables).

- type:

  Character. File type, one of the 13 types listed by
  [`cnes_info()`](https://sidneybissoli.github.io/healthbR/reference/cnes_info.md).
  Default: `"ST"`.

## Value

A tibble with columns: variable, description, code, label.

## Details

Two codes are only unique together with another column, and the
dictionary lists them joined: `CODEQUIP` (type `"EQ"`) as `TIPEQUIP`
followed by `CODEQUIP`, and `CLASS_SR` (type `"SR"`) as `SERV_ESP`
followed by `CLASS_SR`. The occupations (`CBO`) are not included.
DATASUS adds codes to the files before it adds them to the tables, so
recent files may have codes without a label.

## See also

Other cnes:
[`cnes_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/cnes_cache_status.md),
[`cnes_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/cnes_clear_cache.md),
[`cnes_data()`](https://sidneybissoli.github.io/healthbR/reference/cnes_data.md),
[`cnes_info()`](https://sidneybissoli.github.io/healthbR/reference/cnes_info.md),
[`cnes_variables()`](https://sidneybissoli.github.io/healthbR/reference/cnes_variables.md),
[`cnes_years()`](https://sidneybissoli.github.io/healthbR/reference/cnes_years.md)

## Examples

``` r
cnes_dictionary()
#> # A tibble: 228 × 4
#>    variable description                     code  label                         
#>    <chr>    <chr>                           <chr> <chr>                         
#>  1 TP_UNID  Tipo de unidade/estabelecimento 01    Posto de saúde                
#>  2 TP_UNID  Tipo de unidade/estabelecimento 02    Centro de saúde/unidade básica
#>  3 TP_UNID  Tipo de unidade/estabelecimento 04    Policlínica                   
#>  4 TP_UNID  Tipo de unidade/estabelecimento 05    Hospital geral                
#>  5 TP_UNID  Tipo de unidade/estabelecimento 07    Hospital especializado        
#>  6 TP_UNID  Tipo de unidade/estabelecimento 09    Pronto socorro de hospital ge…
#>  7 TP_UNID  Tipo de unidade/estabelecimento 12    Pronto socorro traumato-ortop…
#>  8 TP_UNID  Tipo de unidade/estabelecimento 15    Unidade mista                 
#>  9 TP_UNID  Tipo de unidade/estabelecimento 20    Pronto socorro geral          
#> 10 TP_UNID  Tipo de unidade/estabelecimento 21    Pronto socorro especializado  
#> # ℹ 218 more rows
cnes_dictionary("TP_UNID")
#> # A tibble: 45 × 4
#>    variable description                     code  label                         
#>    <chr>    <chr>                           <chr> <chr>                         
#>  1 TP_UNID  Tipo de unidade/estabelecimento 01    Posto de saúde                
#>  2 TP_UNID  Tipo de unidade/estabelecimento 02    Centro de saúde/unidade básica
#>  3 TP_UNID  Tipo de unidade/estabelecimento 04    Policlínica                   
#>  4 TP_UNID  Tipo de unidade/estabelecimento 05    Hospital geral                
#>  5 TP_UNID  Tipo de unidade/estabelecimento 07    Hospital especializado        
#>  6 TP_UNID  Tipo de unidade/estabelecimento 09    Pronto socorro de hospital ge…
#>  7 TP_UNID  Tipo de unidade/estabelecimento 12    Pronto socorro traumato-ortop…
#>  8 TP_UNID  Tipo de unidade/estabelecimento 15    Unidade mista                 
#>  9 TP_UNID  Tipo de unidade/estabelecimento 20    Pronto socorro geral          
#> 10 TP_UNID  Tipo de unidade/estabelecimento 21    Pronto socorro especializado  
#> # ℹ 35 more rows
cnes_dictionary("CODLEITO", type = "LT")
#> # A tibble: 70 × 4
#>    variable description            code  label                            
#>    <chr>    <chr>                  <chr> <chr>                            
#>  1 CODLEITO Especialidade do leito 01    BUCO MAXILO FACIAL               
#>  2 CODLEITO Especialidade do leito 02    CARDIOLOGIA                      
#>  3 CODLEITO Especialidade do leito 03    CIRURGIA GERAL                   
#>  4 CODLEITO Especialidade do leito 04    ENDOCRINOLOGIA                   
#>  5 CODLEITO Especialidade do leito 05    GASTROENTEROLOGIA                
#>  6 CODLEITO Especialidade do leito 06    GINECOLOGIA                      
#>  7 CODLEITO Especialidade do leito 07    CIRURGICO/DIAGNOSTICO/TERAPEUTICO
#>  8 CODLEITO Especialidade do leito 08    NEFROLOGIAUROLOGIA               
#>  9 CODLEITO Especialidade do leito 09    NEUROCIRURGIA                    
#> 10 CODLEITO Especialidade do leito 10    OBSTETRICIA CIRURGICA            
#> # ℹ 60 more rows
```
