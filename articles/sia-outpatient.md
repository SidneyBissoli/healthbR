# Outpatient Production Data from SIA with healthbR

## Overview

The **SIA (Sistema de Informacoes Ambulatoriais)** records all
outpatient procedures performed in the Brazilian public health system
(SUS), including consultations, exams, and high-complexity procedures.
It is managed by the Ministry of Health through DATASUS.

| Feature     | Details                                   |
|-------------|-------------------------------------------|
| Coverage    | Per state (UF), all 27 states             |
| Years       | July 1994–2026 (type PA only before 2008) |
| Granularity | Monthly, by type and UF                   |
| Unit        | One row per outpatient procedure record   |
| Format      | .dbc files from DATASUS FTP               |

## Getting started

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`healthbR`](https://github.com/SidneyBissoli/healthbR)`)`\
[`library`](https://rdrr.io/r/base/library.html)`(`[`dplyr`](https://dplyr.tidyverse.org)`)`

### Check available years

\
[`sia_years`](https://sidneybissoli.github.io/healthbR/reference/sia_years.md)`(``)`\
[`sia_years`](https://sidneybissoli.github.io/healthbR/reference/sia_years.md)`(``status ``=`` ``"all"``)`

### Module information

\
[`sia_info`](https://sidneybissoli.github.io/healthbR/reference/sia_info.md)`(``)`

## File types

SIA organizes data into 14 file types. The default, PA, has the whole
outpatient production; the others detail part of it:

| Type | Description |
|----|----|
| PA | Outpatient production, from every instrument (default) |
| BI | Individualized bulletin (BPA-I) |
| AD | APAC - Miscellaneous reports |
| AM | APAC - Medicines |
| AN | APAC - Nephrology (until October 2014, then ATD) |
| AQ | APAC - Chemotherapy |
| AR | APAC - Radiotherapy |
| AB | APAC - Bariatric surgery and its follow-up (until July 2025, then ABO) |
| ABO | APAC - Follow-up after bariatric surgery (January 2014 onwards; AB has more fields until July 2025) |
| ACF | APAC - Arteriovenous fistula (August 2014 onwards) |
| ATD | APAC - Dialysis (August 2014 onwards) |
| AMP | APAC - Multiprofessional follow-up of kidney disease (March 2016 onwards) |
| SAD | RAAS - Home care (April 2012 to October 2018) |
| PS | RAAS - Psychosocial care (November 2012 onwards) |

Not every type has a file for every state and month. The months that
DATASUS did not publish are listed in a warning as “not published”.

## Downloading data

### Basic download (PA type)

\
`outpatient`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(``year ``=`` ``2022``, uf ``=`` ``"AC"``)`

### Specific type

\
`# chemotherapy APAC records`\
`chemo`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(``year ``=`` ``2022``, uf ``=`` ``"SP"``, type ``=`` ``"AQ"``)`

### Specific months

\
`outpatient`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(``year ``=`` ``2022``, uf ``=`` ``"SE"``, month ``=`` ``1``:``3``)`

### Large states

DATASUS splits the PA files of Sao Paulo (since December 2011), Minas
Gerais and Rio de Janeiro (since 2021) and, in some recent months, Rio
Grande do Sul and Parana. The BPA-I files of MG, RJ and SP are split
since May 2023. The parts are put together for you, but one month has
millions of rows. Query the cache instead of loading it:

\
`sp`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(``year ``=`` ``2024``, month ``=`` ``1``, uf ``=`` ``"SP"``, lazy ``=`` ``TRUE``)`\
`sp`` ``|>`\
`  `[`group_by`](https://dplyr.tidyverse.org/reference/group_by.html)`(``PA_NIVCPL``)`` ``|>`\
`  `[`summarise`](https://dplyr.tidyverse.org/reference/summarise.html)`(``approved ``=`` `[`sum`](https://rdrr.io/r/base/sum.html)`(`[`as.numeric`](https://rdrr.io/r/base/numeric.html)`(``PA_QTDAPR``)``, na.rm ``=`` ``TRUE``)``)`` ``|>`\
`  `[`collect`](https://dplyr.tidyverse.org/reference/compute.html)`(``)`

### Filter by procedure

Use SIGTAP procedure code prefixes:

\
`# Medical consultations (group 03.01)`\
`consults`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(``year ``=`` ``2022``, uf ``=`` ``"SP"``, month ``=`` ``1``, procedure ``=`` ``"0301"``)`\
\
`# Imaging exams (group 02.04)`\
`imaging`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(``year ``=`` ``2022``, uf ``=`` ``"SP"``, month ``=`` ``1``, procedure ``=`` ``"0204"``)`

### Filter by diagnosis

\
`# Diabetes-related outpatient care (E10-E14)`\
`diabetes`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(``year ``=`` ``2022``, uf ``=`` ``"SP"``, month ``=`` ``1``, diagnosis ``=`` ``"E1"``)`

DATASUS does not fill the diagnosis in types AB, ABO, ACF, AMP and ATD,
so the filter is an error in them.

### Select variables

\
`outpatient`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(`\
`  year ``=`` ``2022``,`\
`  uf ``=`` ``"SP"``,`\
`  month ``=`` ``1``,`\
`  vars ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"PA_PROC_ID"``, ``"PA_CIDPRI"``, ``"PA_SEXO"``, ``"PA_IDADE"``,`\
`           ``"PA_MUNPCN"``, ``"PA_VALAPR"``)`\
`)`

## Key variables (PA type)

| Variable   | Description                                       |
|------------|---------------------------------------------------|
| PA_PROC_ID | Procedure code (SIGTAP)                           |
| PA_CIDPRI  | Principal diagnosis (CID-10; 0000 = not informed) |
| PA_SEXO    | Sex (M=Male, F=Female, 0=not required)            |
| PA_IDADE   | Patient age in years (999 = not informed)         |
| PA_MUNPCN  | Municipality of patient’s residence               |
| PA_VALAPR  | Approved value (R\$)                              |
| PA_QTDAPR  | Approved quantity                                 |
| PA_CODUNI  | Health facility (CNES code)                       |
| PA_GESTAO  | Managing state or municipality                    |
| PA_CONDIC  | Type of management                                |

### Data dictionary

\
[`sia_dictionary`](https://sidneybissoli.github.io/healthbR/reference/sia_dictionary.md)`(``)`\
[`sia_dictionary`](https://sidneybissoli.github.io/healthbR/reference/sia_dictionary.md)`(``"PA_SEXO"``)`\
\
`# each file type has its own columns and codes`\
[`sia_dictionary`](https://sidneybissoli.github.io/healthbR/reference/sia_dictionary.md)`(``"AR_FINALI"``, type ``=`` ``"AR"``)`

### Explore variables

\
[`sia_variables`](https://sidneybissoli.github.io/healthbR/reference/sia_variables.md)`(``)`\
[`sia_variables`](https://sidneybissoli.github.io/healthbR/reference/sia_variables.md)`(``search ``=`` ``"valor"``)`\
\
`# variables for a specific type`\
[`sia_variables`](https://sidneybissoli.github.io/healthbR/reference/sia_variables.md)`(``type ``=`` ``"AM"``)`

## July 1994 to December 2007

Before 2008 DATASUS publishes type PA only, in another layout. The files
are returned with their own columns and codes, which `year` describes:

\
[`sia_variables`](https://sidneybissoli.github.io/healthbR/reference/sia_variables.md)`(``year ``=`` ``2007``)`\
[`sia_dictionary`](https://sidneybissoli.github.io/healthbR/reference/sia_dictionary.md)`(``"PA_TIPPRO"``, year ``=`` ``2007``)`\
\
`# labels of the procedures: 3 digits until October 1999, 7 digits after it`\
[`sia_dictionary`](https://sidneybissoli.github.io/healthbR/reference/sia_dictionary.md)`(``"PA_CODPRO"``, year ``=`` ``2007``)`\
\
`# basic medical care (codes older than SIGTAP)`\
`old`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(``year ``=`` ``2000``, month ``=`` ``1``, uf ``=`` ``"AC"``, procedure ``=`` ``"0201"``)`

The quantities and values have the same names in the whole series, so
totals can cross 2008:

\
`series`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(`\
`  year ``=`` ``2006``:``2009``,`\
`  uf ``=`` ``"AC"``,`\
`  vars ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"PA_QTDAPR"``, ``"PA_VALAPR"``)`\
`)`\
\
`series`` ``|>`\
`  `[`group_by`](https://dplyr.tidyverse.org/reference/group_by.html)`(``year``)`` ``|>`\
`  `[`summarise`](https://dplyr.tidyverse.org/reference/summarise.html)`(``approved ``=`` `[`sum`](https://rdrr.io/r/base/sum.html)`(``PA_QTDAPR``)``, value ``=`` `[`sum`](https://rdrr.io/r/base/sum.html)`(``PA_VALAPR``)``)`

There is no sex, race or residence before 2008, and the facility code
has 6 digits: from August 2003 on it is the CNES without its last digit.
See
[`?sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)
for the other differences.

## Counting like TabNet

One row is not one procedure: add up `PA_QTDAPR` (approved quantity) or
`PA_QTDPRO` (presented), and `PA_VALAPR` or `PA_VALPRO` for the values.
The month of the file is the one of processing, not the one of care
(`PA_CMP`). Totals made this way are the ones of the DATASUS TabNet.

DATASUS rewrites each file for about 14 months after its competence, so
recent months still change. healthbR downloads them again instead of
using the cached copy.

## Example: Top procedures by volume

\
`outpatient`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(``year ``=`` ``2022``, uf ``=`` ``"SP"``, month ``=`` ``1``)`\
\
`top_procedures`` ``<-`` ``outpatient`` ``|>`\
`  `[`count`](https://dplyr.tidyverse.org/reference/count.html)`(``PA_PROC_ID``, wt ``=`` ``PA_QTDAPR``, sort ``=`` ``TRUE``)`` ``|>`\
`  `[`head`](https://rdrr.io/r/utils/head.html)`(``20``)`

## Example: Outpatient spending by diagnosis

\
`outpatient`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(``year ``=`` ``2022``, uf ``=`` ``"SP"``, month ``=`` ``1``)`\
\
`spending`` ``<-`` ``outpatient`` ``|>`\
`  ``# 0000: no diagnosis (the consolidated bulletin does not record it)`\
`  `[`filter`](https://dplyr.tidyverse.org/reference/filter.html)`(``PA_CIDPRI`` ``!=`` ``"0000"``)`` ``|>`\
`  `[`mutate`](https://dplyr.tidyverse.org/reference/mutate.html)`(``letter ``=`` `[`substr`](https://rdrr.io/r/base/substr.html)`(``PA_CIDPRI``, ``1``, ``1``)``)`` ``|>`\
`  `[`group_by`](https://dplyr.tidyverse.org/reference/group_by.html)`(``letter``)`` ``|>`\
`  `[`summarise`](https://dplyr.tidyverse.org/reference/summarise.html)`(`\
`    procedures ``=`` `[`sum`](https://rdrr.io/r/base/sum.html)`(``PA_QTDAPR``, na.rm ``=`` ``TRUE``)``,`\
`    total_value ``=`` `[`sum`](https://rdrr.io/r/base/sum.html)`(``PA_VALAPR``, na.rm ``=`` ``TRUE``)`\
`  ``)`` ``|>`\
`  `[`arrange`](https://dplyr.tidyverse.org/reference/arrange.html)`(`[`desc`](https://dplyr.tidyverse.org/reference/desc.html)`(``total_value``)``)`

## Example: Chemotherapy APAC records

\
`chemo`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(``year ``=`` ``2022``, uf ``=`` ``"SP"``, type ``=`` ``"AQ"``, month ``=`` ``1``:``6``)`\
\
`chemo`` ``|>`\
`  `[`count`](https://dplyr.tidyverse.org/reference/count.html)`(``month``, name ``=`` ``"records"``)`` ``|>`\
`  `[`arrange`](https://dplyr.tidyverse.org/reference/arrange.html)`(``month``)`

## Smart type parsing

\
`# parsed types (default)`\
`outpatient`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(``year ``=`` ``2022``, uf ``=`` ``"AC"``, month ``=`` ``1``)`\
[`class`](https://rdrr.io/r/base/class.html)`(``outpatient``$``PA_VALAPR``)``  ``# double`\
\
`# all character`\
`outpatient_raw`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(``year ``=`` ``2022``, uf ``=`` ``"AC"``, month ``=`` ``1``, parse ``=`` ``FALSE``)`

## Cache and lazy evaluation

\
[`sia_cache_status`](https://sidneybissoli.github.io/healthbR/reference/sia_cache_status.md)`(``)`\
[`sia_clear_cache`](https://sidneybissoli.github.io/healthbR/reference/sia_clear_cache.md)`(``)`\
\
`# lazy query`\
`lazy`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(``year ``=`` ``2022``, uf ``=`` ``"AC"``, lazy ``=`` ``TRUE``)`\
`lazy`` ``|>`\
`  `[`filter`](https://dplyr.tidyverse.org/reference/filter.html)`(``PA_CIDPRI`` ``>=`` ``"E10"``, ``PA_CIDPRI`` ``<`` ``"E15"``)`` ``|>`\
`  `[`collect`](https://dplyr.tidyverse.org/reference/compute.html)`(``)`

## Further reading

- SIA on DATASUS (`datasus.saude.gov.br`)
- SIGTAP procedure table (`wiki.saude.gov.br/sigtap`)
- [SIH
  vignette](https://sidneybissoli.github.io/healthbR/articles/sih-hospital-admissions.md)
  for hospital admission data
