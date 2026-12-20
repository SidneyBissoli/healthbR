# healthbR

[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
[![CRAN
status](https://www.r-pkg.org/badges/version/healthbR)](https://CRAN.R-project.org/package=healthbR)
[![R-CMD-check](https://github.com/SidneyBissoli/healthbR/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/SidneyBissoli/healthbR/actions/workflows/R-CMD-check.yaml)
[![Codecov test
coverage](https://codecov.io/gh/SidneyBissoli/healthbR/graph/badge.svg)](https://app.codecov.io/gh/SidneyBissoli/healthbR)

🇺🇸 [Read in
English](https://github.com/SidneyBissoli/healthbR/blob/main/README.md)

## Visão geral

O healthbR dá acesso fácil, direto do R, aos dados públicos de saúde do
Brasil: os sistemas de microdados do DATASUS (mortalidade no SIM,
nascidos vivos no SINASC, internações no SIH, produção ambulatorial no
SIA, agravos de notificação no SINAN, estabelecimentos no CNES,
vacinação no SI-PNI), os inquéritos do IBGE e do Ministério da Saúde
(VIGITEL, PNS, PNAD Contínua, POF, Censo) e as agências reguladoras
(ANS, ANVISA). O pacote baixa, guarda em cache e processa os dados das
fontes oficiais, e devolve tibbles limpos e prontos para análise, nas
convenções do tidyverse.

> **Projeto independente.** O healthbR não tem vínculo com o Ministério
> da Saúde, o DATASUS, o IBGE, a ANS ou a ANVISA nem é endossado por
> eles. Os dados são desses órgãos, como eles os publicam.

Se você já usa o
[microdatasus](https://CRAN.R-project.org/package=microdatasus) ou o
[read.dbc](https://github.com/danicat/read.dbc) (ou o PySUS, em Python)
para o DATASUS, veja [healthbR, microdatasus and
read.dbc](https://sidneybissoli.github.io/healthbR/articles/healthbr-vs-microdatasus.html)
(em inglês) – uma comparação medida dos três sobre os mesmos arquivos: o
que cada um devolve, com que velocidade, as mesmas tarefas lado a lado,
e o espelho Parquet lido sem pacote nenhum.

### Inquéritos (IBGE / Ministério da Saúde)

| Módulo | Descrição | Anos |
|----|----|----|
| **VIGITEL** | Vigilância de Fatores de Risco e Proteção para Doenças Crônicas por Inquérito Telefônico | 2006–2024 |
| **PNS** | Pesquisa Nacional de Saúde (microdados + API do SIDRA) | 2013, 2019 |
| **PNAD Contínua** | Pesquisa Nacional por Amostra de Domicílios Contínua | 2012–2024 |
| **POF** | Pesquisa de Orçamentos Familiares (segurança alimentar, consumo, antropometria) | 2002–2025 |
| **Censo** | Denominadores populacionais pela API do SIDRA | 1970–2022 |

### DATASUS (FTP do Ministério da Saúde)

| Módulo | Descrição | Granularidade | Anos |
|----|----|----|----|
| **SIM** | Sistema de Informações sobre Mortalidade (óbitos, óbitos fetais) | Anual/UF | 1979–2024 |
| **SINASC** | Sistema de Informações sobre Nascidos Vivos | Anual/UF | 1994–2024 |
| **SIH** | Sistema de Informações Hospitalares (internações) | Mensal/UF | 1992–2026 |
| **SIA** | Sistema de Informações Ambulatoriais (14 tipos de arquivo; só PA antes de 2008) | Mensal/UF | 1994–2026 |
| **SINAN** | Sistema de Informação de Agravos de Notificação (57 agravos) | Anual/Nacional | 1999–2026 |
| **CNES** | Cadastro Nacional de Estabelecimentos de Saúde (13 tipos de arquivo) | Mensal/UF | 2005–2026 |
| **SI-PNI** | Programa Nacional de Imunizações (agregados 1994–2019, microdados 2020+; servido pelo espelho R2 do healthbr-data, com recurso automático ao DATASUS) | Anual ou Mensal/UF | 1994–2026 |

Os módulos do DATASUS baixam arquivos `.dbc` (DBF comprimido) e os
descomprimem internamente com código C embarcado – sem dependência
externa. O SIH e o SI-PNI leem por padrão do espelho Parquet do
[healthbr-data](https://github.com/SidneyBissoli/healthbr-data)
(idêntico byte a byte aos arquivos do Ministério, com proveniência por
arquivo: URL de origem, MD5, instante) e recorrem ao FTP quando ele
falha.

### Atenção Primária e agências reguladoras

| Módulo | Fonte | Descrição | Anos |
|----|----|----|----|
| **SISAB** | API REST do Ministério da Saúde | Indicadores de cobertura da Atenção Primária (APS, saúde bucal, agentes comunitários, Plano Nacional de Saúde) | 2007–hoje |
| **ANS** | Portal de Dados Abertos da ANS | Beneficiários da saúde suplementar, reclamações de consumidores, demonstrações contábeis | 2007–hoje |
| **ANVISA** | Portal de Dados Abertos da ANVISA | Registros de produtos, farmacovigilância, hemovigilância, tecnovigilância, SNGPC | retrato + 2014–hoje |

## healthbR, microdatasus e read.dbc

Três caminhos em R leem os microdados do DATASUS, em camadas diferentes:
o read.dbc lê um arquivo `.dbc` que você baixou, o microdatasus baixa e
rotula, o healthbR baixa, guarda em cache e tipa. Medido em 2026-10-14
(healthbR 0.4.0.9000, microdatasus 3.0.0, read.dbc 1.2.0) e detalhado na
vinheta [healthbR, microdatasus and
read.dbc](https://sidneybissoli.github.io/healthbR/articles/healthbr-vs-microdatasus.html)
(em inglês):

|  | healthbR | microdatasus | read.dbc |
|----|----|----|----|
| Sistemas do DATASUS | SIM, SINASC, SIH, SIA, SINAN (57 agravos), CNES, SI-PNI | SIM, SINASC, SIH, SIA, SINAN (8 agravos), CNES | qualquer `.dbc` que você baixar |
| Além do DATASUS | VIGITEL, PNS, PNAD Contínua, POF, Censo, SISAB, ANS, ANVISA | SIGTAP, CADGER e tabelas de municípios | – |
| Leitor de `.dbc` | C embarcado (blast) | o mesmo código, adaptado do healthbR na 3.0.0 | C próprio; também grava `.dbc` |
| Códigos | mantidos como códigos; tipados (`Date`, inteiro, double); rótulos por `*_dictionary()` | trocados por rótulos em `process_*()`; todas as colunas character | como o DBF os declara |
| Fonte | espelho Parquet do healthbr-data com proveniência (SIH, SI-PNI); FTP nos demais | FTP do DATASUS | – |
| Lazy / cache | `lazy = TRUE` (arrow ou duckdb), cache Parquet local | nenhum | nenhum |
| No CRAN | sim | sim | arquivado em 2025-12-14 |
| SIH-SP 2023-01, do zero | 7,7 s (espelho) | 18,0 s | 9,7 s (com o download) |

As mesmas linhas e registros nos três, em todo arquivo comparado. Cada
um serve a um fluxo de trabalho diferente; a vinheta diz qual.

## Instalação

Do CRAN:

\
[`install.packages`](https://rdrr.io/r/utils/install.packages.html)`(``"healthbR"``)`

A versão de desenvolvimento, do GitHub:

\
`# install.packages("pak")`\
`pak``::`[`pak`](https://pak.r-lib.org/reference/pak.html)`(``"SidneyBissoli/healthbR"``)`

## Início rápido

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`healthbR`](https://github.com/SidneyBissoli/healthbR)`)`\
\
`# todas as fontes de dados disponíveis`\
[`list_sources`](https://sidneybissoli.github.io/healthbR/reference/list_sources.md)`(``)`

### Módulos do DATASUS

Todos os módulos do DATASUS seguem a mesma API: `*_years()`, `*_info()`,
`*_variables()`, `*_dictionary()`, `*_data()`, `*_cache_status()`,
`*_clear_cache()`.

\
`# mortalidade -- óbitos no Acre, 2022`\
`obitos`` ``<-`` `[`sim_data`](https://sidneybissoli.github.io/healthbR/reference/sim_data.md)`(``year ``=`` ``2022``, uf ``=`` ``"AC"``)`\
\
`# filtrar pela causa do óbito (prefixo da CID-10)`\
`obitos_cardio`` ``<-`` `[`sim_data`](https://sidneybissoli.github.io/healthbR/reference/sim_data.md)`(``year ``=`` ``2022``, uf ``=`` ``"AC"``, cause ``=`` ``"I"``)`\
\
`# nascidos vivos no Acre, 2022`\
`nascimentos`` ``<-`` `[`sinasc_data`](https://sidneybissoli.github.io/healthbR/reference/sinasc_data.md)`(``year ``=`` ``2022``, uf ``=`` ``"AC"``)`\
\
`# internações no Acre, janeiro de 2022`\
`internacoes`` ``<-`` `[`sih_data`](https://sidneybissoli.github.io/healthbR/reference/sih_data.md)`(``year ``=`` ``2022``, month ``=`` ``1``, uf ``=`` ``"AC"``)`\
\
`# filtrar pelo diagnóstico (prefixo da CID-10)`\
`intern_resp`` ``<-`` `[`sih_data`](https://sidneybissoli.github.io/healthbR/reference/sih_data.md)`(``year ``=`` ``2022``, month ``=`` ``1``, uf ``=`` ``"AC"``, diagnosis ``=`` ``"J"``)`\
\
`# produção ambulatorial no Acre, janeiro de 2022`\
`ambulatorial`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(``year ``=`` ``2022``, month ``=`` ``1``, uf ``=`` ``"AC"``)`\
\
`# outro tipo de arquivo (ex.: medicamentos de alto custo)`\
`medicamentos`` ``<-`` `[`sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)`(``year ``=`` ``2022``, month ``=`` ``1``, uf ``=`` ``"AC"``, type ``=`` ``"AM"``)`

### Outros módulos do DATASUS

\
`# notificações de agravos -- dengue, 2022`\
`dengue`` ``<-`` `[`sinan_data`](https://sidneybissoli.github.io/healthbR/reference/sinan_data.md)`(``year ``=`` ``2022``, disease ``=`` ``"DENG"``)`\
\
`# estabelecimentos de saúde no Acre, janeiro de 2023`\
`cnes`` ``<-`` `[`cnes_data`](https://sidneybissoli.github.io/healthbR/reference/cnes_data.md)`(``year ``=`` ``2023``, month ``=`` ``1``, uf ``=`` ``"AC"``)`\
\
`# vacinação -- Acre (espelho R2 por padrão, DATASUS como recurso)`\
`vacinas`` ``<-`` `[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2019``, uf ``=`` ``"AC"``)`\
`micro`` ``<-`` `[`sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)`(``year ``=`` ``2024``, uf ``=`` ``"AC"``, month ``=`` ``1``)`

### Módulos de inquéritos

\
`# inquérito telefônico VIGITEL`\
`vigitel`` ``<-`` `[`vigitel_data`](https://sidneybissoli.github.io/healthbR/reference/vigitel_data.md)`(``year ``=`` ``2024``)`\
\
`# Pesquisa Nacional de Saúde`\
`pns`` ``<-`` `[`pns_data`](https://sidneybissoli.github.io/healthbR/reference/pns_data.md)`(``year ``=`` ``2019``)`\
\
`# PNAD Contínua`\
`pnadc`` ``<-`` `[`pnadc_data`](https://sidneybissoli.github.io/healthbR/reference/pnadc_data.md)`(``year ``=`` ``2023``, quarter ``=`` ``1``)`\
\
`# Pesquisa de Orçamentos Familiares`\
`pof`` ``<-`` `[`pof_data`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md)`(``year ``=`` ``"2017-2018"``, register ``=`` ``"morador"``)`\
\
`# população do Censo`\
`pop`` ``<-`` `[`censo_populacao`](https://sidneybissoli.github.io/healthbR/reference/censo_populacao.md)`(``year ``=`` ``2022``, territorial_level ``=`` ``"state"``)`

### Atenção Primária e agências reguladoras

\
`# SISAB -- cobertura da Atenção Primária por UF, janeiro de 2024`\
`sisab`` ``<-`` `[`sisab_data`](https://sidneybissoli.github.io/healthbR/reference/sisab_data.md)`(``year ``=`` ``2024``, month ``=`` ``1``)`\
\
`# ANS -- beneficiários de planos de saúde no Acre, dezembro de 2023`\
`ans`` ``<-`` `[`ans_data`](https://sidneybissoli.github.io/healthbR/reference/ans_data.md)`(``year ``=`` ``2023``, month ``=`` ``12``, uf ``=`` ``"AC"``)`\
\
`# ANVISA -- medicamentos registrados`\
`med`` ``<-`` `[`anvisa_data`](https://sidneybissoli.github.io/healthbR/reference/anvisa_data.md)`(``type ``=`` ``"medicines"``)`

### Explorar variáveis e dicionários

\
`# variáveis de qualquer módulo`\
[`sim_variables`](https://sidneybissoli.github.io/healthbR/reference/sim_variables.md)`(``)`\
[`sia_variables`](https://sidneybissoli.github.io/healthbR/reference/sia_variables.md)`(``search ``=`` ``"sexo"``)`\
[`sinan_diseases`](https://sidneybissoli.github.io/healthbR/reference/sinan_diseases.md)`(``search ``=`` ``"dengue"``)`\
\
`# dicionário de dados com os rótulos das categorias`\
[`sim_dictionary`](https://sidneybissoli.github.io/healthbR/reference/sim_dictionary.md)`(``"SEXO"``)`\
[`sia_dictionary`](https://sidneybissoli.github.io/healthbR/reference/sia_dictionary.md)`(``"PA_RACACOR"``)`

## Downloads em paralelo

Para baixar vários arquivos (vários anos, meses ou UFs), dá para
acelerar os downloads com processamento paralelo. Instale o `furrr` e o
`future` e defina um plano paralelo antes de chamar qualquer função
`*_data()`:

\
[`install.packages`](https://rdrr.io/r/utils/install.packages.html)`(`[`c`](https://rdrr.io/r/base/c.html)`(``"furrr"``, ``"future"``)``)`\
\
[`library`](https://rdrr.io/r/base/library.html)`(`[`future`](https://future.futureverse.org)`)`\
[`plan`](https://future.futureverse.org/reference/plan.html)`(``multisession``, workers ``=`` ``4``)`\
\
`# baixa 4 UFs em paralelo`\
`df`` ``<-`` `[`sih_data`](https://sidneybissoli.github.io/healthbR/reference/sih_data.md)`(``year ``=`` ``2022``, month ``=`` ``1``:``6``, uf ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"SP"``, ``"RJ"``, ``"MG"``, ``"BA"``)``)`\
\
`# volta ao sequencial ao terminar`\
[`plan`](https://future.futureverse.org/reference/plan.html)`(``sequential``)`

Os 12 módulos que baixam arquivos aceitam downloads em paralelo: SIM,
SINASC, SIH, SIA, SINAN, CNES, SI-PNI, SISAB, ANS, ANVISA, PNS e PNADC.

## Cache

Todos os módulos guardam em cache os dados baixados, automaticamente.
Instale o `arrow` para o cache otimizado em Parquet:

\
[`install.packages`](https://rdrr.io/r/utils/install.packages.html)`(``"arrow"``)`

Cada módulo tem funções de gestão do cache:

\
`# o que está em cache`\
[`sim_cache_status`](https://sidneybissoli.github.io/healthbR/reference/sim_cache_status.md)`(``)`\
[`sih_cache_status`](https://sidneybissoli.github.io/healthbR/reference/sih_cache_status.md)`(``)`\
[`sia_cache_status`](https://sidneybissoli.github.io/healthbR/reference/sia_cache_status.md)`(``)`\
\
`# limpar o cache de um módulo`\
[`sim_clear_cache`](https://sidneybissoli.github.io/healthbR/reference/sim_clear_cache.md)`(``)`

## Fontes dos dados

Todos os dados vêm de repositórios oficiais do governo brasileiro
(DATASUS, IBGE, ANS, ANVISA):

- **VIGITEL**: Ministério da Saúde
- **PNS / PNAD Contínua / POF / Censo**: IBGE
- **SIM / SINASC / SIA / SINAN / CNES**: FTP do DATASUS
- **SIH / SI-PNI**: espelho do
  [healthbr-data](https://github.com/SidneyBissoli/healthbr-data) no
  Cloudflare R2 (idêntico byte a byte aos arquivos do Ministério, com
  metadados de proveniência), com recurso ao FTP do DATASUS /
  OpenDataSUS
- **SISAB**: API REST do Ministério da Saúde
- **ANS**: Portal de Dados Abertos da ANS
- **ANVISA**: Portal de Dados Abertos da ANVISA

## Citação

Se você usar o healthbR na sua pesquisa, cite-o:

\
[`citation`](https://rdrr.io/r/utils/citation.html)`(``"healthbR"``)`

## Como contribuir

Veja o
[CONTRIBUTING.md](https://github.com/SidneyBissoli/healthbR/blob/main/CONTRIBUTING.md)
(em inglês) para as orientações de como contribuir com o projeto.

## Código de conduta

O projeto healthbR é publicado com um [Código de Conduta de
Contribuidores](https://github.com/SidneyBissoli/healthbR/blob/main/CODE_OF_CONDUCT.md)
(em inglês). Ao contribuir com o projeto, você concorda em seguir os
seus termos.

## Licença

MIT © Sidney da Silva Pereira Bissoli
