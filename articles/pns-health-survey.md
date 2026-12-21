# National Health Survey (PNS) with healthbR

## Overview

The **PNS (Pesquisa Nacional de Saude)** is Brazil’s most comprehensive
household health survey, conducted by IBGE in partnership with the
Ministry of Health. It provides nationally representative data on health
conditions, lifestyle, access to health services, and preventive care.

Two editions are available: **2013** (64,348 households interviewed,
60,202 selected residents aged 18+) and **2019** (94,114 households,
90,846 selected residents aged 15+).

The `healthbR` package provides two complementary access paths:

| Access path | Function | Description |
|----|----|----|
| **Microdata** | [`pns_data()`](https://sidneybissoli.github.io/healthbR/reference/pns_data.md) | Individual-level records via IBGE FTP |
| **SIDRA tables** | [`pns_sidra_data()`](https://sidneybissoli.github.io/healthbR/reference/pns_sidra_data.md) | Pre-tabulated indicators via IBGE API |

## Getting started

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`healthbR`](https://github.com/SidneyBissoli/healthbR)`)`\
[`library`](https://rdrr.io/r/base/library.html)`(`[`dplyr`](https://dplyr.tidyverse.org)`)`

### Check available years

\
[`pns_years`](https://sidneybissoli.github.io/healthbR/reference/pns_years.md)`(``)`\
`#> [1] "2013" "2019"`

### Survey information

\
[`pns_info`](https://sidneybissoli.github.io/healthbR/reference/pns_info.md)`(``2019``)`

### Thematic modules

PNS organizes questions into thematic modules, as headed in IBGE’s
dictionaries. Letters are not stable across editions: medical care is X
in 2013 and H in 2019, and violence became its own module V in 2019.

\
[`pns_modules`](https://sidneybissoli.github.io/healthbR/reference/pns_modules.md)`(``year ``=`` ``2019``)`\
`#> # A tibble: 25 x 5`\
`#>    module name                                     name_en  year_2013 year_2019`\
`#>  1 A      Informacoes do domicilio                 Household information  TRUE  TRUE`\
`#>  2 B      Visitas domiciliares de equipe de ...    Home visits by ...     TRUE  TRUE`\
`#>  3 ...`

## Microdata access

### Download microdata

\
`# All modules for 2019`\
`df`` ``<-`` `[`pns_data`](https://sidneybissoli.github.io/healthbR/reference/pns_data.md)`(``year ``=`` ``2019``)`\
\
`# Select specific variables`\
`df`` ``<-`` `[`pns_data`](https://sidneybissoli.github.io/healthbR/reference/pns_data.md)`(``year ``=`` ``2019``, vars ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"C006"``, ``"C008"``, ``"C009"``, ``"Q002"``, ``"Q00201"``)``)`

### Explore variables

\
`# List all variables`\
[`pns_variables`](https://sidneybissoli.github.io/healthbR/reference/pns_variables.md)`(``year ``=`` ``2019``)`\
\
`# Filter by module`\
[`pns_variables`](https://sidneybissoli.github.io/healthbR/reference/pns_variables.md)`(``year ``=`` ``2019``, module ``=`` ``"Q"``)`\
\
`# Data dictionary`\
[`pns_dictionary`](https://sidneybissoli.github.io/healthbR/reference/pns_dictionary.md)`(``year ``=`` ``2019``)`

## SIDRA tabulated data

For pre-calculated indicators with confidence intervals, use the SIDRA
API path. This is ideal for quick analyses without downloading full
microdata.

### Discover available tables

The PNS has 2,222 tables on SIDRA.
[`pns_sidra_tables()`](https://sidneybissoli.github.io/healthbR/reference/pns_sidra_tables.md)
lists them all, with the name, subject (`theme`), editions and
territorial levels that IBGE gives for each one:

\
`# Browse all tables`\
[`pns_sidra_tables`](https://sidneybissoli.github.io/healthbR/reference/pns_sidra_tables.md)`(``)`\
\
`# Filter by IBGE's subject (case and accents are ignored)`\
[`pns_sidra_tables`](https://sidneybissoli.github.io/healthbR/reference/pns_sidra_tables.md)`(``theme ``=`` ``"Doencas cronicas"``)`\
\
`# Search the table names; every word must appear`\
[`pns_sidra_search`](https://sidneybissoli.github.io/healthbR/reference/pns_sidra_search.md)`(``"diabetes"``)`\
[`pns_sidra_search`](https://sidneybissoli.github.io/healthbR/reference/pns_sidra_search.md)`(``"hipertensao sexo"``, year ``=`` ``2019``)`

### Query a SIDRA table

\
`# Table 4751: people aged 18+ with good or very good self-rated health,`\
`# by sex and urban/rural situation`\
`health`` ``<-`` `[`pns_sidra_data`](https://sidneybissoli.github.io/healthbR/reference/pns_sidra_data.md)`(`\
`  table ``=`` ``4751``,`\
`  territorial_level ``=`` ``"state"``,`\
`  year ``=`` ``2019`\
`)`

### Geographic levels

Each table lists its levels in `territorial_levels`. In the PNS,
`"municipality"` returns the state capitals only.

\
`# National level`\
[`pns_sidra_data`](https://sidneybissoli.github.io/healthbR/reference/pns_sidra_data.md)`(``table ``=`` ``4751``, territorial_level ``=`` ``"brazil"``)`\
\
`# By state`\
[`pns_sidra_data`](https://sidneybissoli.github.io/healthbR/reference/pns_sidra_data.md)`(``table ``=`` ``4751``, territorial_level ``=`` ``"state"``)`\
\
`# State capitals`\
[`pns_sidra_data`](https://sidneybissoli.github.io/healthbR/reference/pns_sidra_data.md)`(``table ``=`` ``4751``, territorial_level ``=`` ``"municipality"``)`\
\
`# Specific state (e.g., Sao Paulo = 35)`\
[`pns_sidra_data`](https://sidneybissoli.github.io/healthbR/reference/pns_sidra_data.md)`(``table ``=`` ``4751``, territorial_level ``=`` ``"state"``, geo_code ``=`` ``"35"``)`

## Example: Hypertension, from SIDRA and from the microdata

SIDRA table 4418 gives the percentage of people aged 18+ who report a
medical diagnosis of hypertension (variable 4399), by sex and situation:

\
`hypertension`` ``<-`` `[`pns_sidra_data`](https://sidneybissoli.github.io/healthbR/reference/pns_sidra_data.md)`(`\
`  table ``=`` ``4418``,`\
`  territorial_level ``=`` ``"state"``,`\
`  year ``=`` ``2019``,`\
`  variable ``=`` ``4399``,`\
`  classifications ``=`` `[`list`](https://rdrr.io/r/base/list.html)`(``"2"`` ``=`` ``"6794"``, ``"1"`` ``=`` ``"6795"``)`\
`)`

The same indicator from the microdata uses the selected resident’s
calibrated weight `V00291` and IBGE’s definition: in 2019,
`Q00201 == "1"` except when the hypertension occurred only during
pregnancy (`Q00202 == "1"`); everyone aged 18+ is in the denominator,
including people who skipped the question. This reproduces SIDRA to the
first decimal, for Brazil and every state:

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`dplyr`](https://dplyr.tidyverse.org)`)`\
\
`df`` ``<-`` `[`pns_data`](https://sidneybissoli.github.io/healthbR/reference/pns_data.md)`(`\
`  year ``=`` ``2019``,`\
`  vars ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"V0001"``, ``"V0024"``, ``"UPA_PNS"``, ``"V00291"``, ``"C008"``, ``"Q00201"``, ``"Q00202"``)`\
`)`\
\
`df`` ``|>`\
`  `[`filter`](https://dplyr.tidyverse.org/reference/filter.html)`(``!`[`is.na`](https://rdrr.io/r/base/NA.html)`(``V00291``)``, ``C008`` ``>=`` ``18``)`` ``|>`\
`  `[`mutate`](https://dplyr.tidyverse.org/reference/mutate.html)`(``hyp ``=`` ``Q00201`` `[`%in%`](https://rdrr.io/r/base/match.html)` ``"1"`` ``&`` ``!``(``Q00202`` `[`%in%`](https://rdrr.io/r/base/match.html)` ``"1"``)``)`` ``|>`\
`  `[`group_by`](https://dplyr.tidyverse.org/reference/group_by.html)`(``V0001``)`` ``|>`\
`  `[`summarise`](https://dplyr.tidyverse.org/reference/summarise.html)`(``pct ``=`` ``100`` ``*`` `[`weighted.mean`](https://rdrr.io/r/stats/weighted.mean.html)`(``hyp``, ``V00291``)``)`

For standard errors, declare the design with the `survey` package:

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`survey`](http://r-survey.r-forge.r-project.org/survey/)`)`\
[`options`](https://rdrr.io/r/base/options.html)`(``survey.lonely.psu ``=`` ``"adjust"``)`\
\
`adults`` ``<-`` ``df`` ``|>`\
`  `[`filter`](https://dplyr.tidyverse.org/reference/filter.html)`(``!`[`is.na`](https://rdrr.io/r/base/NA.html)`(``V00291``)``, ``C008`` ``>=`` ``18``)`` ``|>`\
`  `[`mutate`](https://dplyr.tidyverse.org/reference/mutate.html)`(``hyp ``=`` ``Q00201`` `[`%in%`](https://rdrr.io/r/base/match.html)` ``"1"`` ``&`` ``!``(``Q00202`` `[`%in%`](https://rdrr.io/r/base/match.html)` ``"1"``)``)`\
\
`design`` ``<-`` `[`svydesign`](https://rdrr.io/pkg/survey/man/svydesign.html)`(`\
`  ids ``=`` ``~``UPA_PNS``,`\
`  strata ``=`` ``~``V0024``,`\
`  weights ``=`` ``~``V00291``,`\
`  data ``=`` ``adults``,`\
`  nest ``=`` ``TRUE`\
`)`\
[`svymean`](https://rdrr.io/pkg/survey/man/surveysummary.html)`(``~``hyp``, ``design``)`

## Cache and performance

\
`# Check cache`\
[`pns_cache_status`](https://sidneybissoli.github.io/healthbR/reference/pns_cache_status.md)`(``)`\
\
`# Clear cache`\
[`pns_clear_cache`](https://sidneybissoli.github.io/healthbR/reference/pns_clear_cache.md)`(``)`\
\
`# Lazy evaluation for large datasets`\
`lazy_df`` ``<-`` `[`pns_data`](https://sidneybissoli.github.io/healthbR/reference/pns_data.md)`(``year ``=`` ``2019``, lazy ``=`` ``TRUE``, backend ``=`` ``"arrow"``)`

## Further reading

- PNS on IBGE
  (`www.ibge.gov.br/estatisticas/sociais/saude/9160-pesquisa-nacional-de-saude`)
- PNS SIDRA tables (`sidra.ibge.gov.br/pesquisa/pns`)
