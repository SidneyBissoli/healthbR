# List SINAN Variables

Returns a tibble with the variables in the SINAN files of a disease,
including descriptions and value types.

## Usage

``` r
sinan_variables(disease = "DENG", search = NULL)
```

## Arguments

- disease:

  Character. Disease code. Default: `"DENG"` (dengue). See
  [`sinan_diseases()`](https://sidneybissoli.github.io/healthbR/reference/sinan_diseases.md).

- search:

  Character. Optional search term to filter variables by name or
  description. Case-insensitive and accent-insensitive.

## Value

A tibble with columns: variable, description, type, section.

## Details

Each disease has its own investigation form, so most variables are
specific to it. The list covers every year published for the disease:
files up to 2006 have other names for several columns (see
[`sinan_data()`](https://sidneybissoli.github.io/healthbR/reference/sinan_data.md)).
Descriptions come from the data dictionaries and the TabWin package of
the Ministry of Health. The columns that neither describes say so
(search for "sem descricao").

## See also

Other sinan:
[`sinan_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/sinan_cache_status.md),
[`sinan_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/sinan_clear_cache.md),
[`sinan_data()`](https://sidneybissoli.github.io/healthbR/reference/sinan_data.md),
[`sinan_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/sinan_dictionary.md),
[`sinan_diseases()`](https://sidneybissoli.github.io/healthbR/reference/sinan_diseases.md),
[`sinan_info()`](https://sidneybissoli.github.io/healthbR/reference/sinan_info.md),
[`sinan_years()`](https://sidneybissoli.github.io/healthbR/reference/sinan_years.md)

## Examples

``` r
sinan_variables()
#> # A tibble: 195 × 4
#>    variable   description                                          type  section
#>    <chr>      <chr>                                                <chr> <chr>  
#>  1 DT_NOTIFIC Data da notificação                                  date  notifi…
#>  2 DT_SIN_PRI Data dos primeiros sintomas                          date  notifi…
#>  3 ID_AGRAVO  Código do agravo (CID-10)                            char… notifi…
#>  4 ID_MUNICIP Município de notificação (IBGE 6 dígitos)            char… notifi…
#>  5 ID_REGIONA Regional de saúde de notificação                     char… notifi…
#>  6 ID_UNIDADE Unidade de saúde notificadora (CNES)                 char… notifi…
#>  7 NU_ANO     Ano da notificação                                   inte… notifi…
#>  8 SEM_NOT    Semana epidemiológica da notificação (AAAASS)        char… notifi…
#>  9 SEM_PRI    Semana epidemiológica dos primeiros sintomas (AAAAS… char… notifi…
#> 10 SG_UF_NOT  UF de notificação (código IBGE)                      char… notifi…
#> # ℹ 185 more rows
sinan_variables(search = "sexo")
#> # A tibble: 1 × 4
#>   variable description             type      section 
#>   <chr>    <chr>                   <chr>     <chr>   
#> 1 CS_SEXO  Sexo (M, F, I=Ignorado) character paciente
sinan_variables(disease = "TUBE", search = "tratamento")
#> # A tibble: 3 × 4
#>   variable   description                                      type      section 
#>   <chr>      <chr>                                            <chr>     <chr>   
#> 1 DT_INIC_TR Data de início do tratamento atual               date      investi…
#> 2 TRATAMENTO Tipo de Entrada                                  character investi…
#> 3 TRATSUP_AT Tratamento Diretamente Observado (TDO) realizado character investi…
```
