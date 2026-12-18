# List SIA Variables

Returns a tibble with the columns of a SIA file type, including
descriptions and value types.

## Usage

``` r
sia_variables(type = "PA", search = NULL, year = NULL)
```

## Arguments

- type:

  Character. File type, one of the 14 types listed by
  [`sia_info()`](https://sidneybissoli.github.io/healthbR/reference/sia_info.md).
  Default: `"PA"`.

- search:

  Character. Optional search term to filter variables by name or
  description. Case-insensitive and accent-insensitive.

- year:

  Integer. A year of the files to describe. The PA files until 2007 have
  other columns: use `year = 2007` (or any year from 1994) to list them.
  If NULL (default), describes the files from 2008 on.

## Value

A tibble with columns: variable, description, type, section.

## See also

Other sia:
[`sia_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/sia_cache_status.md),
[`sia_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/sia_clear_cache.md),
[`sia_data()`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md),
[`sia_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/sia_dictionary.md),
[`sia_info()`](https://sidneybissoli.github.io/healthbR/reference/sia_info.md),
[`sia_years()`](https://sidneybissoli.github.io/healthbR/reference/sia_years.md)

## Examples

``` r
sia_variables()
#> # A tibble: 62 × 4
#>    variable  description                                           type  section
#>    <chr>     <chr>                                                 <chr> <chr>  
#>  1 PA_CODUNI Código CNES do estabelecimento                        char… estabe…
#>  2 PA_GESTAO Gestor: UF + município (IBGE 6 dígitos), ou UF0000 s… char… gestao 
#>  3 PA_CONDIC Tipo de gestão em que o estado ou município está hab… char… gestao 
#>  4 PA_UFMUN  Município do estabelecimento (IBGE 6 dígitos)         char… locali…
#>  5 PA_REGCT  Regra contratual                                      char… gestao 
#>  6 PA_INCOUT Incremento: outros                                    char… financ…
#>  7 PA_INCURG Incremento: urgência                                  char… financ…
#>  8 PA_TPUPS  Tipo de estabelecimento                               char… estabe…
#>  9 PA_TIPPRE Tipo de prestador (preenchido até 2015; depois, 00: … char… estabe…
#> 10 PA_MN_IND Estabelecimento mantido ou individual (M/I)           char… estabe…
#> # ℹ 52 more rows
sia_variables(year = 2000)
#> # A tibble: 28 × 4
#>    variable   description                                          type  section
#>    <chr>      <chr>                                                <chr> <chr>  
#>  1 PA_CONDIC  Tipo de gestão do estado ou município (falta em 13 … char… gestao 
#>  2 PA_GESTAO  Gestor: município (IBGE 6 dígitos), ou UF9999 se a … char… gestao 
#>  3 PA_CODUNI  Código do estabelecimento: do SIA até 2003-07; desd… char… estabe…
#>  4 PA_DATREF  Mês de realização do procedimento (AAAAMM)           date… tempor…
#>  5 PA_CODPRO  Código do procedimento, anterior ao SIGTAP: 3 dígit… char… proced…
#>  6 PA_DOCORIG Instrumento de registro (B=BPA, A=APAC; em 2006 mui… char… proced…
#>  7 PA_CODESP  Atividade profissional                               char… proced…
#>  8 PA_TIPPRO  Tipo de atendimento                                  char… proced…
#>  9 PA_TIPATE  Grupo de atendimento (até 1999-10, também a faixa e… char… pacien…
#> 10 PA_FXETAR  Faixa etária do paciente (desde 1999-11)             char… pacien…
#> # ℹ 18 more rows
sia_variables(search = "sexo")
#> # A tibble: 1 × 4
#>   variable description                                             type  section
#>   <chr>    <chr>                                                   <chr> <chr>  
#> 1 PA_SEXO  Sexo do paciente (M=Masculino, F=Feminino, 0=Não exigi… char… pacien…
sia_variables(type = "AQ")
#> # A tibble: 74 × 4
#>    variable   description                                          type  section
#>    <chr>      <chr>                                                <chr> <chr>  
#>  1 AP_MVM     Mês de processamento, o do arquivo (AAAAMM)          date… tempor…
#>  2 AP_CONDIC  Tipo de gestão em que o estado ou município está ha… char… gestao 
#>  3 AP_GESTAO  Gestor: UF + município (IBGE 6 dígitos), ou UF0000 … char… gestao 
#>  4 AP_CODUNI  Código CNES do estabelecimento                       char… estabe…
#>  5 AP_AUTORIZ Número da APAC                                       char… proced…
#>  6 AP_CMP     Mês do atendimento (AAAAMM)                          date… tempor…
#>  7 AP_PRIPAL  Procedimento principal da APAC (SIGTAP)              char… proced…
#>  8 AP_VL_AP   Valor total aprovado da APAC (R$)                    doub… financ…
#>  9 AP_UFMUN   Município do estabelecimento (IBGE 6 dígitos)        char… locali…
#> 10 AP_TPUPS   Tipo de estabelecimento                              char… estabe…
#> # ℹ 64 more rows
sia_variables(type = "BI", search = "valor")
#> # A tibble: 2 × 4
#>   variable description            type   section   
#>   <chr>    <chr>                  <chr>  <chr>     
#> 1 VL_APRES Valor apresentado (R$) double financeiro
#> 2 VL_APROV Valor aprovado (R$)    double financeiro
```
