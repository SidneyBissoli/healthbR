# SIA Module Information

Displays information about the Outpatient Information System (SIA),
including data sources, available years, file types, and usage guidance.

## Usage

``` r
sia_info()
```

## Value

A list with module information (invisibly).

## See also

Other sia:
[`sia_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/sia_cache_status.md),
[`sia_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/sia_clear_cache.md),
[`sia_data()`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md),
[`sia_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/sia_dictionary.md),
[`sia_variables()`](https://sidneybissoli.github.io/healthbR/reference/sia_variables.md),
[`sia_years()`](https://sidneybissoli.github.io/healthbR/reference/sia_years.md)

## Examples

``` r
sia_info()
#> 
#> ── SIA — Sistema de Informações Ambulatoriais ──────────────────────────────────
#> 
#> Fonte: Ministério da Saúde / DATASUS
#> Acesso: FTP DATASUS
#> Documento base: Boletim de Produção Ambulatorial (BPA), APAC e RAAS
#> Granularidade: Mensal (um arquivo por tipo/UF/mês)
#> 
#> ── Dados disponíveis ──
#> 
#> • `sia_data()`: Microdados de produção ambulatorial
#>   Anos definitivos: 1994–2024
#>   (de julho de 1994 a 2007, só PA e com outras colunas)
#>   Anos preliminares: 2025 and 2026
#> • `sia_variables()`: Lista de variáveis disponíveis
#> • `sia_dictionary()`: Dicionário completo com categorias
#> 
#> ── Tipos de arquivo ──
#> 
#> PA Produção Ambulatorial — toda a produção (BPA, APAC e RAAS), por procedimento
#> BI BPA Individualizado — BPA-I, um registro por paciente e procedimento
#> AD APAC Laudos Diversos — APAC sem tipo próprio de arquivo
#> AM APAC Medicamentos — medicamentos do componente especializado
#> AN APAC Nefrologia — diálise até outubro de 2014 (depois, ATD)
#> AQ APAC Quimioterapia — quimioterapia
#> AR APAC Radioterapia — radioterapia
#> AB APAC Cirurgia Bariátrica — cirurgia e acompanhamento, até julho de 2025
#> (depois, ABO)
#> ABO APAC Pós-Cirurgia Bariátrica — acompanhamento, desde janeiro de 2014; até
#> julho de 2025, AB é mais completo
#> ACF APAC Confecção de Fístula — fístula arteriovenosa, desde agosto de 2014
#> ATD APAC Tratamento Dialítico — diálise, desde agosto de 2014
#> AMP APAC Acompanhamento Multiprofissional — doença renal crônica, desde março
#> de 2016
#> SAD RAAS Atenção Domiciliar — de abril de 2012 a outubro de 2018
#> PS RAAS Psicossocial — CAPS, desde novembro de 2012
#> 
#> ── Variáveis-chave (PA, desde 2008) ──
#> 
#> PA_PROC_ID Procedimento (código SIGTAP)
#> PA_CIDPRI Diagnóstico principal (CID-10)
#> PA_SEXO Sexo (M=Masc, F=Fem)
#> PA_IDADE Idade do paciente
#> PA_VALAPR Valor aprovado (R$)
#> 
#> ℹ Dados mensais: use `month` em `sia_data()` para selecionar meses.
#> ℹ Use `type` em `sia_data()` para selecionar o tipo (padrão: PA).
```
