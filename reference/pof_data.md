# Download and import POF microdata

Downloads POF microdata from IBGE FTP and returns as a tibble. Data is
cached locally to avoid repeated downloads.

## Usage

``` r
pof_data(
  year = "2017-2018",
  register = "morador",
  vars = NULL,
  cache_dir = NULL,
  as_survey = FALSE,
  refresh = FALSE,
  lazy = FALSE,
  backend = c("arrow", "duckdb")
)
```

## Arguments

- year:

  Character. POF edition (e.g., "2017-2018"). Default is "2017-2018".

- register:

  Character. Which register to download. Use
  [`pof_registers()`](https://sidneybissoli.github.io/healthbR/reference/pof_registers.md)
  to see available options. Default is "morador".

- vars:

  Character vector. Optional: specific variables to select. If NULL,
  returns all variables from the register. Default is NULL.

- cache_dir:

  Character. Directory for caching downloaded files. Default uses
  `tools::R_user_dir("healthbR", "cache")`.

- as_survey:

  Logical. If TRUE, returns survey design object. Requires srvyr
  package. Default is FALSE.

- refresh:

  Logical. If TRUE, re-download even if file exists in cache. Default is
  FALSE.

- lazy:

  Logical. If TRUE, returns a lazy query object instead of a tibble.
  Requires the arrow package. The lazy object supports dplyr verbs
  (filter, select, mutate, etc.) which are pushed down to the query
  engine before collecting into memory. Call
  [`dplyr::collect()`](https://dplyr.tidyverse.org/reference/compute.html)
  to materialize the result. Default: FALSE.

- backend:

  Character. Backend for lazy evaluation: `"arrow"` (default) or
  `"duckdb"`. Only used when `lazy = TRUE`. DuckDB backend requires the
  duckdb package.

## Value

A tibble with microdata, or tbl_svy if as_survey = TRUE.

## Details

The POF (Pesquisa de Orcamentos Familiares) is a household survey
conducted by IBGE that investigates household budgets, living
conditions, and nutritional profiles of the Brazilian population.

### Health-related data

The POF contains several health-related modules:

- **EBIA** (Food Security Scale): Available in 2017-2018, variable V6199
  in the domicilio register

- **Food Consumption**: Detailed food consumption data in the
  consumo_alimentar register (2008-2009, 2017-2018)

- **Health Expenses**: Expenses with medications, health insurance,
  consultations in the despesa_individual register

- **Anthropometry**: Weight, height, BMI in morador register (2008-2009
  only)

- **Health care the family went without**, and why: restricao_saude
  register (2017-2018)

- **Diets** and food restrictions: caracteristicas_dieta register
  (2017-2018)

- **Quality of life** as rated by residents, the basis of IBGE's quality
  of life loss index: morador_qualidade_vida register (2008-2009,
  2017-2018)

### The 2024-2025 edition

IBGE's first release (November 2026) covers expenses, income, and the
age and sex of residents. It has no `domicilio`, `consumo_alimentar` or
`inventario` register, so EBIA and food consumption are not available
for this edition yet. Variable codes changed: age, for example, is
`V010303` (`V0403` in 2017-2018).

### The 2002-2003 edition

Variable names are lower case and come from IBGE's SAS program. Register
`despesa_saude` holds every acquisition of medicines (`quadro` 29) and
health care (`quadro` 42), paid or not, and those the family missed for
lack of money (`obtencao` 0). The paid ones are also in
`despesa_individual`: do not add the two.

### Survey design

For 2024-2025, `as_survey = TRUE` returns a replicate-weights design
with the 200 bootstrap weights that IBGE publishes for variance
estimation (register `pesos_replicacao`).

For the previous editions, it creates a survey design object (in
2002-2003 and 2008-2009 the stratum codes restart in every state, so the
strata are crossed with the state). In 2017-2018 the variables are:

- Weight variable: PESO_FINAL

- Stratum variable: ESTRATO_POF

- PSU variable: COD_UPA

In 2002-2003 they are `fator`, `estrato` and `controle`. The
coefficients of variation IBGE printed for that edition can be larger
than the ones this design gives (2.3% against 1.7% for mean family
income).

## Data source

Data is downloaded from the IBGE FTP server:
`https://ftp.ibge.gov.br/Orcamentos_Familiares/`

## See also

[`pof_years`](https://sidneybissoli.github.io/healthbR/reference/pof_years.md),
[`pof_info`](https://sidneybissoli.github.io/healthbR/reference/pof_info.md),
[`pof_registers`](https://sidneybissoli.github.io/healthbR/reference/pof_registers.md),
[`pof_variables`](https://sidneybissoli.github.io/healthbR/reference/pof_variables.md)

Other pof:
[`pof_cache_status()`](https://sidneybissoli.github.io/healthbR/reference/pof_cache_status.md),
[`pof_clear_cache()`](https://sidneybissoli.github.io/healthbR/reference/pof_clear_cache.md),
[`pof_dictionary()`](https://sidneybissoli.github.io/healthbR/reference/pof_dictionary.md),
[`pof_info()`](https://sidneybissoli.github.io/healthbR/reference/pof_info.md),
[`pof_registers()`](https://sidneybissoli.github.io/healthbR/reference/pof_registers.md),
[`pof_variables()`](https://sidneybissoli.github.io/healthbR/reference/pof_variables.md),
[`pof_years()`](https://sidneybissoli.github.io/healthbR/reference/pof_years.md)

## Examples

``` r
if (FALSE) { # interactive()
# basic usage - download morador register
morador <- pof_data("2017-2018", "morador", cache_dir = tempdir())

# download domicilio register (includes EBIA)
domicilio <- pof_data("2017-2018", "domicilio", cache_dir = tempdir())

# select specific variables
df <- pof_data(
  "2017-2018", "morador",
  vars = c("COD_UPA", "ESTRATO_POF", "PESO_FINAL", "V0403"),
  cache_dir = tempdir()
)

# 2024-2025 edition: income of consumption units
morador_2024 <- pof_data("2024-2025", "morador", cache_dir = tempdir())

# with survey design (requires srvyr package)
morador_svy <- pof_data("2017-2018", "morador", as_survey = TRUE,
                         cache_dir = tempdir())
}
```
