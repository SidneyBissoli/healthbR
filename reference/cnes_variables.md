# List CNES Variables

Returns a tibble with the variables of a CNES file type, including
descriptions and value types.

## Usage

``` r
cnes_variables(type = "ST", search = NULL)
```

## Arguments

- type:

  Character. File type to show variables for, one of the 13 types listed
  by
  [`cnes_info()`](https://sidneybissoli.github.io/healthbR/reference/cnes_info.md).
  Default: `"ST"`.

- search:

  Character. Optional search term to filter variables by name or
  description. Case-insensitive and accent-insensitive.

## Value

A tibble with columns: variable, description, type, section.

## Details

Since November 2015 DATASUS no longer fills `ESFERA_A`, `NATUREZA`,
`RETENCAO`, `NIV_HIER` and `COD_IR`, and `TP_PREST` is always `"99"`.
Since August 2025 `ESFERA_A` holds a copy of `TPGESTAO`, not the
administrative sphere. Use `NAT_JUR` (in the files since 2012) instead.

## See also

Other cnes:
[`cnes_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/cnes_cache_status.md),
[`cnes_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/cnes_clear_cache.md),
[`cnes_data()`](https://sidneybissoli.github.io/healthbR/reference/cnes_data.md),
[`cnes_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/cnes_dictionary.md),
[`cnes_info()`](https://sidneybissoli.github.io/healthbR/reference/cnes_info.md),
[`cnes_years()`](https://sidneybissoli.github.io/healthbR/reference/cnes_years.md)

## Examples

``` r
cnes_variables()
#> # A tibble: 208 × 4
#>    variable description                                            type  section
#>    <chr>    <chr>                                                  <chr> <chr>  
#>  1 CNES     Código CNES do estabelecimento                         char… identi…
#>  2 CODUFMUN Código UF + Município (IBGE 6 dígitos)                 char… identi…
#>  3 COD_CEP  CEP do estabelecimento                                 char… identi…
#>  4 CPF_CNPJ CPF ou CNPJ do estabelecimento                         char… identi…
#>  5 PF_PJ    Pessoa Física ou Jurídica (1=PF, 3=PJ)                 char… identi…
#>  6 NIV_DEP  Nível de dependência (1=Individual, 3=Mantido)         char… identi…
#>  7 CNPJ_MAN CNPJ da mantenedora                                    char… identi…
#>  8 COD_IR   Retenção de tributos da mantenedora (preenchido até 2… char… identi…
#>  9 REGSAUDE Código da região de saúde                              char… identi…
#> 10 MICR_REG Código da microrregião de saúde                        char… identi…
#> # ℹ 198 more rows
cnes_variables(search = "tipo")
#> # A tibble: 3 × 4
#>   variable description                                             type  section
#>   <chr>    <chr>                                                   <chr> <chr>  
#> 1 TPGESTAO Tipo de gestão (M=Municipal, E=Estadual, D=Dupla, S ou… char… sus    
#> 2 TP_UNID  Tipo de unidade (hospital, UBS, clínica, etc.)          char… classi…
#> 3 TP_PREST Tipo de prestador (99=Não informado desde 2015-11)      char… classi…
cnes_variables(type = "LT")
#> # A tibble: 28 × 4
#>    variable description                                    type      section    
#>    <chr>    <chr>                                          <chr>     <chr>      
#>  1 CNES     Código CNES do estabelecimento                 character identifica…
#>  2 CODUFMUN Código UF + Município (IBGE 6 dígitos)         character identifica…
#>  3 CPF_CNPJ CPF ou CNPJ do estabelecimento                 character identifica…
#>  4 PF_PJ    Pessoa Física ou Jurídica (1=PF, 3=PJ)         character identifica…
#>  5 NIV_DEP  Nível de dependência (1=Individual, 3=Mantido) character identifica…
#>  6 CNPJ_MAN CNPJ da mantenedora                            character identifica…
#>  7 REGSAUDE Código da região de saúde                      character identifica…
#>  8 MICR_REG Código da microrregião de saúde                character identifica…
#>  9 DISTRSAN Código do distrito sanitário                   character identifica…
#> 10 DISTRADM Código do distrito administrativo              character identifica…
#> # ℹ 18 more rows
cnes_variables(type = "PF", search = "sus")
#> # A tibble: 3 × 4
#>   variable description                                     type      section    
#>   <chr>    <chr>                                           <chr>     <chr>      
#> 1 CPF_PROF CPF do profissional (codificado pelo DATASUS)   character profission…
#> 2 PROF_SUS Profissional atende pelo SUS (1=Sim, 0=Não)     character profission…
#> 3 PROFNSUS Profissional não atende pelo SUS (1=Sim, 0=Não) character profission…
```
