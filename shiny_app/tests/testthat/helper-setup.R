# Canviem l'opció de dplyr per evitar avisos
options(dplyr.summarise.inform = FALSE)

# Carreguem les llibreries necessàries
library(withr)
library(testthat)
library(shiny)
library(dplyr)
library(lubridate)

# Trobem l'arrel de l'app (puja dos nivells des de 'tests/testthat')
app_root <- test_path("../..")

# Canviem el directori de treball temporalment per carregar les dependències
with_dir(app_root, {
  # Carreguem les funcions de la nostra app
  source("R/app_dependencies.R", local = TRUE)
})