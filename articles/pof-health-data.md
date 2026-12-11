# Analyzing Health Data from POF with healthbR

## Overview

The **POF (Pesquisa de Orçamentos Familiares)** is a household budget
survey conducted by IBGE that investigates household expenditures,
living conditions, and nutritional profiles of the Brazilian population.
It is conducted in partnership with the Ministry of Health.

The `healthbR` package provides access to POF microdata with a focus on
**health-related data**:

| Module | Description | Available editions |
|----|----|----|
| **Food Security (EBIA)** | Brazilian Food Insecurity Scale | 2017-2018 |
| **Food Consumption** | Detailed personal food intake | 2008-2009, 2017-2018 |
| **Anthropometry** | Weight, height, BMI | 2002-2003, 2008-2009 |
| **Health Expenses** | Medications, insurance, consultations | All editions |

## Getting started

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`healthbR`](https://github.com/SidneyBissoli/healthbR)`)`\
[`library`](https://rdrr.io/r/base/library.html)`(`[`dplyr`](https://dplyr.tidyverse.org)`)`

### Check available editions

\
[`pof_years`](https://sidneybissoli.github.io/healthbR/reference/pof_years.md)`(``)`\
`#> [1] "2002-2003" "2008-2009" "2017-2018" "2024-2025"`

### Survey information

Use
[`pof_info()`](https://sidneybissoli.github.io/healthbR/reference/pof_info.md)
to see which health modules are available for each edition:

\
[`pof_info`](https://sidneybissoli.github.io/healthbR/reference/pof_info.md)`(``"2017-2018"``)`

### List available registers

Each POF edition contains multiple data registers. Use
[`pof_registers()`](https://sidneybissoli.github.io/healthbR/reference/pof_registers.md)
to see them:

\
`# all registers`\
[`pof_registers`](https://sidneybissoli.github.io/healthbR/reference/pof_registers.md)`(``"2017-2018"``)`\
\
`# only health-related registers`\
[`pof_registers`](https://sidneybissoli.github.io/healthbR/reference/pof_registers.md)`(``"2017-2018"``, health_only ``=`` ``TRUE``)`

### Explore variables

Before downloading data, you can browse available variables:

\
`# list all variables in the domicilio register`\
[`pof_variables`](https://sidneybissoli.github.io/healthbR/reference/pof_variables.md)`(``"2017-2018"``, ``"domicilio"``)`\
\
`# search for food security variables`\
[`pof_variables`](https://sidneybissoli.github.io/healthbR/reference/pof_variables.md)`(``"2017-2018"``, search ``=`` ``"ebia"``)`\
\
`# search for weight-related variables`\
[`pof_variables`](https://sidneybissoli.github.io/healthbR/reference/pof_variables.md)`(``"2017-2018"``, ``"morador"``, search ``=`` ``"peso"``)`

## Food Security Analysis (EBIA)

The **EBIA (Escala Brasileira de Insegurança Alimentar)** is available
in the 2017-2018 edition through the `domicilio` register. The variable
`V6199` contains the food security classification.

### Download domicilio data

\
`domicilio`` ``<-`` `[`pof_data`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md)`(``"2017-2018"``, ``"domicilio"``)`

### EBIA classification

The EBIA classifies households into four levels:

| Code | Classification           |
|------|--------------------------|
| 1    | Food security            |
| 2    | Mild food insecurity     |
| 3    | Moderate food insecurity |
| 4    | Severe food insecurity   |

### Create EBIA categories

\
`domicilio`` ``<-`` ``domicilio`` ``|>`\
`  `[`mutate`](https://dplyr.tidyverse.org/reference/mutate.html)`(`\
`    ebia ``=`` `[`factor`](https://rdrr.io/r/base/factor.html)`(`\
`      ``V6199``,`\
`      levels ``=`` ``1``:``4``,`\
`      labels ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(`\
`        ``"Food security"``,`\
`        ``"Mild insecurity"``,`\
`        ``"Moderate insecurity"``,`\
`        ``"Severe insecurity"`\
`      ``)`\
`    ``)`\
`  ``)`\
\
`# frequency table`\
`domicilio`` ``|>`\
`  `[`count`](https://dplyr.tidyverse.org/reference/count.html)`(``ebia``)`` ``|>`\
`  `[`mutate`](https://dplyr.tidyverse.org/reference/mutate.html)`(``pct ``=`` ``n`` ``/`` `[`sum`](https://rdrr.io/r/base/sum.html)`(``n``)`` ``*`` ``100``)`

### Weighted estimates with survey design

For proper population estimates, use the survey design:

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`srvyr`](http://gdfe.co/srvyr/)`)`\
\
`domicilio_svy`` ``<-`` `[`pof_data`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md)`(``"2017-2018"``, ``"domicilio"``, as_survey ``=`` ``TRUE``)`\
\
`# add EBIA categories`\
`domicilio_svy`` ``<-`` ``domicilio_svy`` ``|>`\
`  `[`mutate`](https://dplyr.tidyverse.org/reference/mutate.html)`(`\
`    ebia ``=`` `[`factor`](https://rdrr.io/r/base/factor.html)`(`\
`      ``V6199``,`\
`      levels ``=`` ``1``:``4``,`\
`      labels ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(`\
`        ``"Food security"``,`\
`        ``"Mild insecurity"``,`\
`        ``"Moderate insecurity"``,`\
`        ``"Severe insecurity"`\
`      ``)`\
`    ``)`\
`  ``)`\
\
`# weighted prevalence`\
`domicilio_svy`` ``|>`\
`  `[`group_by`](https://dplyr.tidyverse.org/reference/group_by.html)`(``ebia``)`` ``|>`\
`  `[`summarize`](https://dplyr.tidyverse.org/reference/summarise.html)`(`\
`    prevalence ``=`` `[`survey_mean`](http://gdfe.co/srvyr/reference/survey_mean.md)`(``na.rm ``=`` ``TRUE``, vartype ``=`` ``"ci"``)``,`\
`    n ``=`` `[`unweighted`](http://gdfe.co/srvyr/reference/unweighted.md)`(`[`n`](https://dplyr.tidyverse.org/reference/context.html)`(``)``)`\
`  ``)`

### EBIA by region (UF)

\
`# food insecurity by state`\
`domicilio_svy`` ``|>`\
`  `[`group_by`](https://dplyr.tidyverse.org/reference/group_by.html)`(``UF``, ``ebia``)`` ``|>`\
`  `[`summarize`](https://dplyr.tidyverse.org/reference/summarise.html)`(`\
`    prevalence ``=`` `[`survey_mean`](http://gdfe.co/srvyr/reference/survey_mean.md)`(``na.rm ``=`` ``TRUE``, vartype ``=`` ``"ci"``)``,`\
`    n ``=`` `[`unweighted`](http://gdfe.co/srvyr/reference/unweighted.md)`(`[`n`](https://dplyr.tidyverse.org/reference/context.html)`(``)``)`\
`  ``)`` ``|>`\
`  `[`filter`](https://dplyr.tidyverse.org/reference/filter.html)`(``ebia`` ``==`` ``"Severe insecurity"``)`` ``|>`\
`  `[`arrange`](https://dplyr.tidyverse.org/reference/arrange.html)`(`[`desc`](https://dplyr.tidyverse.org/reference/desc.html)`(``prevalence``)``)`

## Food Consumption Analysis

The `consumo_alimentar` register contains detailed personal food intake
data from a subsample. This data is available for the 2008-2009 and
2017-2018 editions.

### Download food consumption data

\
`consumo`` ``<-`` `[`pof_data`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md)`(``"2017-2018"``, ``"consumo_alimentar"``)`

### Key variables

| Variable       | Description      |
|----------------|------------------|
| `V9001`        | Food item code   |
| `V9005`        | Amount consumed  |
| `V9007`        | Unit of measure  |
| `ENERGIA_KCAL` | Energy (kcal)    |
| `PROTEINA`     | Protein (g)      |
| `CARBOIDRATO`  | Carbohydrate (g) |
| `LIPIDIO`      | Total lipids (g) |

### Average caloric intake

\
`# total daily caloric intake per person`\
`consumo`` ``|>`\
`  `[`group_by`](https://dplyr.tidyverse.org/reference/group_by.html)`(``COD_UPA``, ``NUM_DOM``, ``NUM_UC``, ``COD_INFORMANTE``)`` ``|>`\
`  `[`summarize`](https://dplyr.tidyverse.org/reference/summarise.html)`(`\
`    total_kcal ``=`` `[`sum`](https://rdrr.io/r/base/sum.html)`(``ENERGIA_KCAL``, na.rm ``=`` ``TRUE``)``,`\
`    total_protein ``=`` `[`sum`](https://rdrr.io/r/base/sum.html)`(``PROTEINA``, na.rm ``=`` ``TRUE``)``,`\
`    total_carb ``=`` `[`sum`](https://rdrr.io/r/base/sum.html)`(``CARBOIDRATO``, na.rm ``=`` ``TRUE``)``,`\
`    total_fat ``=`` `[`sum`](https://rdrr.io/r/base/sum.html)`(``LIPIDIO``, na.rm ``=`` ``TRUE``)``,`\
`    .groups ``=`` ``"drop"`\
`  ``)`` ``|>`\
`  `[`summarize`](https://dplyr.tidyverse.org/reference/summarise.html)`(`\
`    mean_kcal ``=`` `[`mean`](https://rdrr.io/r/base/mean.html)`(``total_kcal``, na.rm ``=`` ``TRUE``)``,`\
`    mean_protein ``=`` `[`mean`](https://rdrr.io/r/base/mean.html)`(``total_protein``, na.rm ``=`` ``TRUE``)``,`\
`    mean_carb ``=`` `[`mean`](https://rdrr.io/r/base/mean.html)`(``total_carb``, na.rm ``=`` ``TRUE``)``,`\
`    mean_fat ``=`` `[`mean`](https://rdrr.io/r/base/mean.html)`(``total_fat``, na.rm ``=`` ``TRUE``)`\
`  ``)`

## Health Expenses

The `despesa_individual` register contains individual expenses,
including health-related spending such as medications, health insurance,
and medical consultations.

In 2017-2018, the `restricao_saude` register records the health products
and services the family went without, and why.

### Download expense data

\
`despesas`` ``<-`` `[`pof_data`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md)`(``"2017-2018"``, ``"despesa_individual"``)`

### Filter health expenses

Health-related expenses can be identified by product group codes:

\
`# explore expense categories`\
`despesas`` ``|>`\
`  `[`count`](https://dplyr.tidyverse.org/reference/count.html)`(``QUADRO``)`` ``|>`\
`  `[`arrange`](https://dplyr.tidyverse.org/reference/arrange.html)`(`[`desc`](https://dplyr.tidyverse.org/reference/desc.html)`(``n``)``)`

### Health spending in 2024-2025

The first release of the 2024-2025 edition (November 2026) covers
expenses and income. EBIA and personal food consumption are not in it
yet.

IBGE estimates the variance of this edition with 200 bootstrap replicate
weights. With `as_survey = TRUE`,
[`pof_data()`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md)
builds that design:

\
`morador_svy`` ``<-`` `[`pof_data`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md)`(``"2024-2025"``, ``"morador"``, as_survey ``=`` ``TRUE``)`\
\
`# one record per consumption unit: V010106 == 1 is the reference person`\
`morador_svy`` ``|>`\
`  `[`filter`](https://dplyr.tidyverse.org/reference/filter.html)`(``V010106`` ``==`` ``1``)`` ``|>`\
`  `[`summarize`](https://dplyr.tidyverse.org/reference/summarise.html)`(``income ``=`` `[`survey_mean`](http://gdfe.co/srvyr/reference/survey_mean.md)`(``RENDA_TOTAL``)``)`\
`#> # A tibble: 1 x 2`\
`#>   income income_se`\
`#>    <dbl>     <dbl>`\
`#> 1  9240.      137.`

Expense registers have one record per purchase. To estimate the mean
spending per family, sum the expenses by consumption unit and keep the
units without any expense, which count as zero. IBGE publishes the
product codes of each expense group in `Tradutor_Despesa_Geral.xls`:

\
`zip_file`` ``<-`` `[`tempfile`](https://rdrr.io/r/base/tempfile.html)`(``fileext ``=`` ``".zip"``)`\
[`download.file`](https://rdrr.io/r/utils/download.file.html)`(`\
`  ``"https://ftp.ibge.gov.br/Orcamentos_Familiares/Pesquisa_de_Orcamentos_Familiares_2024_2025/Microdados/Tradutores_das_Tabelas.zip"``,`\
`  ``zip_file``,`\
`  mode ``=`` ``"wb"`\
`)`\
`health_codes`` ``<-`` `[`unzip`](https://rdrr.io/r/utils/unzip.html)`(``zip_file``, ``"Tradutor_Despesa_Geral.xls"``, exdir ``=`` `[`tempdir`](https://rdrr.io/r/base/tempfile.html)`(``)``)`` ``|>`\
`  ``readxl``::`[`read_excel`](https://readxl.tidyverse.org/reference/read_excel.html)`(``)`` ``|>`\
`  `[`filter`](https://dplyr.tidyverse.org/reference/filter.html)`(``DESCRICAO_3`` ``==`` ``"Assistencia a saude"``)`` ``|>`\
`  `[`pull`](https://dplyr.tidyverse.org/reference/pull.html)`(``CODIGO``)`\
\
`# monthly values, as in IBGE's own calculation: these sections record a`\
`# monthly amount and the number of months it was paid (V9011)`\
`monthly_sections`` ``<-`` `[`c`](https://rdrr.io/r/base/c.html)`(``23``, ``25``, ``28``, ``29``, ``30``, ``31``, ``33``)`\
\
`health_spending`` ``<-`` `[`pof_data`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md)`(``"2024-2025"``, ``"despesa_individual"``)`` ``|>`\
`  `[`mutate`](https://dplyr.tidyverse.org/reference/mutate.html)`(`\
`    code ``=`` ``V9001`` `[`%/%`](https://rdrr.io/r/base/Arithmetic.html)` ``100``,`\
`    months ``=`` `[`if_else`](https://dplyr.tidyverse.org/reference/if_else.html)`(``QUADRO`` `[`%in%`](https://rdrr.io/r/base/match.html)` ``monthly_sections``, ``V9011``, ``1``)``,`\
`    monthly ``=`` ``V8000_DEFLA`` ``*`` ``months`` ``*`` ``FATOR_ANUALIZACAO`` ``/`` ``12`\
`  ``)`` ``|>`\
`  `[`filter`](https://dplyr.tidyverse.org/reference/filter.html)`(``code`` `[`%in%`](https://rdrr.io/r/base/match.html)` ``health_codes``)`` ``|>`\
`  `[`summarize`](https://dplyr.tidyverse.org/reference/summarise.html)`(`\
`    health ``=`` `[`sum`](https://rdrr.io/r/base/sum.html)`(``monthly``, na.rm ``=`` ``TRUE``)``,`\
`    .by ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``COD_UPA``, ``NUM_DOM``, ``NUM_UC``)`\
`  ``)`\
\
[`pof_data`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md)`(``"2024-2025"``, ``"morador"``)`` ``|>`\
`  `[`filter`](https://dplyr.tidyverse.org/reference/filter.html)`(``V010106`` ``==`` ``1``)`` ``|>`\
`  `[`left_join`](https://dplyr.tidyverse.org/reference/mutate-joins.html)`(``health_spending``, by ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"COD_UPA"``, ``"NUM_DOM"``, ``"NUM_UC"``)``)`` ``|>`\
`  `[`mutate`](https://dplyr.tidyverse.org/reference/mutate.html)`(``health ``=`` `[`coalesce`](https://dplyr.tidyverse.org/reference/coalesce.html)`(``health``, ``0``)``)`` ``|>`\
`  `[`left_join`](https://dplyr.tidyverse.org/reference/mutate-joins.html)`(`\
`    `[`pof_data`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md)`(``"2024-2025"``, ``"pesos_replicacao"``)``,`\
`    by ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"year"``, ``"COD_UPA"``, ``"NUM_DOM"``)`\
`  ``)`` ``|>`\
`  `[`as_survey_rep`](http://gdfe.co/srvyr/reference/as_survey_rep.md)`(`\
`    weights ``=`` ``PESO_FINAL``,`\
`    repweights ``=`` `[`starts_with`](https://tidyselect.r-lib.org/reference/starts_with.html)`(``"REP_POF_"``)``,`\
`    type ``=`` ``"bootstrap"``,`\
`    mse ``=`` ``TRUE`\
`  ``)`` ``|>`\
`  `[`summarize`](https://dplyr.tidyverse.org/reference/summarise.html)`(``health ``=`` `[`survey_mean`](http://gdfe.co/srvyr/reference/survey_mean.md)`(``health``)``)`\
`#> # A tibble: 1 x 2`\
`#>   health health_se`\
`#>    <dbl>     <dbl>`\
`#> 1   766.      15.8`

Both means match the ones IBGE published (R\$ 9,240.04 and R\$ 765.71
per family per month).

## Combining registers

For many analyses you need to combine data from multiple registers. Use
the household identifier variables (`COD_UPA`, `NUM_DOM`, `NUM_UC`) to
merge:

\
`# download morador (demographic data) and domicilio (household data)`\
`morador`` ``<-`` `[`pof_data`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md)`(``"2017-2018"``, ``"morador"``)`\
`domicilio`` ``<-`` `[`pof_data`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md)`(``"2017-2018"``, ``"domicilio"``)`\
\
`# merge: add household-level EBIA to individual-level data`\
`morador_ebia`` ``<-`` ``morador`` ``|>`\
`  `[`left_join`](https://dplyr.tidyverse.org/reference/mutate-joins.html)`(`\
`    ``domicilio`` ``|>`` `[`select`](https://dplyr.tidyverse.org/reference/select.html)`(``COD_UPA``, ``NUM_DOM``, ``NUM_UC``, ``V6199``)``,`\
`    by ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"COD_UPA"``, ``"NUM_DOM"``, ``"NUM_UC"``)`\
`  ``)`` ``|>`\
`  `[`mutate`](https://dplyr.tidyverse.org/reference/mutate.html)`(`\
`    ebia ``=`` `[`factor`](https://rdrr.io/r/base/factor.html)`(`\
`      ``V6199``,`\
`      levels ``=`` ``1``:``4``,`\
`      labels ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(`\
`        ``"Food security"``,`\
`        ``"Mild insecurity"``,`\
`        ``"Moderate insecurity"``,`\
`        ``"Severe insecurity"`\
`      ``)`\
`    ``)`\
`  ``)`\
\
`# food insecurity by age group`\
`morador_ebia`` ``|>`\
`  `[`mutate`](https://dplyr.tidyverse.org/reference/mutate.html)`(``age_group ``=`` `[`cut`](https://rdrr.io/r/base/cut.html)`(``V0403``, breaks ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``0``, ``5``, ``12``, ``18``, ``30``, ``60``, ``Inf``)``)``)`` ``|>`\
`  `[`count`](https://dplyr.tidyverse.org/reference/count.html)`(``age_group``, ``ebia``)`` ``|>`\
`  `[`group_by`](https://dplyr.tidyverse.org/reference/group_by.html)`(``age_group``)`` ``|>`\
`  `[`mutate`](https://dplyr.tidyverse.org/reference/mutate.html)`(``pct ``=`` ``n`` ``/`` `[`sum`](https://rdrr.io/r/base/sum.html)`(``n``)`` ``*`` ``100``)`

## Comparing editions

The POF has been conducted in different years, and data structure may
vary. Use
[`pof_info()`](https://sidneybissoli.github.io/healthbR/reference/pof_info.md)
to check what is available in each edition:

\
`# check health modules by edition`\
[`pof_info`](https://sidneybissoli.github.io/healthbR/reference/pof_info.md)`(``"2024-2025"``)``  ``# expenses and income (first release)`\
[`pof_info`](https://sidneybissoli.github.io/healthbR/reference/pof_info.md)`(``"2017-2018"``)``  ``# EBIA + food consumption`\
[`pof_info`](https://sidneybissoli.github.io/healthbR/reference/pof_info.md)`(``"2008-2009"``)``  ``# anthropometry + food consumption`\
[`pof_info`](https://sidneybissoli.github.io/healthbR/reference/pof_info.md)`(``"2002-2003"``)``  ``# anthropometry + expenses`

Variable names also change. In 2002-2003 they are lower case, and the
weight, stratum and sampling unit are `fator`, `estrato` and `controle`.
That edition has a register of its own for health, `despesa_saude`, with
every acquisition of medicines (`quadro` 29) and health care (`quadro`
42):

\
`saude`` ``<-`` `[`pof_data`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md)`(``"2002-2003"``, ``"despesa_saude"``)`\
\
`# obtencao 0: the family needed it and could not afford it`\
`saude`` ``|>`\
`  `[`filter`](https://dplyr.tidyverse.org/reference/filter.html)`(``obtencao`` ``==`` ``0``)`` ``|>`\
`  `[`count`](https://dplyr.tidyverse.org/reference/count.html)`(``quadro``, wt ``=`` ``fator``)`

Do not add `despesa_saude` to `despesa_individual`: the paid items are
in both.

## Cache management

POF data files are large. healthbR caches downloaded files locally so
you only download once:

\
`# check cached files`\
[`pof_cache_status`](https://sidneybissoli.github.io/healthbR/reference/pof_cache_status.md)`(``)`\
\
`# clear cache if needed`\
[`pof_clear_cache`](https://sidneybissoli.github.io/healthbR/reference/pof_clear_cache.md)`(``)`

If the `arrow` package is installed, data is cached in Parquet format
for faster loading:

\
`# install arrow for optimized caching (recommended)`\
[`install.packages`](https://rdrr.io/r/utils/install.packages.html)`(``"arrow"``)`

## Additional resources

- POF official page
  (`www.ibge.gov.br/estatisticas/sociais/saude/24786-pesquisa-de-orcamentos-familiares-2`)
- POF 2017-2018 Food Security publication (`biblioteca.ibge.gov.br`)
- POF 2017-2018 Food Consumption publication (`biblioteca.ibge.gov.br`)
- [srvyr package
  documentation](https://cran.r-project.org/package=srvyr)
