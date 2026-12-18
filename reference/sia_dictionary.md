# SIA Data Dictionary

Returns a tibble with the codes and labels of the categorical variables
of a SIA file type, from the code tables DATASUS publishes for TabWin.

## Usage

``` r
sia_dictionary(variable = NULL, type = "PA")
```

## Arguments

- variable:

  Character. If provided, returns dictionary for a specific variable
  only. Default: NULL (returns all variables).

- type:

  Character. File type, one of the 14 types listed by
  [`sia_info()`](https://sidneybissoli.github.io/healthbR/reference/sia_info.md).
  Default: `"PA"`.

## Value

A tibble with columns: variable, description, code, label.

## Details

Three codes are only unique together with another column, and the
dictionary lists them joined: `PA_SUBFIN` as `PA_TPFIN` followed by
`PA_SUBFIN` (`TPFIN` and `SUBFIN` in type `"BI"`), `PA_CODOCO` as
`PA_CODOCO` followed by `PA_FLQT`, and `PA_CLASS_S` (types `"SAD"` and
`"PS"`) as `PA_SRV` followed by `PA_CLASS_S`. Procedures (SIGTAP),
diagnoses (CID-10), occupations (CBO) and municipalities are not
included. The table of indigenous ethnic groups stops at code 0264;
newer codes have no label.

## See also

Other sia:
[`sia_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/sia_cache_status.md),
[`sia_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/sia_clear_cache.md),
[`sia_data()`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md),
[`sia_info()`](https://sidneybissoli.github.io/healthbR/reference/sia_info.md),
[`sia_variables()`](https://sidneybissoli.github.io/healthbR/reference/sia_variables.md),
[`sia_years()`](https://sidneybissoli.github.io/healthbR/reference/sia_years.md)

## Examples

``` r
sia_dictionary()
#> # A tibble: 632 × 4
#>    variable  description                                             code  label
#>    <chr>     <chr>                                                   <chr> <chr>
#>  1 PA_CONDIC Tipo de gestão em que o estado ou município está habil… MN    Muni…
#>  2 PA_CONDIC Tipo de gestão em que o estado ou município está habil… EP    Esta…
#>  3 PA_CONDIC Tipo de gestão em que o estado ou município está habil… EC    Esta…
#>  4 PA_CONDIC Tipo de gestão em que o estado ou município está habil… PA    Muni…
#>  5 PA_CONDIC Tipo de gestão em que o estado ou município está habil… PB    Muni…
#>  6 PA_CONDIC Tipo de gestão em que o estado ou município está habil… PG    Pact…
#>  7 PA_CONDIC Tipo de gestão em que o estado ou município está habil… MP    Muni…
#>  8 PA_TPUPS  Tipo de estabelecimento                                 74    ACAD…
#>  9 PA_TPUPS  Tipo de estabelecimento                                 81    CENT…
#> 10 PA_TPUPS  Tipo de estabelecimento                                 76    CENT…
#> # ℹ 622 more rows
sia_dictionary("PA_SEXO")
#> # A tibble: 3 × 4
#>   variable description      code  label      
#>   <chr>    <chr>            <chr> <chr>      
#> 1 PA_SEXO  Sexo do paciente M     Masculino  
#> 2 PA_SEXO  Sexo do paciente F     Feminino   
#> 3 PA_SEXO  Sexo do paciente 0     Não exigido
sia_dictionary("AR_FINALI", type = "AR")
#> # A tibble: 6 × 4
#>   variable  description              code  label           
#>   <chr>     <chr>                    <chr> <chr>           
#> 1 AR_FINALI Finalidade do tratamento 1     Radical         
#> 2 AR_FINALI Finalidade do tratamento 2     Adjuvante       
#> 3 AR_FINALI Finalidade do tratamento 3     Antiálgica      
#> 4 AR_FINALI Finalidade do tratamento 4     Paliativa       
#> 5 AR_FINALI Finalidade do tratamento 5     Prévia          
#> 6 AR_FINALI Finalidade do tratamento 6     Anti-hemorrágica
```
