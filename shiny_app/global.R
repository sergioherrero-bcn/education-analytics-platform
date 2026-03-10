# Càrrega de totes les definicions, llibreries i funcions
# source("R/app_dependencies.R")

# Càrrega la configuració
# source("config.R")

# Paquets per a la configuració inicial i la càrrega de dades
library(here)
library(arrow)
library(DBI)
library(RPostgres)
library(shiny)
library(dplyr)

# Carreguem la configuració (config.R) i les funcions (app_dependencies.R).
# Utilitzem here() per assegurar que les trobem des de l'arrel del projecte.
source(here::here("shiny_app", "config.R"))
source(here::here("shiny_app", "R", "app_dependencies.R"))

# Càrrega de dades
df_alumnes <- load_data("alumnes")
df_assignatures <- load_data("assignatures")
df_assistencia <- load_data("assistencia")
df_cursos <- load_data("cursos")
df_est_agr_comp <- load_data("estadistiques_agregades_competencies")
df_grups <- load_data("grups")
df_notes <- load_data("notes")
df_professors <- load_data("professors")
df_proves_comp <- load_data("proves_competencies")

# Pre-càlcul de valors per als filtres per millorar el rendiment i la consistència
# Es crea una llista per passar-la fàcilment als mòduls
filter_choices <- list(
  cursos_academics = sort(unique(df_alumnes$any_academic), decreasing = TRUE),
  nivells = sort(unique(df_cursos$nom_curs), decreasing = FALSE),
  assignatures = sort(unique(df_assignatures$nom_assignatura)),
  grups = sort(unique(df_grups$nom_grup), decreasing = FALSE),
  trimestre = c("Tots" = 0, "1r Trimestre" = 1, "2n Trimestre" = 2, "3r Trimestre" = 3)
)

# Llista de competències per als dropdowns de correlació
filter_choices$competencies <- c(
  "Llengua Catalana" = "PCAT", "Llengua Castellana" = "PCAST",
  "Llengua Anglesa" = "PANG", "Matemàtiques" = "PMAT", "Cultura Científica" = "PCIEN"
)

# Llista d'anys acadèmics on hi ha proves de competències
filter_choices$cursos_competencies <- sort(unique(df_proves_comp$any_academic), decreasing = TRUE)