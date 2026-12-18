# cnes internal data definitions for healthbR package
# constants, metadata, and dictionary data for the CNES module

# ============================================================================
# available years
# ============================================================================

#' CNES available years by status
#'
#' Every year is final: DATASUS publishes each competence once, usually 1 to 4
#' months later, and does not rewrite it (file dates of the whole FTP tree,
#' measured 2026-12-18). The current year only has the months already published.
#' @noRd
cnes_available_years <- list(
  final = 2005L:2026L,
  preliminary = integer(0)
)

# ============================================================================
# UF codes
# ============================================================================

#' Brazilian state (UF) abbreviations
#' @noRd
cnes_uf_list <- c(
  "AC",
  "AL",
  "AP",
  "AM",
  "BA",
  "CE",
  "DF",
  "ES",
  "GO",
  "MA",
  "MT",
  "MS",
  "MG",
  "PA",
  "PB",
  "PR",
  "PE",
  "PI",
  "RJ",
  "RN",
  "RS",
  "RO",
  "RR",
  "SC",
  "SP",
  "SE",
  "TO"
)

# ============================================================================
# valid types
# ============================================================================

#' CNES valid file types
#' @noRd
cnes_valid_types <- tibble::tibble(
  code = c(
    "ST",
    "LT",
    "PF",
    "DC",
    "EQ",
    "SR",
    "HB",
    "EP",
    "RC",
    "IN",
    "EE",
    "EF",
    "GM"
  ),
  name = c(
    "Estabelecimentos",
    "Leitos",
    "Profissional",
    "Dados Complementares",
    "Equipamentos",
    "Servi\u00e7o Especializado",
    "Habilita\u00e7\u00e3o",
    "Equipes",
    "Regra Contratual",
    "Incentivos",
    "Estab. de Ensino",
    "Estab. Filantr\u00f3pico",
    "Gest\u00e3o e Metas"
  ),
  description = c(
    "Cadastro de estabelecimentos de sa\u00fade",
    "Leitos hospitalares",
    "Profissionais de sa\u00fade",
    "Dados complementares do estabelecimento",
    "Equipamentos de sa\u00fade",
    "Servi\u00e7os especializados",
    "Habilita\u00e7\u00f5es",
    "Equipes de sa\u00fade",
    "Regras contratuais",
    "Incentivos financeiros",
    "Estabelecimentos de ensino em sa\u00fade",
    "Estabelecimentos filantr\u00f3picos",
    "Gest\u00e3o e metas"
  )
)
