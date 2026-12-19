# List Available SINAN Diseases

Returns a tibble with all notifiable diseases (agravos) available in
SINAN, including codes, names, descriptions and the years of each one.

## Usage

``` r
sinan_diseases(search = NULL)
```

## Arguments

- search:

  Character. Optional search term to filter diseases by code, name, or
  description. Case-insensitive and accent-insensitive.

## Value

A tibble with columns: code, name, description, final and preliminary
(the years with definitive and with preliminary files, such as
`"2007-2022"`; empty when there are none).

## See also

Other sinan:
[`sinan_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/sinan_cache_status.md),
[`sinan_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/sinan_clear_cache.md),
[`sinan_data()`](https://sidneybissoli.github.io/healthbR/reference/sinan_data.md),
[`sinan_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/sinan_dictionary.md),
[`sinan_info()`](https://sidneybissoli.github.io/healthbR/reference/sinan_info.md),
[`sinan_variables()`](https://sidneybissoli.github.io/healthbR/reference/sinan_variables.md),
[`sinan_years()`](https://sidneybissoli.github.io/healthbR/reference/sinan_years.md)

## Examples

``` r
sinan_diseases()
#> # A tibble: 57 × 5
#>    code  name                    description                   final preliminary
#>    <chr> <chr>                   <chr>                         <chr> <chr>      
#>  1 ACBI  Acidente Biologico      Acidente de trabalho com exp… "200… 2023-2026  
#>  2 ACGR  Acidente Grave          Acidente de trabalho (grave,… "200… 2023-2026  
#>  3 AIDA  Aids Adulto             Aids em adultos (13 anos ou … ""    2007-2024  
#>  4 AIDC  Aids Crianca            Aids em crianças (menores de… ""    2007-2024  
#>  5 ANIM  Animais Peconhentos     Acidentes por animais peçonh… "200… 2023-2026  
#>  6 ANTR  Atendimento Antirrabico Atendimento antirrábico huma… "200… 2025-2026  
#>  7 BOTU  Botulismo               Botulismo                     "200… 2026       
#>  8 CANC  Cancer Trabalho         Câncer relacionado ao trabal… "200… 2023-2026  
#>  9 CHAG  Chagas                  Doença de Chagas aguda        "200… 2023-2025  
#> 10 CHIK  Chikungunya             Febre de chikungunya          "201… 2026       
#> # ℹ 47 more rows
sinan_diseases(search = "dengue")
#> # A tibble: 1 × 5
#>   code  name   description final     preliminary
#>   <chr> <chr>  <chr>       <chr>     <chr>      
#> 1 DENG  Dengue Dengue      2000-2025 2026       
sinan_diseases(search = "sifilis")
#> # A tibble: 3 × 5
#>   code  name                description         final preliminary
#>   <chr> <chr>               <chr>               <chr> <chr>      
#> 1 SIFA  Sifilis Adquirida   Sífilis adquirida   ""    2010-2025  
#> 2 SIFC  Sifilis Congenita   Sífilis congênita   ""    2007-2025  
#> 3 SIFG  Sifilis Gestacional Sífilis em gestante ""    2007-2025  
```
