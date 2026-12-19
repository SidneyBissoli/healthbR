# Vaccination Data with SI-PNI

## Overview

The **SI-PNI (Sistema de Informacao do Programa Nacional de
Imunizacoes)** is Brazil’s national immunization information system,
managed by the Ministry of Health. It tracks vaccination doses applied
and coverage rates across the country.

SI-PNI data come in two eras:

| Era | Years | Data type | Granularity |
|----|----|----|----|
| **Aggregated** | 1994–2019 | Dose counts (DPNI) and coverage (CPNI) | Annual per UF |
| **Microdata** | 2020+ | Individual-level (one row per dose) | Monthly |

[`sipni_data()`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)
automatically routes to the correct era based on the requested year.

## Data sources: the R2 mirror and DATASUS

By default, `healthbR` reads SI-PNI data from the
[healthbr-data](https://github.com/SidneyBissoli/healthbr-data) mirror:
hive-partitioned Parquet on Cloudflare R2 (free egress), with values
**byte-identical** to the Ministry’s files and full provenance metadata
(source URL, hash, download date, pipeline version) embedded in every
file. If the mirror is unreachable,
[`sipni_data()`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)
falls back automatically to the official DATASUS/OpenDataSUS sources.

\
`# default: R2 mirror with automatic DATASUS fallback`\
[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2024``, uf ``=`` ``"AC"``, month ``=`` ``1``)`\
\
`# pin a single source (no fallback)`\
[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2019``, uf ``=`` ``"AC"``, source ``=`` ``"datasus"``)`\
\
`# invert the priority (DATASUS first, R2 as fallback)`\
[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2019``, uf ``=`` ``"AC"``, source ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"datasus"``, ``"r2"``)``)`

Why the mirror is the default:

- The Ministry republishes the files of any month, old ones included.
  The mirror follows, and a month in your local cache is read again when
  it changed at the source.
- Only the requested UF/month partitions are transferred (no ~1.4 GB
  national CSV download to extract one UF).
- Aggregates read in seconds (the DATASUS FTP is slow and unstable for
  large UFs).

The result records where the data actually came from:

\
`data`` ``<-`` `[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2024``, uf ``=`` ``"AC"``, month ``=`` ``1``)`\
[`attr`](https://rdrr.io/r/base/attr.html)`(``data``, ``"healthbr_source"``)`\
`#>  microdata`\
`#>       "r2"`\
[`attr`](https://rdrr.io/r/base/attr.html)`(``data``, ``"healthbr_provenance"``)`\
`#> # A tibble: 1 x 7  (partition, processing timestamp, Ministry source URL...)`

### Checking availability with sipni_status()

The mirror publishes a `manifest.json` per dataset recording, for every
partition, the Ministry source file, its hash, the processing timestamp
and record counts.
[`sipni_status()`](https://sidneybissoli.github.io/healthbR/reference/sipni_status.md)
reads it:

\
`# everything the mirror holds`\
[`sipni_status`](https://sidneybissoli.github.io/healthbR/reference/sipni_status.md)`(``)`\
\
`# which 2026 microdata months are published so far?`\
[`sipni_status`](https://sidneybissoli.github.io/healthbR/reference/sipni_status.md)`(``"microdados"``)`` ``|>`\
`  `[`filter`](https://dplyr.tidyverse.org/reference/filter.html)`(``year`` ``==`` ``2026``)`

### Check available years

\
[`sipni_years`](https://sidneybissoli.github.io/healthbR/reference/sipni_years.md)`(``)`\
`#> [1] 1994 1995 ... 2025 2026`

### Module information

\
[`sipni_info`](https://sidneybissoli.github.io/healthbR/reference/sipni_info.md)`(``)`

## Aggregated data: doses applied (DPNI)

The default type returns aggregated dose counts (1994–2019):

\
`# doses applied in Acre, 2019`\
`ac_doses`` ``<-`` `[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2019``, uf ``=`` ``"AC"``)`\
`ac_doses`

### Key variables (DPNI)

| Variable  | Description                                                |
|-----------|------------------------------------------------------------|
| ANO       | Reference year                                             |
| UF        | UF code (IBGE 2 digits)                                    |
| MUNIC     | Municipality code (IBGE; 7 digits until 2012, 6 from 2013) |
| IMUNO     | Immunobiological code                                      |
| DOSE      | Dose type (1st, 2nd, booster, etc.)                        |
| QT_DOSE   | Number of doses applied                                    |
| FX_ETARIA | Age group (coded)                                          |

### Using the dictionary

By default the dictionary is read from the mirror — the full versions
converted from the Ministry’s original .cnv/.dbf files.

**Important — decoding data requires `lookup = TRUE`.** In the .cnv
files, `code` is a sequential category code, and the value(s) actually
found in the data columns live in `source_codes` (possibly several per
label, reflecting code changes over the years — e.g. data codes `08`
**and** `82` both mean Hepatite B). Joining data against `code` silently
produces wrong labels. `lookup = TRUE` expands the dictionary into one
row per **data code**, ready to join:

\
`# published form (code = .cnv category, source_codes = data codes)`\
[`sipni_dictionary`](https://sidneybissoli.github.io/healthbR/reference/sipni_dictionary.md)`(``"IMUNO"``)`\
\
`# join-ready lookup: one row per data code`\
[`sipni_dictionary`](https://sidneybissoli.github.io/healthbR/reference/sipni_dictionary.md)`(``"IMUNO"``, lookup ``=`` ``TRUE``)`\
\
`# dose types and age groups`\
[`sipni_dictionary`](https://sidneybissoli.github.io/healthbR/reference/sipni_dictionary.md)`(``"DOSE"``, lookup ``=`` ``TRUE``)`\
[`sipni_dictionary`](https://sidneybissoli.github.io/healthbR/reference/sipni_dictionary.md)`(``"FX_ETARIA"``, lookup ``=`` ``TRUE``)`\
\
`# the built-in offline copy (already in data-code form)`\
[`sipni_dictionary`](https://sidneybissoli.github.io/healthbR/reference/sipni_dictionary.md)`(``"IMUNO"``, source ``=`` ``"datasus"``)`

When more than one .cnv category claims the same data code, the more
specific claim wins: explicitly listed codes take precedence over codes
that only fall inside a range. This matters for residual catch-all
categories: FX_ETARIA’s “Idade ignorada” spans codes `00-99`, but it
only labels codes that no specific age group claimed explicitly.

## Aggregated data: vaccination coverage (CPNI)

The CPNI type provides coverage rates per municipality:

\
`# vaccination coverage in Acre, 2019`\
`ac_coverage`` ``<-`` `[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2019``, type ``=`` ``"CPNI"``, uf ``=`` ``"AC"``)`\
`ac_coverage`

### Key variables (CPNI)

| Variable | Description                                                |
|----------|------------------------------------------------------------|
| ANO      | Reference year                                             |
| UF       | UF code (IBGE 2 digits)                                    |
| MUNIC    | Municipality code (IBGE; 7 digits until 2012, 6 from 2013) |
| IMUNO    | Immunobiological code                                      |
| QT_DOSE  | Number of doses applied                                    |
| POP      | Target population                                          |
| COBERT   | Vaccination coverage (%)                                   |

## Microdata (2020+)

For years 2020 and later, SI-PNI provides individual-level microdata
(one row per vaccination dose). The `type` parameter is ignored for
these years:

\
`# microdata for Acre, January 2024`\
`ac_micro`` ``<-`` `[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2024``, uf ``=`` ``"AC"``, month ``=`` ``1``)`\
`ac_micro`

**Column names differ by source.** The mirror publishes the Ministry’s
JSON exports (56 fields, no CSV serialization artifacts); the
OpenDataSUS CSVs have the same 56 fields, seven with another name. Each
source returns its columns exactly as published — healthbR does not
rename or remap them:

| R2 mirror (default)               | DATASUS CSV            |
|-----------------------------------|------------------------|
| `sg_vacina`                       | `sg_imunobiologico`    |
| `ds_vacina`                       | `ds_nome`              |
| `ds_dose_vacina`                  | `ds_tipo_dose`         |
| `ds_estrategia_vacinacao`         | `no_estrategia`        |
| `ds_vacina_grupo_atendimento`     | `no_grupo_atendimento` |
| `co_vacina_categoria_atendimento` | `co_categoria`         |
| `ds_vacina_categoria_atendimento` | `ds_categoria`         |

The other 49 fields have the same name in both.

### Key variables (R2 microdata)

| Variable                     | Description               |
|------------------------------|---------------------------|
| sg_uf_estabelecimento        | UF of the health facility |
| co_municipio_estabelecimento | Municipality (IBGE)       |
| tp_sexo_paciente             | Sex (M/F)                 |
| nu_idade_paciente            | Patient age               |
| no_raca_cor_paciente         | Race/color (descriptive)  |
| ds_vacina                    | Vaccine name              |
| ds_dose_vacina               | Dose description          |
| dt_vacina                    | Vaccination date          |

### Exploring variables

\
`# DPNI variables`\
[`sipni_variables`](https://sidneybissoli.github.io/healthbR/reference/sipni_variables.md)`(``)`\
\
`# CPNI variables`\
[`sipni_variables`](https://sidneybissoli.github.io/healthbR/reference/sipni_variables.md)`(``type ``=`` ``"CPNI"``)`\
\
`# microdata variables, R2 mirror (default; 56 fields)`\
[`sipni_variables`](https://sidneybissoli.github.io/healthbR/reference/sipni_variables.md)`(``type ``=`` ``"API"``)`\
\
`# microdata variables, OpenDataSUS CSV (same 56 fields, seven renamed)`\
[`sipni_variables`](https://sidneybissoli.github.io/healthbR/reference/sipni_variables.md)`(``type ``=`` ``"API"``, source ``=`` ``"datasus"``)`\
\
`# search`\
[`sipni_variables`](https://sidneybissoli.github.io/healthbR/reference/sipni_variables.md)`(``search ``=`` ``"dose"``)`

## Month parameter for microdata

Each month is a separate partition. Use `month` to select specific
months:

\
`# single month`\
`jan`` ``<-`` `[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2024``, uf ``=`` ``"AC"``, month ``=`` ``1``)`\
\
`# first quarter`\
`q1`` ``<-`` `[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2024``, uf ``=`` ``"AC"``, month ``=`` ``1``:``3``)`\
\
`# all 12 months (default)`\
`full_year`` ``<-`` `[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2024``, uf ``=`` ``"AC"``)`

For aggregated data (1994–2019), the `month` parameter is ignored
because the files are annual.

## Example: vaccine doses by immunobiological

\
`ac_2019`` ``<-`` `[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2019``, uf ``=`` ``"AC"``)`\
\
`# decode immunobiological names: lookup = TRUE gives data-code rows`\
`imuno_labels`` ``<-`` `[`sipni_dictionary`](https://sidneybissoli.github.io/healthbR/reference/sipni_dictionary.md)`(``"IMUNO"``, lookup ``=`` ``TRUE``)`` ``|>`\
`  `[`select`](https://dplyr.tidyverse.org/reference/select.html)`(``code``, ``label``)`\
\
`doses_by_vaccine`` ``<-`` ``ac_2019`` ``|>`\
`  `[`group_by`](https://dplyr.tidyverse.org/reference/group_by.html)`(``IMUNO``)`` ``|>`\
`  `[`summarize`](https://dplyr.tidyverse.org/reference/summarise.html)`(``total_doses ``=`` `[`sum`](https://rdrr.io/r/base/sum.html)`(`[`as.integer`](https://rdrr.io/r/base/integer.html)`(``QT_DOSE``)``, na.rm ``=`` ``TRUE``)``,`\
`            .groups ``=`` ``"drop"``)`` ``|>`\
`  `[`inner_join`](https://dplyr.tidyverse.org/reference/mutate-joins.html)`(``imuno_labels``, by ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"IMUNO"`` ``=`` ``"code"``)``)`` ``|>`\
`  `[`arrange`](https://dplyr.tidyverse.org/reference/arrange.html)`(`[`desc`](https://dplyr.tidyverse.org/reference/desc.html)`(``total_doses``)``)`\
\
`doses_by_vaccine`

The
[`inner_join()`](https://dplyr.tidyverse.org/reference/mutate-joins.html)
matters in 2004, 2005, 2009 and from 2012 to 2016. In those years the
files also have subtotals, under codes that are in no DATASUS table (73,
74, 75, 80, 95, 98, X150 to X160, XX) or with no code at all, which
repeat doses of other rows. Added up with the rest, they inflate the
national total by 12% to 69%. Without them the totals are those of
TabNet, which itself adds code 75 in 2004, 2005, 2009 and 2012.

The 2019 files stop in May: DATASUS has not updated them since. For the
whole year, and for later corrections to 2017 and 2018, use TabNet.

## Example: coverage trends over time

\
`# coverage data for Sao Paulo, 2015-2019`\
`sp_cov`` ``<-`` `[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(`\
`  year ``=`` ``2015``:``2019``,`\
`  type ``=`` ``"CPNI"``,`\
`  uf ``=`` ``"SP"`\
`)`\
\
`# BCG coverage of the state by year: doses over target population. The mean`\
`# of COBERT would give a small town the weight of the capital`\
`sp_cov`` ``|>`\
`  `[`filter`](https://dplyr.tidyverse.org/reference/filter.html)`(``IMUNO`` ``==`` ``"072"``)`` ``|>`\
`  `[`group_by`](https://dplyr.tidyverse.org/reference/group_by.html)`(``year``)`` ``|>`\
`  `[`summarize`](https://dplyr.tidyverse.org/reference/summarise.html)`(`\
`    coverage ``=`` ``100`` ``*`` `[`sum`](https://rdrr.io/r/base/sum.html)`(``QT_DOSE``, na.rm ``=`` ``TRUE``)`` ``/`` `[`sum`](https://rdrr.io/r/base/sum.html)`(``POP``, na.rm ``=`` ``TRUE``)``,`\
`    .groups ``=`` ``"drop"`\
`  ``)`

## Example: individual-level analysis (2020+)

\
`# vaccinations in Acre, January 2024`\
`ac_jan`` ``<-`` `[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2024``, uf ``=`` ``"AC"``, month ``=`` ``1``)`\
\
`# vaccines administered`\
`ac_jan`` ``|>`\
`  `[`count`](https://dplyr.tidyverse.org/reference/count.html)`(``ds_vacina``, sort ``=`` ``TRUE``)`\
\
`# doses by sex`\
`ac_jan`` ``|>`\
`  `[`count`](https://dplyr.tidyverse.org/reference/count.html)`(``tp_sexo_paciente``)`\
\
`# age distribution`\
`ac_jan`` ``|>`\
`  `[`mutate`](https://dplyr.tidyverse.org/reference/mutate.html)`(``age ``=`` `[`as.integer`](https://rdrr.io/r/base/integer.html)`(``nu_idade_paciente``)``)`` ``|>`\
`  `[`filter`](https://dplyr.tidyverse.org/reference/filter.html)`(``!`[`is.na`](https://rdrr.io/r/base/NA.html)`(``age``)``)`` ``|>`\
`  `[`mutate`](https://dplyr.tidyverse.org/reference/mutate.html)`(``age_group ``=`` `[`cut`](https://rdrr.io/r/base/cut.html)`(``age``,`\
`                         breaks ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``0``, ``5``, ``12``, ``18``, ``30``, ``60``, ``Inf``)``,`\
`                         right ``=`` ``FALSE``)``)`` ``|>`\
`  `[`count`](https://dplyr.tidyverse.org/reference/count.html)`(``age_group``)`

## Mixed year requests

When requesting years that span both eras (e.g., 2019 and 2024),
[`sipni_data()`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)
fetches each era and combines the results. Note that column names and
structure differ between eras:

\
`# aggregated (2019) + microdata (2024)`\
`mixed`` ``<-`` `[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``2019``, ``2024``)``, uf ``=`` ``"AC"``, month ``=`` ``1``)`\
\
`# aggregated (UPPERCASE) and microdata columns are combined`\
`# with NAs where columns don't overlap`\
[`names`](https://rdrr.io/r/base/names.html)`(``mixed``)`

## Lazy evaluation over the mirror

With `lazy = TRUE` and the default source,
[`sipni_data()`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)
returns the **remote** arrow dataset — dplyr verbs are pushed down to R2
and only the partitions your query touches are transferred. In this mode
the partition columns keep the bucket layout names (`ano`, `mes`, `uf`,
as strings):

\
`ds`` ``<-`` `[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2019``, uf ``=`` ``"AC"``, lazy ``=`` ``TRUE``)`\
`ds`` ``|>`\
`  `[`filter`](https://dplyr.tidyverse.org/reference/filter.html)`(``IMUNO`` ``==`` ``"02"``)`` ``|>``   ``# data code 02 = BCG (see sipni_dictionary)`\
`  `[`select`](https://dplyr.tidyverse.org/reference/select.html)`(``MUNIC``, ``DOSE``, ``QT_DOSE``)`` ``|>`\
`  `[`collect`](https://dplyr.tidyverse.org/reference/compute.html)`(``)`

## Download tips

- Aggregates (1994–2019) read from the mirror in seconds.
- Microdata months for large UFs (SP, MG) hold millions of rows — start
  with a single month and UF, or use `lazy = TRUE` and aggregate before
  [`collect()`](https://dplyr.tidyverse.org/reference/compute.html).
- Results are cached locally per partition: a second request for the
  same year/month/UF is served from disk.
- If you pin `source = "datasus"` for 2020+, each month is a national
  download of 1 to 2 GB.
- The two exports of the Ministry disagree in two months of 2025. In May
  the JSON, which the mirror copies, has 5.9 million doses and the CSV
  has 32.7 million; in October the CSV has 10.0 million and the JSON
  13.3 million. The missing rows are spread evenly over states and days.
  [`sipni_data()`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)
  warns about them until the Ministry republishes the files.

## Smart type parsing

\
`# parsed types (default)`\
`ac`` ``<-`` `[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2019``, uf ``=`` ``"AC"``)`\
[`class`](https://rdrr.io/r/base/class.html)`(``ac``$``QT_DOSE``)``  ``# integer`\
\
`# raw character columns, exactly as published`\
`ac_raw`` ``<-`` `[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2019``, uf ``=`` ``"AC"``, parse ``=`` ``FALSE``)`

## Cache management

Downloaded data is cached locally for faster future access:

\
`# check cache status`\
[`sipni_cache_status`](https://sidneybissoli.github.io/healthbR/reference/sipni_cache_status.md)`(``)`\
\
`# clear cache if needed`\
[`sipni_clear_cache`](https://sidneybissoli.github.io/healthbR/reference/sipni_clear_cache.md)`(``)`

## Additional resources

- [healthbr-data](https://github.com/SidneyBissoli/healthbr-data) — the
  mirror’s pipelines, reproducibility policy and dataset documentation
- OpenDataSUS (`dadosabertos.saude.gov.br`)
- [Census
  vignette](https://sidneybissoli.github.io/healthbR/articles/censo-denominadores.md)
  for population denominators
