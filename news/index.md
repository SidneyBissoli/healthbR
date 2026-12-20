# Changelog

## healthbR 0.4.0.9000

### SISAB: two reports added, wrong periods, months that were not asked for (important)

- [`sisab_data()`](https://sidneybissoli.github.io/healthbR/reference/sisab_data.md)
  gains two report types that the Ministry publishes: `type = "ab"`,
  primary care and family health coverage by the previous method (July
  2007 to December 2020), and `type = "sb_v1"`, oral health coverage by
  the previous method (July 2007 to December 2024).
- `type = "pns"` was described as coverage from the National Health
  Survey. It is the indicator of the National Health Plan (*Plano
  Nacional de Saude* 2020-2023): people registered with teams paid by
  the Ministry. The data are the same; correct any text that cites the
  survey.
- The documented periods were wrong. `"aps"` starts in 2021, not 2019;
  `"sb"` in 2023, not 2024; `"pns"` goes from December 2020 to May 2024.
  A request outside the period now says so, instead of failing with no
  reason.
  [`sisab_years()`](https://sidneybissoli.github.io/healthbR/reference/sisab_years.md)
  gains `type`.
- With months that are not in sequence, such as `month = c(1, 6)`, the
  result also had the months in between. Redo averages made that way.
- With `type = "acs"`, every number was text with a comma for thousands
  (`"186,770,562"`), which
  [`as.numeric()`](https://rdrr.io/r/base/numeric.html) turns into `NA`.
  They are now numbers.
- The result has a `month` column. The reports write the month in three
  ways (`"01/2024"`, `"202401"`, `"JAN/2024"`), two of which do not sort
  by date.
- A year in progress was cached as complete, so months published later
  never appeared, and months recalculated by the Ministry were never
  read again. Cached data are now read again after 30 days, or after one
  day when a requested month is missing.
- On Windows, a cached file of SISAB, ANS or ANVISA already read in the
  session could not be replaced by a newer one.
- [`sisab_data()`](https://sidneybissoli.github.io/healthbR/reference/sisab_data.md)
  warns about months that are incomplete at the source, such as October
  2024 in `"sb_v1"` (8.1%, between 56.4% and 56.2%) and May 2024 in
  `"pns"` (0%).
- When every request fails, the error says why.
- [`sisab_variables()`](https://sidneybissoli.github.io/healthbR/reference/sisab_variables.md)
  lists the columns that each report has. Names that do not exist were
  removed, and the population year and source were added to `"acs"`.

### SI-PNI: subtotals counted as doses, outdated cache, missing labels (important)

- The dose files have rows that repeat doses of other rows (`IMUNO` 73,
  74, 75, 80, 95, 98, X150 to X160, XX or empty). Adding up `QT_DOSE`
  with them inflates the total by 12% to 69% in 2004, 2005, 2009 and
  2012 to 2016: redo totals made that way.
  [`sipni_data()`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)
  now warns about them, also with `lazy = TRUE`, and
  [`?sipni_data`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)
  shows how to leave them out. Without them the totals by state are
  those of TabNet from 1994 to 2016 (two doses apart in Sergipe in
  2008), except in 2004, 2005, 2009 and 2012, when TabNet itself adds
  one of these codes.
- The Ministry republishes months of the 2020+ microdata at any time,
  and a cached month was never read again. It is now compared with the
  source at each call. Months cached by earlier versions are read again
  once.
- [`sipni_data()`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)
  warns when it reads a month that is incomplete at the Ministry: May
  2025 from the mirror, which copies the JSON export (5.9 million doses;
  the CSV has 32.7 million), and October 2025 with `source = "datasus"`,
  which reads the CSV (10.0 million; the JSON has 13.3 million).
- [`sipni_data()`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)
  also warns in June 2020, December 2020 and August 2021, which are
  incomplete in both sources: they have about half (2020) and 60% (2021)
  of the doses of the Ministry’s own tabulations.
- The documentation of
  [`sipni_data()`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)
  says how the microdata compare with the Ministry’s vaccination panel
  and with TabNet. An article on the package site has the tables by
  state and by vaccine.
- With `source = "datasus"`, dates and ages of the microdata were
  returned as text, because the package expected 47 column names that
  the CSV files do not have.
- `sipni_variables("API")` lists the 56 columns that the microdata have,
  the same in both sources. Seven names were wrong, among them the
  vaccine (`ds_nome`, not `ds_vacina`) and the dose (`ds_tipo_dose`, not
  `ds_dose_vacina`).
- `sipni_dictionary("IMUNO")` gains 34 coverage codes (HPV,
  meningococcal C by age, the totals until 2012) and dose code 30, from
  official tables.
- `sipni_variables("CPNI")` describes `FX_ETARIA` and `DOSE`, which the
  coverage files have until 2012.
- States with no data at DATASUS in 1994 to 1996 are named in a message.
- The documentation no longer says that the Ministry removed the files
  of 2020 to 2025: they are back. A vignette example joined
  `sipni_dictionary("IMUNO")` without `lookup = TRUE`, which gives wrong
  vaccine names.

### SINAN: dates lost, wrong labels, 57 diseases from 1999 on (important)

- [`sinan_data()`](https://sidneybissoli.github.io/healthbR/reference/sinan_data.md)
  with `parse = TRUE` (the default) turned every date it knew into `NA`:
  `DT_NOTIFIC`, `DT_SIN_PRI`, `DT_OBITO` and the others. The files have
  them as `yyyy-mm-dd`, not `ddmmyyyy`. All date columns of all diseases
  are now parsed.
- `sinan_dictionary("CLASSI_FIN")` labeled code `"5"` as confirmed, and
  in dengue and chikungunya it is a **discarded** case. The vignettes
  selected confirmed dengue with `c("1", "5")`: redo any count made with
  that filter. It finds no case from 2014 on, misses the severe cases
  until 2013, and in chikungunya counts the discarded cases (99,579 in
  2022). Confirmed dengue is `"10"`, `"11"` and `"12"`, plus `"1"` to
  `"4"` until 2013. `EVOLUCAO`, `CRITERIO` and `CS_ESCOL_N` also had
  wrong codes.
- The same code means different things in different diseases, so
  [`sinan_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/sinan_dictionary.md)
  gains `disease` and covers the coded variables of every disease, from
  the code tables DATASUS publishes for TabWin.
- [`sinan_variables()`](https://sidneybissoli.github.io/healthbR/reference/sinan_variables.md)
  ignored `disease` and described 32 columns. It now describes every
  column of the files of each disease.
- Viral hepatitis, tuberculosis from 2020, congenital and acquired
  syphilis and many others could not be downloaded, because final and
  preliminary years were the same for all diseases. Each disease now has
  its own years:
  [`sinan_years()`](https://sidneybissoli.github.io/healthbR/reference/sinan_years.md)
  gains `disease`, and
  [`sinan_diseases()`](https://sidneybissoli.github.io/healthbR/reference/sinan_diseases.md)
  shows them.
- 27 diseases and events were missing, such as AIDS, HIV, rabies
  post-exposure care, measles and rubella, neonatal tetanus,
  toxoplasmosis and work-related diseases. `"FETI"` and `"LEIT"` never
  matched a file and now read `"FTIF"` and `"LTAN"`; `"FEAM"` was
  removed, as DATASUS has no such file.
- Files from before 2007 are read, starting in 1999 for hantavirus and
  2000 for dengue. See
  [`?sinan_data`](https://sidneybissoli.github.io/healthbR/reference/sinan_data.md)
  for their layout.
- **Breaking:** preliminary years need `preliminary = TRUE`, as in
  [`sim_data()`](https://sidneybissoli.github.io/healthbR/reference/sim_data.md)
  and
  [`sinasc_data()`](https://sidneybissoli.github.io/healthbR/reference/sinasc_data.md),
  and are never served from the cache. Data cached by earlier versions
  is not reused, since it did not record which years were preliminary;
  [`sinan_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/sinan_clear_cache.md)
  removes it.

### SIA: outpatient production from 1994 to 2007

- [`sia_data()`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)
  reads the PA files from July 1994 to December 2007, which follow
  another layout. They are returned with their own columns, and
  [`sia_years()`](https://sidneybissoli.github.io/healthbR/reference/sia_years.md)
  now starts in 1994.
- [`sia_variables()`](https://sidneybissoli.github.io/healthbR/reference/sia_variables.md)
  and
  [`sia_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/sia_dictionary.md)
  gain `year`: with a year until 2007 they describe the 28 columns of
  that period and the codes of the TabWin tables DATASUS published for
  it, including the procedures (older than SIGTAP), which have no other
  public table.
- `procedure` filters by the codes of the period and is an error when
  the years are on both sides of 2008. `diagnosis` is an error before
  July 1999, when the files have no diagnosis, and a warning until
  October 1999, when most states did not fill it.
- Checked against TabNet in 312 files (the 27 states in ten months, plus
  SP, MG and RJ from 1995 to 2006): approved and presented quantities
  and values are the same in 309 of them. In the other three TabNet
  counts basic care procedures that the public files do not have; see
  [`?sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md).

### SIA: large states were missing, wrong labels, 14 file types described (important)

- [`sia_data()`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)
  could not read the files that DATASUS splits in parts
  (`PASP2401a.dbc`, `PASP2401b.dbc`…). It returned nothing for PA of SP
  since December 2011, of MG and RJ since January 2021, of RS since
  September 2025 and of PR from March to May 2026, with only a “failed
  to download” warning when other states were asked too: national totals
  made with it lack these states. For BI of MG, RJ and SP from May 2023
  to February 2024 it returned an older edition with fewer rows (MG
  2024-02: 4,749,284 instead of 5,517,819), and from March 2024 on,
  nothing. The parts are now read together, and a month is never
  returned with a part missing.
- `sia_dictionary("PA_RACACOR")` had Parda and Amarela swapped: `"03"`
  is Parda and `"04"` is Amarela. Tables labeled with it should be
  redone. Also wrong: `PA_SEXO` (the files have `M` and `F`, not 1 and
  2), `PA_TPFIN` (`"01"` is primary care, not FAEC; `"07"` is health
  surveillance) and `PA_CONDIC`. The dictionary now comes from the code
  tables DATASUS publishes for TabWin.
- [`sia_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/sia_dictionary.md)
  gains `type` and covers the 14 file types.
- [`sia_variables()`](https://sidneybissoli.github.io/healthbR/reference/sia_variables.md)
  ignored `type` and described only 28 columns of the PA files, 4 of
  which do not exist (`PA_CODESP`, `PA_TIPATE`, `PA_TIPPRO`,
  `PA_MUNRES`). It now describes every column of every type, checked
  against files from 2008 to 2026, and
  [`sia_data()`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)
  converts the dates, quantities and values of every type; outside PA
  most of them came back as text.
- New `type = "ABO"`, follow-up after bariatric surgery (2014 onwards).
- [`sia_data()`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)
  puts back in place the columns that DATASUS writes wrong in two file
  types. In AB, since April 2013, the surgery performed, the weight
  lost, the comorbidities, the habits and the plastic surgeries came
  mixed in columns with other names; compared with ABO, which has the
  same records, 99.99% of 387,000 cells are equal. In AMP, height,
  weight, vaccines and medicines came in columns named after dialysis
  fields.
- [`sia_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/sia_dictionary.md)
  has the 264 indigenous ethnic groups of the official table.
- `diagnosis` is an error in types AB, ABO, ACF, AMP and ATD, in which
  DATASUS does not fill the diagnosis, instead of an empty result.
- `procedure` works in every file type and `diagnosis` in the others.
  Outside PA they warned about a missing column and returned all the
  rows (in PS and SAD, only `diagnosis` did).
- DATASUS rewrites the SIA files for 13 to 14 months. Months inside this
  window are downloaded again instead of served from the cache. Files
  cached by earlier versions are ignored;
  [`sia_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/sia_clear_cache.md)
  frees their space.
- Months that DATASUS did not publish are reported as “not published”,
  at once, instead of after three download attempts.
- [`sia_info()`](https://sidneybissoli.github.io/healthbR/reference/sia_info.md)
  and the vignettes described several file types wrongly (AM is
  medicines, AQ chemotherapy, AR radiotherapy, ATD dialysis).
- [`?sia_data`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)
  documents how to count like TabNet and the known problems of the
  source. Approved and presented quantities and values are equal to
  TabNet in all 13 state-months compared (AC, SE, SP, MG and RJ, 2008 to
  2026).

### CNES: wrong labels and variables corrected, all 13 file types described (important)

- `cnes_dictionary("TP_UNID")` gave the wrong label for 6 of its 22
  codes: `"70"` was “blood center” and is CAPS (psychosocial care),
  `"39"` was “family health unit” and is an isolated diagnosis and
  therapy unit (SADT), `"22"` was “diagnostic support” and is an
  isolated practice, `"21"` was “medical consultancy” and is a
  specialized emergency room, `"20"` and `"09"` had their emergency room
  types wrong. Tables labeled with it should be redone. The dictionary
  now comes from the code tables DATASUS publishes for TabWin, with all
  45 types, and `ESFERA_A` has the codes that are in the files (`"01"`,
  not `"1"`).
- [`cnes_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/cnes_dictionary.md)
  gains `type` and covers the 13 file types: bed specialties, equipment,
  teams, services, accreditations, incentives, contractual rules, legal
  nature and others.
- [`cnes_variables()`](https://sidneybissoli.github.io/healthbR/reference/cnes_variables.md)
  ignored `type` and described only 27 columns of the establishments
  files, 9 of which do not exist (`TP_GESTAO`, `RETESSION`, `ATV_AMBUL`,
  `ATV_HOSP`, `ATV_URG`, `ATV_SUR`, `ATV_ENSN`, `ATV_VIGIL`, `DTCARGA`;
  the management type is `TPGESTAO`). It now describes every column of
  the 13 types, checked against files from 2005 to 2026.
- [`cnes_data()`](https://sidneybissoli.github.io/healthbR/reference/cnes_data.md)
  returns the quantities (beds, equipment, rooms, weekly hours) as
  integer; they came back as text. `vars` is checked against the columns
  of the requested type instead of those of `"ST"`.
- [`cnes_years()`](https://sidneybissoli.github.io/healthbR/reference/cnes_years.md)
  includes 2025 and 2026 by default. They were labeled preliminary, but
  DATASUS publishes each CNES month once and does not rewrite it, so
  `status = "preliminary"` now returns no year.
- Documented: since November 2015 DATASUS no longer fills `ESFERA_A`,
  `NATUREZA`, `RETENCAO`, `NIV_HIER` and `COD_IR`, and since August 2025
  `ESFERA_A` holds a copy of `TPGESTAO`. Use `NAT_JUR` instead.
- [`?cnes_data`](https://sidneybissoli.github.io/healthbR/reference/cnes_data.md)
  documents how to count like TabNet. Checked for Acre and Sergipe in
  eight months from 2005 to 2026: 124 of 124 totals of establishments,
  beds, equipment, teams and professionals are equal. The beds example
  in the CNES vignette counted rows instead of beds; fixed.

### Accented text in DATASUS files is valid UTF-8 (important)

- Accented values of the DATASUS files (names, ordinance and license
  numbers) came back as latin1 bytes in strings taken as UTF-8: they
  printed as garbage, made
  [`trimws()`](https://rdrr.io/r/base/trimws.html) fail, and left cached
  parquet files that DuckDB refuses to read directly (“Invalid string
  encoding”). They are now converted when the file is read, in every
  module that reads `.dbc` or `.dbf` files. Files already cached keep
  the old bytes: clear them with the `*_clear_cache()` function of the
  module, for example
  [`cnes_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/cnes_clear_cache.md).

### SIH: professional services (SP) and rejected AIH (RJ) files

- [`sih_data()`](https://sidneybissoli.github.io/healthbR/reference/sih_data.md)
  gains `type`: `"RD"` (default, approved AIHs, as before), `"SP"`
  (professional services, one row per act billed inside an AIH, 1997-)
  and `"RJ"` (AIHs rejected in processing, 2006-). SP is read from the
  healthbr-data mirror with the FTP as fallback (2008-); RJ is not on
  the mirror and is read from the FTP, 2006-2007 from the older
  `SIHSUS/199201_200712` folder. Each type has its own cache and the
  same rules as RD (recent competences read again, provenance from the
  mirror). `diagnosis` filters `SP_CIDPRI` in SP files. Measured on Acre
  2025-01: 64,306 SP rows from the mirror and from the FTP, with equal
  sums of `SP_VALATO`; the 4,541 rows with `SP_U_AIH == "1"` equal the
  RD rows.
- [`sih_years()`](https://sidneybissoli.github.io/healthbR/reference/sih_years.md),
  [`sih_variables()`](https://sidneybissoli.github.io/healthbR/reference/sih_variables.md),
  [`sih_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/sih_dictionary.md)
  and
  [`sih_status()`](https://sidneybissoli.github.io/healthbR/reference/sih_status.md)
  gain `type` too. The SP variables follow the DATASUS technical note
  IT_SIHSUS_1603, corrected where the files disagree with it: `SP_AA`
  and `SP_MM` are the billing competence, not the admission month, and
  the note swaps `SP_PF_DOC` (the professional’s CNS) and `SP_PJ_DOC` (a
  CNPJ).

### SIH: recent competences no longer served stale from the cache (important)

- DATASUS rewrites each SIH file every month for about 13 months after
  its competence, adding late AIHs and revising values: in the rewrite
  of 2026-12-12, Amazonas 2026-09 went from 19,722 to 21,983 AIHs (+11%)
  and R\$ 1.0 million more, and Sergipe 2026-09 kept its rows with
  values revised.
  [`sih_data()`](https://sidneybissoli.github.io/healthbR/reference/sih_data.md)
  served any cached competence forever, from the FTP and from the
  mirror, so a recent competence read once kept its first version. Files
  of the last 14 competences are now read again from the source on every
  call; a copy cached while the competence was open is read again once
  it closes, and only then served from the cache.
- A file missing from the mirror (it follows the FTP weekly) was dropped
  from the result with a “1 file failed to download” warning, even when
  the FTP had it, unless the mirror returned nothing at all. Each
  missing file is now read from the FTP (2008 on), and
  `attr(x, "healthbr_source")` is `c("r2", "datasus")` when both served.
- [`?sih_data`](https://sidneybissoli.github.io/healthbR/reference/sih_data.md)
  documents how to count like TabNet: each row is one approved AIH (“AIH
  pagas”); “Internacoes” excludes long-stay continuation AIHs
  (`IDENT == "5"`); “Valor total” is the sum of `VAL_TOT`, in the
  currency of the competence. Checked against TabNet for Acre, Amazonas
  and Sergipe in nine competences from 1992 to 2025: equal counts and
  values.

### Code filters ignored with `lazy = TRUE` (important)

- With `lazy = TRUE`, `sim_data(cause = ...)`,
  `sih_data(diagnosis = ...)`,
  `sia_data(procedure = ..., diagnosis = ...)` and
  `sinasc_data(anomaly = ...)` returned every row of the requested
  states and years, whatever the codes asked for, on both backends and
  with the cache empty or full: the lazy query read the cache, and the
  filter had been applied only to the downloaded rows. Counts by cause,
  diagnosis, procedure or anomaly computed from a lazy query were
  inflated. The filter now reaches the lazy query (local cache and, in
  SIH, the R2 mirror), with the same rule as `lazy = FALSE`: the code
  starts with one of the given prefixes. The defect is in 0.4.0, the
  CRAN version; it was reported with a minimal reproduction on
  2026-12-12.
- With `backend = "duckdb"`, `lazy = TRUE` also ignored `vars` and
  returned every column; it now returns the requested ones.

### SIM: columns of the 1979-1995 files are known variables

- `sim_data(vars = ...)` warned that columns of the CID-9 era files
  (`ESTCIVIL`, `INSTRUCAO`, `PESONASC`, `TIPOVIOL`, … 33 of them) were
  unknown, although it returned them.
  [`sim_variables()`](https://sidneybissoli.github.io/healthbR/reference/sim_variables.md)
  now describes them, from the DATASUS TAB manual that documents that
  layout (January 1997, `CID9/DOCS/MTAB16M.pdf` on the FTP); they stay
  character, as published. `age_years`, the column
  [`sim_data()`](https://sidneybissoli.github.io/healthbR/reference/sim_data.md)
  derives from `IDADE`, is listed too and no longer warns when asked for
  in `vars`.

### SINASC: 1994-1995 and mothers residing abroad

- [`sinasc_years()`](https://sidneybissoli.github.io/healthbR/reference/sinasc_years.md)
  now starts in 1994. The 1994 and 1995 files, which DATASUS publishes
  in a folder of their own with an older layout, are returned as
  published, with their own column names (`DATA_NASC`, `MUNI_MAE`,
  `TIPO_PARTO`, …), accepted in `vars` without a warning. National
  totals equal TabNet: 2,571,571 births in 1994 and 2,824,729 in 1995.
- `sinasc_data(uf = "EX")` reads births in Brazil to mothers residing
  abroad (from 2014, about 700 a year), which are in no state file and
  which TabNet leaves out of its totals. `uf = NULL` still reads the 27
  states only. In preliminary years the up-to-date file is the one
  DATASUS names with a two-digit year (`DNEX25`), and that is the one
  read.

### SINASC: 2023 and 2024 are final; 2025 and 2026 preliminary (important)

- [`sinasc_data()`](https://sidneybissoli.github.io/healthbR/reference/sinasc_data.md)
  now reads the preliminary years DATASUS publishes in `PRELIM/DNRES`
  (2025 and 2026), with the new argument `preliminary = TRUE`, as
  [`sim_data()`](https://sidneybissoli.github.io/healthbR/reference/sim_data.md)
  does. Without it, asking for a preliminary year is an error; with it,
  a message says the Ministry of Health may rewrite the data.
- 2023 and 2024 moved to the final years
  ([`sinasc_years()`](https://sidneybissoli.github.io/healthbR/reference/sinasc_years.md)),
  as on the FTP.
- Preliminary years are never served from the cache, and a state and
  year cached while preliminary is downloaded again once the year turns
  final.
- [`sinasc_variables()`](https://sidneybissoli.github.io/healthbR/reference/sinasc_variables.md)
  now describes the 18 columns the files carried and the package did not
  list (among them the mother’s date of birth, the father’s age,
  previous pregnancies and deliveries, last menstrual period, number of
  prenatal visits and fetal presentation), and `parse = TRUE` types
  them: dates and counts are no longer returned as text.
- Live birth counts by state of residence match TabNet for 1996, 2000,
  2012, 2022, 2023, 2024, 2025 and 2026 (Acre and Sergipe), and so do
  birth weight, sex and type of delivery in 2022 and 2025.

### SIM: fetal deaths and the CID-9 era, 1979-1995

- `sim_data(type = "DOFET")` reads fetal deaths, which DATASUS publishes
  as one national file per year (1979 on, preliminary years included);
  `uf` filters them by state of residence.
- [`sim_years()`](https://sidneybissoli.github.io/healthbR/reference/sim_years.md)
  now starts in 1979. Files of 1979-1995 (CID-9) are returned as
  published, with their own column names (`DATAOBITO`, `MUNIRES`,
  `ESTCIVIL`, …); see the “1979-1995” section of
  [`?sim_data`](https://sidneybissoli.github.io/healthbR/reference/sim_data.md).
  Tocantins starts in 1989.
- In 1979-1995 an `IDADE` of `000` means unknown age, so `age_years` is
  `NA` (TabNet’s “Idade ignorada”).
- Counts match TabNet for non-fetal deaths in Acre and Sergipe in 1979,
  1985, 1990 and 1995, with the 13 age groups of 1990 and 1995, and for
  fetal deaths (Brazil, Acre and Sergipe) in 1979, 1990, 1995, 1996,
  2010, 2022 and 2025.

### SIM: 2023 and 2024 are final; 2025 and 2026 preliminary (important)

- [`sim_data()`](https://sidneybissoli.github.io/healthbR/reference/sim_data.md)
  now reads the preliminary years DATASUS publishes in `PRELIM/DORES`
  (2025 and 2026), with the new argument `preliminary = TRUE`. Without
  it, asking for a preliminary year is an error; with it, a message says
  the Ministry of Health may rewrite the data.
- 2023 and 2024 moved to the final years
  ([`sim_years()`](https://sidneybissoli.github.io/healthbR/reference/sim_years.md)),
  as on the FTP.
- Preliminary years are never served from the cache, and a state and
  year cached while preliminary is downloaded again once the year turns
  final. Death counts by state of residence match TabNet for 2000, 2012,
  2022, 2024 and 2025 (Acre and Sergipe), and so do the age groups of
  2022.

### CNES and SIA returned another file type from the cache (important)

- [`cnes_data()`](https://sidneybissoli.github.io/healthbR/reference/cnes_data.md)
  and
  [`sia_data()`](https://sidneybissoli.github.io/healthbR/reference/sia_data.md)
  did not record the file type in the cache. After `type = "ST"` was
  cached, the same state and month with `type = "LT"` returned the ST
  data. Each type now has its own cache. Files cached before this
  version are ignored and downloaded again;
  [`cnes_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/cnes_clear_cache.md)
  and
  [`sia_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/sia_clear_cache.md)
  remove them.

### `lazy = TRUE` returned nothing for data not yet cached

- With any other year, state or month of the module in the cache,
  `lazy = TRUE` returned a query with no rows (or only the cached part)
  and no warning, instead of downloading what was missing. It now
  downloads it.

### Cached data lost columns (important)

- With data of several years in the cache, reading one of them back
  dropped the columns that the first cached file did not have, with no
  warning. The first call, which downloads, was right. Fixed for PNS,
  PNAD Continua, SIM, SINASC, SINAN, SIH, SIA, CNES, ANS and ANVISA. The
  cached files were right and need no refresh.

### POF corrections (important)

- `pof_data("2017-2018", "morador")` and
  `pof_data("2008-2009", "morador")` returned extra columns with wrong
  values. The dictionary sheets of two other files (quality of life and
  imputation) were applied to the residents file. Variables of the
  residents file itself were read correctly. The extra columns are gone:
  62 in 2017-2018 and 79 in 2008-2009. Data already in your cache keeps
  them until you call `pof_data(..., refresh = TRUE)` or
  [`pof_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/pof_clear_cache.md).
- These registers could not be read and now can: `rendimento` (2008-2009
  and 2017-2018), `caderneta_coletiva`, `despesa_90dias` and
  `despesa_12meses` (2008-2009).
- `despesa_coletiva` is no longer listed for 2002-2003 and 2008-2009:
  IBGE has no such file in those editions.
- `pof_data("2008-2009", as_survey = TRUE)` merged strata of different
  states, because stratum codes restart in every state. Strata are now
  crossed with the state, as in IBGE’s own table of strata. Estimates do
  not change; standard errors do (for mean family income over residents,
  from 54.0 to 42.6).
- After two editions of the same register were cached, the second one
  came back from the cache with the columns of the first. Each edition
  now keeps its own columns. The cached files were right and need no
  refresh.
- `pof_data("2008-2009", "consumo_alimentar", as_survey = TRUE)` failed
  because that file has no `COD_UPA`. The code is now built from its
  parts.

### POF 2002-2003

- The 2002-2003 edition was listed but could not be read: its dictionary
  has another format.
  [`pof_data()`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md),
  [`pof_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/pof_dictionary.md)
  and
  [`pof_variables()`](https://sidneybissoli.github.io/healthbR/reference/pof_variables.md)
  now read its 14 registers, using the SAS program IBGE distributes with
  the data.
- New registers, only in this edition: `condicoes_vida`,
  `outras_despesas`, `servico_domestico`, `despesa_veiculo` and
  `despesa_saude` (medicines and health care, including what was
  obtained without payment and what was missed for lack of money).
  `despesa_90dias`, `despesa_12meses` and `outros_rendimentos` are also
  available.
- `pof_info("2002-2003")` reports anthropometry as available: the
  `morador` register has measured and imputed weight and height.

### POF: every register IBGE publishes

- [`pof_data()`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md)
  reads 14 more registers. 2017-2018: `condicoes_vida`,
  `restricao_saude` (health products and services the family went
  without, and why), `caracteristicas_dieta`, `morador_qualidade_vida`,
  `servico_nao_monetario_pof2` and `servico_nao_monetario_pof4`.
  2008-2009: `condicoes_vida`, `morador_qualidade_vida`,
  `morador_imputado`, `outras_despesas`, `servico_domestico`,
  `despesa_veiculo`, `aluguel_estimado` and `outros_rendimentos`. All of
  them work with `as_survey = TRUE`.
- A register is now found in IBGE’s ZIP by its whole file name, not by
  part of it.

### POF 2024-2025

- [`pof_data()`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md),
  [`pof_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/pof_dictionary.md),
  [`pof_variables()`](https://sidneybissoli.github.io/healthbR/reference/pof_variables.md),
  [`pof_registers()`](https://sidneybissoli.github.io/healthbR/reference/pof_registers.md)
  and
  [`pof_info()`](https://sidneybissoli.github.io/healthbR/reference/pof_info.md)
  accept the 2024-2025 edition, released by IBGE in November 2026. This
  first release covers expenses, income, and the age and sex of
  residents. The `domicilio`, `consumo_alimentar` and `inventario`
  registers are not in it, so EBIA and food consumption remain available
  up to 2017-2018. The default edition is still 2017-2018.
- IBGE renamed the 2024-2025 files on 2026-12-16 (`Dados.zip` is now
  `Dados_20261127.zip`). When a POF file is gone,
  [`pof_data()`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md)
  and
  [`pof_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/pof_dictionary.md)
  now look for its new name in IBGE’s folder.
- New register `pesos_replicacao` (2024-2025): the 200 bootstrap weights
  IBGE publishes for variance estimation. `pof_data(as_survey = TRUE)`
  uses them for this edition and returns a replicate-weights design.
- The POF dictionary is now read straight from IBGE’s ZIP. Accented file
  names made the extraction fail on Windows, where it depended on a
  PowerShell fallback that could extract nothing.
- `refresh = TRUE` in
  [`pof_data()`](https://sidneybissoli.github.io/healthbR/reference/pof_data.md)
  and
  [`pof_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/pof_dictionary.md)
  now downloads IBGE’s ZIP again. It used to rebuild the tables from the
  ZIP already in the cache.

### Faster type parsing, warm cache reads and lazy SIH queries

Found while measuring healthbR against microdatasus and read.dbc for the
comparison vignette (SIH-SP 2023-01, 210,225 rows; same results before
and after, compared with
[`identical()`](https://rdrr.io/r/base/identical.html)):

- `parse = TRUE` converts each distinct value of a column once and
  spreads the result back, instead of running
  [`as.Date()`](https://rdrr.io/r/base/as.Date.html) on every row.
  DATASUS date columns repeat a few hundred values over hundreds of
  thousands of rows; date parsing was 2.6 s of a 5 s warm
  [`sih_data()`](https://sidneybissoli.github.io/healthbR/reference/sih_data.md)
  call. Applies to every DATASUS module.
- Reads from the partitioned cache of SIH and SI-PNI no longer slice
  every row when all of them belong to the requested partitions (0.9 s
  on the same call). A warm `sih_data(2023, 1, uf = "SP")` went from 7.7
  s to 2.3-2.8 s in the same session.
- `sih_data(lazy = TRUE)` opens only the requested years of the mirror
  instead of listing the whole SIH prefix (11,184 objects, 12.7 s before
  any data was read), and lists the newest of them once instead of
  twice. Deaths per competence for a year of Roraima went from 16.7 s to
  3.7 s in a new R session; a national two-year query from ~20 s to ~12
  s.

### Comparison vignette: read.dbc added

- [`vignette("healthbr-vs-microdatasus")`](https://sidneybissoli.github.io/healthbR/articles/healthbr-vs-microdatasus.md)
  (same address) now compares healthbR, microdatasus and read.dbc: what
  each layer does, read.dbc’s removal from CRAN (2025-12-14) and how to
  install it, speed measured on the same SIH files (cold, warm and
  decompression only), the same tasks written in each, and the
  healthbr-data Parquet mirror read directly with arrow or duckdb.

### SI-PNI: the national CSV no longer has to fit in RAM ([\#4](https://github.com/SidneyBissoli/healthbR/issues/4))

- `sipni_data(uf = "RJ", source = "datasus")` for a 2020+ month used to
  hold all 27 UFs of the national monthly CSV in memory until the end of
  the read, so campaign months (the June 2021 file has 41.8M rows, 21 GB
  of CSV) needed more than 16 GB even for one state
  ([\#4](https://github.com/SidneyBissoli/healthbR/issues/4), reported
  by [@EnfRodrigoBruno](https://github.com/EnfRodrigoBruno)). With
  `arrow` installed the file is now re-encoded to UTF-8 byte-wise into
  ~256 MB pieces (arrow’s dataset scanner reads UTF-8 only, and handed
  the whole file it reads ahead of the writers without bound) and each
  piece is streamed by arrow into the partitioned cache, one partition
  per UF, and the requested state is read back from there: no row of the
  national file is materialized in R, whatever its size. The cache still
  ends up with all 27 UFs of the month (a later request for another
  state does not download the ~1.4 GB ZIP again), and the partitions are
  written to a staging directory first, so an interrupted read never
  leaves a partial UF in the cache. Without `arrow` a readr chunked
  reader keeps only the requested state and discards the others (the
  partitioned CSV cache was never readable without `arrow` anyway). Both
  engines read every column as character and treat `""` and `"NA"` as
  missing, so the cache holds the same values whichever filled it.

- Found while measuring
  [\#4](https://github.com/SidneyBissoli/healthbR/issues/4) against the
  real June 2021 file: the national CSV now carries the 56-field schema
  of the JSON exports, whose UF column is `sg_uf_estabelecimento`. The
  reader only knew `sigla_uf_estabelecimento` and `uf_estabelecimento`,
  so every row went to a pseudo-UF `"ALL"` and the call returned an
  empty tibble after reading the whole file (had it not run out of
  memory first). The reader now recognizes the three headers, matches
  the UF case-insensitively, and when none is present says so from the
  header alone, before reading the file.

### Mirror served from the custom domain

- Manifests and single-object reads from the healthbr-data mirror now go
  to `https://data.sidneybissoli.com` first (the bucket behind
  Cloudflare’s cache, same paths) and fall back to the `r2.dev` URL when
  the domain does not answer. `options(healthbR.r2_pub_base = ...)`
  overrides the domain.
  [`sipni_info()`](https://sidneybissoli.github.io/healthbR/reference/sipni_info.md)
  points to the domain.

### SIH: 1992-2007 through the mirror

- [`sih_years()`](https://sidneybissoli.github.io/healthbR/reference/sih_years.md)
  now starts in 1992 instead of 2008. The healthbr-data mirror has
  carried the whole SIH-RD series (1992-present) since it was built, but
  [`sih_data()`](https://sidneybissoli.github.io/healthbR/reference/sih_data.md)
  refused any year before 2008 even with `source = "r2"`, because the
  year list was written for the DATASUS FTP folder (`SIHSUS/200801_`).
  The FTP fallback still covers 2008 on only and says so when asked for
  an earlier year. Two caveats for the early years, both properties of
  the source files: `RACA_COR` (race/color) only exists from 2008 on,
  and `DIAG_PRINC` is CID-10 only from 1998 (1992-1997 use the 6-digit
  CID-9 derived coding). Needed by the sih-br-mcp cubes for 1998-2007.

## healthbR 0.4.0

CRAN release: 2026-09-07

*First CRAN release since 0.2.0: this version also carries everything in
0.3.0 and 0.3.1 below (SI-PNI on the healthbr-data mirror, SI-PNI
dictionary corrections), which were GitHub-only.*

### New vignette: healthbR vs microdatasus

- [`vignette("healthbr-vs-microdatasus")`](https://sidneybissoli.github.io/healthbR/articles/healthbr-vs-microdatasus.md)
  compares healthbR with
  [microdatasus](https://CRAN.R-project.org/package=microdatasus) on the
  DATASUS systems both read (SIM, SINASC, SIH, SIA, SINAN, CNES):
  coverage table, what each package does with the raw codes (labels
  vs. codes plus dictionary), where the bytes come from (DATASUS FTP
  `.dbc` vs. the healthbr-data Parquet mirror with provenance), lazy
  evaluation, cache, and a measured run of the same three downloads (SIH
  RR 2023-01, SIM and SINASC AC 2022) in both packages. README and
  DESCRIPTION now name DATASUS and the neighboring packages
  (microdatasus, PySUS, basedosdados) so the comparison is findable.

### SIH: R2 backend

- **Warm calls no longer pay for the manifest summary.** Turning the
  mirror’s manifest (11,157 partitions on 2026-09-05) into the
  [`sih_status()`](https://sidneybissoli.github.io/healthbR/reference/sih_status.md)
  tibble cost ~4.6 s and ran on *every* `sih_data(source = "r2")` call,
  so a one-file read from a warm cache took ~5.5 s against 0.9 s from
  the FTP. The per-partition output-file lookup is now done once and the
  summary is memoised per manifest content
  ([`rlang::hash()`](https://rlang.r-lib.org/reference/hash.html)), the
  way the parsed manifest already was: the same warm read now takes ~0.8
  s and
  [`sih_status()`](https://sidneybissoli.github.io/healthbR/reference/sih_status.md)
  ~0.75 s. Found while measuring the comparison vignette.

The [healthbr-data](https://github.com/SidneyBissoli/healthbr-data)
mirror (hive-partitioned Parquet on Cloudflare R2, one partition per
DATASUS file `RD{UF}{yy}{mm}.dbc`, values byte-identical, 1992-present,
provenance record per file) is now the default source of the SIH module,
the same design the SI-PNI module adopted in 0.3.0:

- **`source` argument** in
  [`sih_data()`](https://sidneybissoli.github.io/healthbR/reference/sih_data.md):
  `c("r2", "datasus")` (default) reads from the mirror and falls back to
  the DATASUS FTP when the mirror yields nothing; a single value pins a
  source. `r2_credentials` points at another bucket. Without the FTP is
  used directly. Both transports share the local partitioned cache.
- **[`sih_status()`](https://sidneybissoli.github.io/healthbR/reference/sih_status.md)**
  (new): one row per published partition (competence x UF) from the
  mirror’s manifest, with the DATASUS URL, MD5 and size of the source
  file, record count and processing timestamp – the way to see which
  competences exist and whether a file was re-issued. It also carries
  the Parquet behind each partition (`parquet_path`, `parquet_sha256`,
  `parquet_size_bytes`) and the healthbr-data pipeline that wrote it
  (`pipeline_version`, `git_commit`), with the manifest’s `last_updated`
  and `manifest_version` as attributes – enough for a derived product to
  record exactly which files it was built from (the sih-br-mcp cubes
  do).
- **Provenance attributes**: `attr(x, "healthbr_source")` says which
  source served the tibble; from the mirror,
  `attr(x, "healthbr_provenance")` lists the source files behind it.
- **Lazy over the mirror**: `sih_data(lazy = TRUE)` now returns a remote
  arrow (or duckdb) dataset over R2 – nothing is transferred until
  [`collect()`](https://dplyr.tidyverse.org/reference/compute.html), and
  filters and column selections are pushed down. The mirror’s 14
  historical schemas are handled by imposing the schema of the newest
  requested year, so only the requested years are ever read.
- Documentation now states that `year`/`month` are the AIH’s **billing
  competence**, not the admission date (`DT_INTER`), and that the four
  competences after a year close 99.7-99.9% of its admissions (measured
  on the whole mirror).

### Cache

- **`*_clear_cache()` now clears the partitioned cache too.** The shared
  `.clear_cache()` removed only flat `<module>_*.parquet|rds` files and
  left the hive-partitioned dataset directories (`sih_data/`,
  `sim_data/`, `sipni_r2_data/`, …) behind, so
  [`sih_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/sih_clear_cache.md)
  answered “No cached SIH files to clear” while
  [`sih_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/sih_cache_status.md)
  still listed the partitions – and a “cold” download timed right after
  clearing was served from the cache. It now removes the same
  directories `.cache_status()` reports and says how many partition
  files went. Affects every module with a partitioned cache. Found while
  measuring the comparison vignette.

### DATASUS year coverage (fixes a broken download)

- **SINAN**: 2023, 2024 and 2025 were promoted by DATASUS from `PRELIM/`
  to `FINAIS/`; the package still built `PRELIM/` URLs for 2023-2024,
  which no longer exist on the FTP, so
  `sinan_data(2023)`/`sinan_data(2024)` failed. Year lists updated:
  final = 2007-2025, preliminary = 2026.
- **SIH**, **SIA**, **CNES**: 2025 and 2026 (files published through
  2026-05/06/07) are now accepted as preliminary years; 2024 is now
  final.

Detected by the portfolio source monitor (edition probing against the
DATASUS FTP); the year lists in `R/*_data_internal.R` remain the source
of truth until discovery is made dynamic.

## healthbR 0.3.1

### SI-PNI dictionary corrections (important)

- **The built-in SI-PNI dictionary and label maps were wrong** and have
  been regenerated from the Ministry’s official .cnv/.dbf dictionary
  files (as published on the healthbr-data mirror). The 0.2.0
  hand-written table mislabeled 19 of 20 IMUNO codes — e.g. data code
  `09` is *Haemophilus influenzae tipo b (Hib)* per the official .cnv,
  not *BCG* (BCG is data code `02`) — and used DOSE/FX_ETARIA codes that
  do not occur in the data at all. Any decoding done with the built-in
  dictionary of previous versions should be redone. Regeneration script:
  `data-raw/sipni-dictionaries.R`.
- **New `lookup = TRUE` in
  [`sipni_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/sipni_dictionary.md)**:
  returns a data-code lookup (one row per value as it appears in the
  data, expanding the .cnv `source_codes` — including comma lists like
  `88,45` and ranges like `11-31`), ready to join against
  [`sipni_data()`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)
  results. Joining data against the .cnv `code` column decodes to wrong
  labels; the vignette examples were corrected accordingly. Overlapping
  categories are resolved by specificity — explicitly listed codes beat
  range catch-alls — so residuals like FX_ETARIA “Idade ignorada”
  (source codes `00-99`) only label codes no specific category claimed.

### Fixes and polish

- **Local partitioned caches are now opened with
  `unify_schemas = TRUE`** (all modules): when cached years carry
  different column sets — DPNI 1994 has 7 columns, 2019 has 12 — reads
  used the first file’s schema and silently dropped the extra columns of
  other years.
- Results served from the local cache now place the identifier columns
  (`year`, `month`, `uf_source`) first, matching fresh downloads.
- [`sipni_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/sipni_cache_status.md)
  (and every module’s `*_cache_status()`) now also reports
  hive-partitioned cache datasets, which were previously invisible.
- Roxygen comments no longer leak `\u` escapes into Rd files (R CMD
  check WARNING).
- Test hygiene: tests hitting httpbin.org now skip when the service is
  unreachable; `pnadc_apply_survey_design()` error tests skip without
  `srvyr`.

## healthbR 0.3.0

### SI-PNI: R2 backend (fixes [\#1](https://github.com/SidneyBissoli/healthbR/issues/1))

The old OpenDataSUS host (`arquivosdadosabertos.saude.gov.br`) was
decommissioned and, as of 2026, the Ministry removed the 2020-2025
microdata files from the new location as well —
[`sipni_data()`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)
for years \>= 2020 had been failing with 404
([\#1](https://github.com/SidneyBissoli/healthbR/issues/1)). This
release makes the
[healthbr-data](https://github.com/SidneyBissoli/healthbr-data) mirror
(hive-partitioned Parquet on Cloudflare R2, values byte-identical to the
Ministry’s files, complete 2020+ series) the default source for the
whole SI-PNI module:

- **`source` argument** in
  [`sipni_data()`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)
  and
  [`sipni_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/sipni_dictionary.md):
  `c("r2", "datasus")` (default) reads from the R2 mirror and falls back
  to the official DATASUS/OpenDataSUS sources automatically; pass a
  single value to pin a source. `r2_credentials` allows pointing at
  another S3-compatible bucket.
- **[`sipni_status()`](https://sidneybissoli.github.io/healthbR/reference/sipni_status.md)**
  (new): month/UF-level availability and provenance of the mirror, read
  from its `manifest.json` files (processing timestamp, Ministry source
  URL, record counts). Manifests are cached locally and revalidated by
  ETag.
- **Provenance attributes**: results carry `healthbr_source` (which
  source served each era) and, for R2 reads, `healthbr_provenance`
  (per-partition processing timestamp + source URL).
- **Column names for 2020+ differ by source**: the mirror publishes the
  Ministry’s JSON exports (56 fields: `dt_vacina`, `ds_vacina`, …),
  while the OpenDataSUS CSVs use different names (`data_vacina`,
  `descricao_vacina`, …). Each source returns its columns exactly as
  published — no renaming. See
  `sipni_variables(type = "API", source =)`.
- **`lazy = TRUE` with R2** returns the remote arrow dataset itself:
  dplyr verbs are pushed down and only the touched partitions are
  transferred (partition columns keep the bucket layout: `ano`, `mes`,
  `uf`).
- **Aggregates (1994-2019) and dictionaries** are also served from the
  mirror by default (much faster than DATASUS FTP, which remains
  available via `source = "datasus"`); the R2 dictionaries are the full
  versions converted from the Ministry’s original .cnv/.dbf files, with
  a `source_codes` traceability column.
- The DATASUS CSV URL was updated to the new CKAN S3 address (only the
  current year is published there).
- The R2 backend requires the `arrow` package (in Suggests); without it,
  [`sipni_data()`](https://sidneybissoli.github.io/healthbR/reference/sipni_data.md)
  falls back to DATASUS with a message.

## healthbR 0.2.0

CRAN release: 2026-02-15

### New modules

- **CNES (National Health Facility Registry)**: Health facility data
  from DATASUS FTP as .dbc files (2005-2024). 13 file types (ST, LT, PF,
  DC, EQ, SR, HB, EP, RC, IN, EE, EF, GM), monthly data per UF.

- **SINAN (Notifiable Diseases Surveillance)**: Disease notification
  microdata from DATASUS FTP as .dbc files (2007-2024). 31 diseases
  including DENG, CHIK, ZIKA, TUBE, HANS, HEPA, MALA, and more.

- **SI-PNI (National Immunization Program)**: Aggregated vaccination
  data from DATASUS FTP as .DBF files (1994-2019), plus individual-level
  microdata from OpenDataSUS CSV (2020-2025). Transparent year-based
  routing between sources.

- **SISAB (Primary Care Health Information)**: Coverage indicators from
  the relatorioaps REST API. 4 report types (aps, sb, acs, pns) at 4
  geographic levels (brazil, region, uf, municipality).

- **ANS (Supplementary Health)**: Beneficiary, complaint, and financial
  data from the ANS open data portal. Plus
  [`ans_operators()`](https://sidneybissoli.github.io/healthbR/reference/ans_operators.md)
  for operator registry.

- **ANVISA (Health Surveillance)**: Product registrations,
  pharmacovigilance, hemovigilance, technovigilance, and controlled
  substance sales (SNGPC) from the ANVISA open data portal. 14 data
  types total.

- **POF (Household Budget Survey)**: Food security, consumption, and
  health expenditure microdata from IBGE FTP (2002-2003, 2008-2009,
  2017-2018).

- **PNADC (PNAD Continua)**: Health-related supplementary modules from
  PNAD Continua (deficiencia, habitacao, moradores, APS).

- **PNS (National Health Survey)**: Microdata and SIDRA tabulated data
  (2013, 2019).

- **Censo Demografico**: Population denominators from the IBGE SIDRA
  API, covering Census years 1970-2022 and intercensitary estimates
  2001-2021.

### Performance improvements

- Hive-style partitioned parquet caching for all DATASUS modules.

- Lazy evaluation with `lazy = TRUE` and `backend = "arrow"` or
  `"duckdb"` for out-of-memory queries.

- Parallel downloads via `.map_parallel()` (furrr when configured, purrr
  fallback).

- Download progress bars for all modules using
  [`cli::cli_progress_bar()`](https://cli.r-lib.org/reference/cli_progress_bar.html).
  Shows spinner, current/total count, progress bar, and estimated time
  remaining (ETA) during multi-file downloads.

- Concurrent HTTP downloads for SI-PNI multi-month CSV requests via
  [`curl::multi_download()`](https://rdrr.io/pkg/curl/man/multi_download.html).

- Resumable HTTP downloads via Range headers for large files.

- Smart type parsing (`parse = TRUE`) for all 7 DATASUS modules, with
  automatic numeric and date column conversion. Use `col_types` for
  fine-grained control or `parse = FALSE` for all-character.

### Refactoring

- Extracted shared helpers for validation, search, cache management, and
  return logic, eliminating ~1100 lines of duplication across modules.

- Reduced cyclomatic complexity across 11 high-complexity functions by
  extracting internal subfunctions. All exported and internal functions
  now have cyclomatic complexity below 15.

- Removed deprecated flat cache migration infrastructure.

- Moved `readxl` and `haven` from Imports to Suggests.

- Removed unused `vroom` from Suggests.

### Documentation

- Added “Parallel downloads” section to all 12 `*_data()` help pages
  ([`?sim_data`](https://sidneybissoli.github.io/healthbR/reference/sim_data.md),
  [`?sih_data`](https://sidneybissoli.github.io/healthbR/reference/sih_data.md),
  etc.) explaining how to enable parallel processing via
  [`future::plan()`](https://future.futureverse.org/reference/plan.html).

- Added “Parallel downloads” section to README with a working example.

### Governance

- Added `CONTRIBUTING.md` with contributor guidelines.

- Added `CODE_OF_CONDUCT.md` (Contributor Covenant v2.1).

### Breaking changes

- Complete refactoring of VIGITEL functions due to Ministry of Health
  website restructuring. Data is now distributed as a single
  consolidated file containing all years (2006-2024) instead of separate
  files per year.

- [`vigitel_data()`](https://sidneybissoli.github.io/healthbR/reference/vigitel_data.md)
  API changed: new `format` parameter, `year` defaults to

  NULL (all years), removed `lazy`/`parallel`/`force_download`
  parameters.

- Removed `vigitel_download()` and `vigitel_convert_to_parquet()`
  functions.

### Bug fixes

- Fixed PNS Arrow expression error with partition filtering.
- Fixed
  [`pns_sidra_data()`](https://sidneybissoli.github.io/healthbR/reference/pns_sidra_data.md)
  unknown table warning.
- Fixed POF dictionary parsing failure on Linux/Ubuntu.
- Fixed SI-PNI download crash when DATASUS FTP file is missing or
  corrupted (added defensive
  [`file.exists()`](https://rdrr.io/r/base/files.html) guard before
  [`file.size()`](https://rdrr.io/r/base/file.info.html) check).

## healthbR 0.1.1

CRAN release: 2026-02-04

### Changes

- Moved `arrow` package from `Imports` to `Suggests` for better
  cross-platform compatibility. The package now checks for `arrow`
  availability and provides informative error messages with installation
  instructions when needed.

- Added `cache_dir` parameter to all data fetching functions
  ([`vigitel_data()`](https://sidneybissoli.github.io/healthbR/reference/vigitel_data.md),
  `vigitel_download()`,
  [`vigitel_variables()`](https://sidneybissoli.github.io/healthbR/reference/vigitel_variables.md),
  [`vigitel_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/vigitel_dictionary.md),
  [`vigitel_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/vigitel_cache_status.md),
  [`vigitel_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/vigitel_clear_cache.md)).
  This allows using [`tempdir()`](https://rdrr.io/r/base/tempfile.html)
  for temporary storage that doesn’t persist after the R session.

- Updated examples to use `cache_dir = tempdir()` to avoid leaving files
  on the system during CRAN checks.

## healthbR 0.1.0

CRAN release: 2026-02-03

### healthbR 0.0.0.9000

#### New features

- [`vigitel_years()`](https://sidneybissoli.github.io/healthbR/reference/vigitel_years.md) -
  list available VIGITEL survey years
- [`vigitel_variables()`](https://sidneybissoli.github.io/healthbR/reference/vigitel_variables.md) -
  list variables available in a specific year
- [`vigitel_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/vigitel_dictionary.md) -
  get the data dictionary with variable descriptions
- [`vigitel_data()`](https://sidneybissoli.github.io/healthbR/reference/vigitel_data.md) -
  download and load VIGITEL data with multiple options:
  - Support for single or multiple years
  - Automatic caching to avoid repeated downloads
  - Parquet conversion for faster subsequent loads
  - Parallel downloads with `furrr`
  - Lazy evaluation with Arrow for memory-efficient processing
- `vigitel_convert_to_parquet()` - convert cached Excel files to Parquet
  format

#### Performance

- Parquet format support for 10-20x faster data loading
- Parallel download support via `furrr` package
- Lazy evaluation via Arrow for processing large datasets without
  loading into RAM
