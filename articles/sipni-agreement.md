# SI-PNI microdata and the official tabulations

This page compares the individual records of vaccination from 2020 on,
which
[`sipni_data()`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)
returns, with what the Ministry of Health publishes from the same
system. In the tables, **100 means the same number of doses**; 95 means
that the microdata have 5% fewer doses than the official source.

- **From 2021 on**, the reference is the Ministry’s [vaccination
  panel](https://infoms.saude.gov.br/extensions/SEIDIGI_DEMAS_VACINACAO_CALENDARIO_NACIONAL_OCORRENCIA/index.html).
  The microdata agree with it to within about 2% in almost every state
  and vaccine. In 2021 and 2022 the panel has only COVID-19 vaccines.
- **For the other vaccines in 2020 to 2022**, the reference is
  [TabNet](http://tabnet.datasus.gov.br/cgi/dhdat.exe?bd_pni/dpnibr.def).
  The microdata do **not** agree with it.

Doses copied from a vaccination card (`co_origem_registro == "01"`) are
left out, as the panel does by default. States are those of the health
facility. The numbers are from 19 December 2026, and the Ministry
revises both sides.

## Months that are incomplete at the Ministry

| Month | What is missing | Alternative |
|----|----|----|
| June 2020 | about half of the doses, judging by TabNet | none: the JSON and the CSV files are both short |
| December 2020 | about half of the doses, judging by TabNet | none |
| August 2021 | 39% of the COVID-19 doses of the panel | none |
| May 2025 | 82% of the doses, in the JSON files and the mirror | the CSV: `source = "datasus"` |
| October 2025 | a quarter of the doses, only in the CSV files | the mirror, which is the default |

In each of them the doses are missing in every state.
[`sipni_data()`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)
warns when it reads one. **The tables by state and vaccine leave out
June and December 2020, August 2021, May 2025 and December 2026** (the
month in progress) on both sides, so that they show the other
differences.

## Compared with the panel

### By state, vaccines other than COVID-19

| state |  2023 |  2024 |  2025 |  2026 |
|:------|------:|------:|------:|------:|
| AC    | 100.4 | 100.4 | 100.2 |  99.9 |
| AL    | 101.2 | 101.0 | 100.7 | 100.0 |
| AM    | 100.8 | 100.6 | 100.5 | 100.0 |
| AP    | 100.7 | 100.5 | 100.5 | 100.0 |
| BA    | 100.7 | 100.4 | 100.2 | 100.0 |
| CE    | 100.6 | 100.6 | 100.6 | 100.0 |
| DF    | 101.2 | 100.7 | 100.6 | 100.0 |
| ES    | 100.1 | 100.1 | 100.0 | 100.0 |
| GO    | 100.7 | 100.3 | 100.6 | 100.0 |
| MA    | 101.0 | 100.6 | 100.5 | 100.0 |
| MG    | 100.3 | 100.3 | 100.6 | 100.0 |
| MS    | 100.6 | 100.6 | 100.6 | 100.0 |
| MT    | 100.7 | 100.6 | 100.4 |  99.9 |
| PA    | 100.5 | 100.3 | 100.4 | 100.0 |
| PB    | 101.1 | 100.9 | 100.9 | 100.0 |
| PE    | 101.1 | 101.4 | 101.4 | 100.0 |
| PI    | 100.8 | 100.4 | 100.3 | 100.0 |
| PR    | 100.3 | 100.3 |  95.9 | 100.0 |
| RJ    | 101.5 | 100.6 | 100.5 |  99.6 |
| RN    | 100.5 | 100.6 | 100.4 | 100.0 |
| RO    | 100.7 | 101.1 | 101.7 |  99.8 |
| RR    | 101.8 | 100.8 | 101.2 | 100.1 |
| RS    | 102.0 | 102.1 | 100.9 | 100.8 |
| SC    | 100.4 | 100.4 | 100.6 | 100.1 |
| SE    | 100.7 | 100.9 | 100.4 | 100.1 |
| SP    |  99.8 | 100.2 |  99.9 | 100.0 |
| TO    | 100.9 | 100.5 | 100.8 | 100.1 |

Paraná in 2025 is the exception, with 95.9%. So it is for COVID-19,
below, with 87.7%.

### By state, COVID-19 vaccines

| state |  2021 |  2022 |  2023 |  2024 |  2025 |  2026 |
|:------|------:|------:|------:|------:|------:|------:|
| AC    | 100.0 | 100.1 | 100.1 | 100.2 | 100.4 |  99.8 |
| AL    | 100.0 | 100.0 | 100.0 | 100.2 | 100.7 |  99.9 |
| AM    | 100.1 | 100.0 | 100.1 |  99.9 | 100.2 |  99.9 |
| AP    | 100.1 | 100.1 | 100.3 | 100.0 | 100.3 |  99.9 |
| BA    | 100.3 | 100.1 | 100.1 | 100.3 | 100.1 |  99.9 |
| CE    | 101.4 | 100.1 | 100.2 | 100.2 | 100.3 | 100.0 |
| DF    | 100.0 | 100.0 | 100.0 | 100.1 | 100.9 | 100.0 |
| ES    | 100.1 | 100.4 | 102.9 | 100.0 | 100.0 | 100.0 |
| GO    | 100.0 | 100.0 | 100.1 | 100.4 | 100.8 | 100.0 |
| MA    | 100.1 | 100.1 | 100.2 | 100.4 | 100.4 |  99.4 |
| MG    | 100.1 | 100.1 | 100.0 | 100.7 | 100.4 |  99.8 |
| MS    | 100.2 | 100.1 | 100.2 | 100.5 |  99.9 |  99.9 |
| MT    | 100.2 | 100.2 | 100.1 | 100.7 | 100.9 |  99.5 |
| PA    | 100.1 | 100.1 | 100.1 | 100.4 | 100.3 |  99.9 |
| PB    | 100.4 | 100.2 | 100.3 | 101.0 | 100.6 |  99.8 |
| PE    | 100.1 | 101.0 | 100.4 | 100.6 | 100.7 | 100.0 |
| PI    | 100.1 | 100.1 | 100.1 | 100.3 | 100.3 | 100.0 |
| PR    | 100.1 | 100.0 | 100.0 | 100.2 |  87.7 | 100.0 |
| RJ    | 100.1 | 100.0 | 100.0 | 100.1 | 100.6 |  99.1 |
| RN    | 100.7 | 100.5 | 100.3 | 100.5 | 100.7 | 100.0 |
| RO    | 100.1 | 100.1 | 100.1 | 100.7 | 105.7 |  99.8 |
| RR    | 100.1 | 100.1 | 100.0 | 100.2 | 100.7 |  99.9 |
| RS    | 100.1 | 100.4 | 100.7 | 100.7 | 100.4 | 101.2 |
| SC    | 100.6 | 100.4 | 100.2 | 101.5 | 100.3 | 100.0 |
| SE    | 100.1 | 100.1 | 100.3 | 100.2 | 100.1 | 100.0 |
| SP    | 100.1 | 100.0 | 100.0 | 100.0 | 100.1 |  99.7 |
| TO    | 100.1 | 100.0 | 100.1 | 100.1 |  99.9 | 100.0 |

### By vaccine

Vaccines with at least 100,000 doses in the panel in some year, under
the panel’s abbreviations. A blank cell is a year with fewer than 1,000
doses.

| code | vaccine              |  2021 |  2022 |  2023 |  2024 |  2025 |  2026 |
|-----:|:---------------------|------:|------:|------:|------:|------:|------:|
|   87 | COV-19 PFIZER-COMIRN | 100.1 | 100.1 | 100.2 | 100.2 | 100.4 |  99.9 |
|   85 | COV-19 AST/FIO-CVISH | 100.2 | 100.1 | 100.1 |       |       |       |
|   86 | COV-19 SINO/BUTAN-CO | 100.3 | 100.1 | 100.2 | 100.2 | 101.5 |  99.8 |
|   88 | COV19-Ad26           | 100.1 | 100.4 | 100.1 |       |       |       |
|   89 | COV-19 AST-ChAdOx1-S | 100.2 | 100.3 | 101.3 |       |       |       |
|   98 | COVID-19 SINOVAC     | 100.0 | 100.0 | 100.0 | 100.2 |       |       |
|   99 | COV19-RNAm-PED       |  99.9 | 100.1 | 100.1 | 100.2 |  99.4 |  99.7 |
|  103 | COVID-19 PFIZER - BI | 100.0 | 100.0 | 100.2 | 100.5 |  99.4 |  98.9 |
|  102 | COVID-19 PFIZER-\<5a |       | 100.0 | 100.2 | 100.7 | 100.2 |  99.9 |
|   33 | INF3                 |       |       |  99.0 | 100.1 |  99.9 | 100.1 |
|   25 | dT                   |       |       | 100.3 | 100.4 |  99.9 | 100.0 |
|   41 | MenC                 |       |       | 100.7 | 100.9 | 100.0 | 100.0 |
|    9 | HB                   |       |       | 100.9 | 101.5 | 101.0 | 100.0 |
|   14 | VFA                  |       |       | 100.4 | 100.5 | 100.0 | 100.0 |
|   42 | Penta                |       |       | 101.5 | 101.2 | 100.2 | 100.0 |
|   26 | VPC10                |       |       | 101.3 | 101.1 | 100.3 | 100.1 |
|   22 | VIP                  |       |       | 101.6 | 101.1 | 100.1 | 100.0 |
|   24 | SCR                  |       |       | 100.5 | 100.5 | 100.0 | 100.0 |
|   67 | HPV4                 |       |       | 100.3 | 100.2 |  99.8 | 100.0 |
|   46 | DTP                  |       |       | 100.6 | 100.5 |  99.9 | 100.0 |
|   28 | VOPb                 |       |       | 100.4 | 100.4 |  97.7 |       |
|   45 | ROTA                 |       |       | 101.5 | 101.3 | 100.2 | 100.0 |
|   34 | VZ                   |       |       | 100.5 | 100.5 | 100.4 |  99.9 |
|   74 | MenACWY              |       |       | 100.2 | 100.3 | 100.0 |  99.9 |
|   55 | HAinf                |       |       | 100.5 | 100.5 |  99.8 | 100.0 |
|   57 | dTpa                 |       |       | 100.2 | 100.3 | 100.1 | 100.0 |
|   15 | BCG                  |       |       | 104.1 | 105.7 | 105.1 | 100.2 |
|   37 | VR                   |       |       | 100.2 | 100.2 | 100.2 | 100.0 |
|   77 | INF4                 |       |       |  99.6 |  98.8 |  98.9 | 100.0 |
|   59 | VPC13                |       |       |  99.7 | 100.2 | 100.3 | 100.0 |
|   21 | VPP23                |       |       | 100.1 | 100.0 |  99.9 | 100.0 |
|   78 | MenB                 |       |       |  99.3 |  99.8 |  99.6 |  99.8 |
|   56 | SCRV                 |       |       | 100.2 | 100.5 |  99.7 | 100.0 |
|   43 | Hexa acelular        |       |       | 100.4 | 101.1 | 100.8 | 100.0 |
|   65 | ROTA5                |       |       |  98.9 | 100.0 |  99.9 |  99.8 |
|  101 | VHZR                 |       |       |  99.5 |  99.4 |  98.2 |  99.8 |
|   17 | Hib                  |       |       | 100.2 | 100.4 | 100.6 |  99.9 |
|   29 | Penta acelular       |       |       |  99.3 |  99.3 |  99.2 |  99.7 |
|   93 | HPV9                 |       |       |  99.8 | 100.0 |  97.5 |  99.7 |
|  106 | VPC15                |       |       |  97.3 |  99.7 |  99.9 |  99.9 |
|   83 | HAad                 |       |       | 100.1 | 100.2 | 100.5 | 100.0 |
|  104 | DNG                  |       |       |  99.2 | 100.1 | 102.1 | 100.0 |
|   82 | Dengue               |       |       |  99.4 | 100.0 |  99.7 |  99.8 |
|  112 | COVID19 SERUM/ZALIKA |       |       |  99.9 | 100.4 |  99.3 | 100.0 |
|   97 | COVID-19 MOD-SPIK    |       |       |       | 100.1 |  96.2 | 100.0 |
|  107 | VPC20                |       |       |       |  98.6 |  99.4 |  99.9 |
|  108 | VVSR-Rec             |       |       |       |  98.2 | 101.8 | 100.0 |
|   36 | SR                   |       |       |       |       |  99.0 | 100.1 |
|  115 | NIRSEVIMABE 0,5ml    |       |       |       |       |  86.6 |  99.8 |

### Why the microdata have slightly more

Some doses are recorded twice. In January 2024, one row per patient,
vaccine and type of dose gives the number of the panel to within 0.03%
in Acre, Pernambuco and Rio Grande do Sul. In Espírito Santo the same
rule gives 99.8%, and we do not know why. BCG has the largest excess, 4%
to 6% until 2025.

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`dplyr`](https://dplyr.tidyverse.org)`)`\
\
[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2024``, month ``=`` ``1``, uf ``=`` ``"AC"``)`` ``|>`\
`  `[`filter`](https://dplyr.tidyverse.org/reference/filter.html)`(``co_origem_registro`` ``!=`` ``"01"`` ``|`` `[`is.na`](https://rdrr.io/r/base/NA.html)`(``co_origem_registro``)``)`` ``|>`\
`  `[`distinct`](https://dplyr.tidyverse.org/reference/distinct.html)`(``co_paciente``, ``co_vacina``, ``co_dose_vacina``, .keep_all ``=`` ``TRUE``)`` ``|>`\
`  `[`count`](https://dplyr.tidyverse.org/reference/count.html)`(``co_vacina``, ``ds_nome``, sort ``=`` ``TRUE``)`

## Compared with TabNet, 2020 to 2022

### By state, without COVID-19 and influenza

| state | 2020 |  2021 |  2022 |
|:------|-----:|------:|------:|
| AC    | 60.0 |  91.0 |  95.9 |
| AL    | 86.7 |  92.9 |  90.1 |
| AM    | 82.6 |  86.7 |  87.7 |
| AP    | 67.5 |  84.8 |  90.1 |
| BA    | 81.0 |  94.4 |  96.0 |
| CE    | 72.0 |  91.3 |  96.7 |
| DF    | 96.0 |  96.5 |  95.4 |
| ES    | 88.6 |  96.6 | 124.8 |
| GO    | 75.2 |  95.2 |  97.3 |
| MA    | 78.7 |  89.0 |  95.0 |
| MG    | 93.5 |  95.3 | 102.6 |
| MS    | 97.2 | 100.8 | 101.0 |
| MT    | 97.7 | 101.9 | 103.1 |
| PA    | 74.2 |  90.6 |  93.2 |
| PB    | 74.8 |  87.0 |  89.2 |
| PE    | 81.8 |  86.7 |  85.6 |
| PI    | 84.7 |  88.3 |  86.7 |
| PR    | 99.6 | 103.1 | 107.0 |
| RJ    | 84.3 |  89.9 |  92.2 |
| RN    | 88.5 |  96.6 |  96.5 |
| RO    | 93.9 | 101.1 |  98.4 |
| RR    | 85.9 |  96.3 | 106.3 |
| RS    | 85.9 |  98.8 |  96.9 |
| SC    | 90.5 | 101.4 | 107.3 |
| SE    | 93.1 |  96.9 | 101.6 |
| SP    | 88.1 |  95.2 | 105.3 |
| TO    | 92.5 |  97.2 |  96.8 |

### By vaccine

TabNet and the microdata name vaccines differently. `codes` has the
values of `co_vacina` that we matched to each name of TabNet.

| codes    | vaccine                  |  2020 |    2021 |    2022 |
|:---------|:-------------------------|------:|--------:|--------:|
| 24       | MMR                      |  93.2 |    90.1 |    94.5 |
| 25 57    | dT and dTpa              |  81.4 |    92.9 |    96.4 |
| 14       | Yellow fever             |  80.0 |    92.4 |    92.9 |
| 41       | Meningococcal C          |  78.3 |    92.7 |   115.0 |
| 42       | Pentavalent (DTP+HB+Hib) |  74.7 |    89.3 |    89.5 |
| 22       | Polio, inactivated       |  75.3 |    89.6 |    90.1 |
| 26       | Pneumococcal 10          |  77.1 |    92.1 |    95.3 |
| 9        | Hepatitis B              | 148.4 |   148.8 |   142.6 |
| 46       | DTP                      |  81.7 |    91.0 |    94.9 |
| 67       | HPV                      |  79.0 |    93.6 |    97.0 |
| 28       | Polio, oral              | 125.8 |    95.9 |   133.0 |
| 45       | Rotavirus, monovalent    |  74.8 |    89.0 |    92.4 |
| 34       | Varicella                |  80.9 |    94.4 |   101.3 |
| 55       | Hepatitis A, child       |  78.1 |    91.4 |    95.4 |
| 15       | BCG                      |  41.9 |    44.9 |    40.1 |
| 33       | Influenza                | 621.9 | 1,386.3 | 1,942.5 |
| 74       | Meningococcal ACWY       |  95.4 |    97.5 |   106.4 |
| 56       | MMRV                     |  77.6 |    94.2 |    88.0 |
| 21       | Pneumococcal 23          |  74.6 |    94.0 |    84.4 |
| 78       | Meningococcal B          |  22.2 |    27.0 |    10.0 |
| 37 18 92 | Rabies                   | 251.8 |   375.9 |   435.3 |
| 59       | Pneumococcal 13          |  47.8 |   110.2 |    98.9 |
| 43       | Hexavalent               |  21.8 |    28.8 |    22.6 |
| 65       | Rotavirus, pentavalent   |  18.8 |    23.6 |    10.3 |

TabNet has little influenza in these years, which explains the very high
percentages. We do not know why the microdata have more hepatitis B,
rabies and oral polio, or fewer BCG, meningococcal B, hexavalent and
pentavalent rotavirus vaccines.

## Download

The doses of both sides are in these files:

- [Panel, by
  month](https://sidneybissoli.github.io/healthbR/sipni-agreement/panel-by-month.csv),
  with the incomplete months
- [Panel, by
  state](https://sidneybissoli.github.io/healthbR/sipni-agreement/panel-by-state.csv)
- [Panel, by
  vaccine](https://sidneybissoli.github.io/healthbR/sipni-agreement/panel-by-vaccine.csv),
  every vaccine
- [TabNet, by
  state](https://sidneybissoli.github.io/healthbR/sipni-agreement/tabnet-by-state.csv)
- [TabNet, by
  vaccine](https://sidneybissoli.github.io/healthbR/sipni-agreement/tabnet-by-vaccine.csv)
