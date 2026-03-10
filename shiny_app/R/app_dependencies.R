# --- DEPENDÈNCIES I DEFINICIONS SEGURES PER A L'APP ---

# Càrrega de llibreries
# library(DBI)
# library(RPostgres)
# library(tzdb)
# library(arrow)
# library(dplyr)
# library(tidyr)
# library(shiny)
# library(bslib)
# library(shinyWidgets)
# library(shinyjs)
# library(shinycssloaders)
# library(scales)
# library(DT)
# library(fontawesome)
# library(ggplot2)
# library(plotly)
# library(lubridate)
# library(here)
# library(rsconnect)

# Càrrega de mòduls
# source("R/mod_visio_general.R")
# source("R/mod_rendiment_academic.R")
# source("R/mod_assistencia.R")
# source("R/mod_competencies.R")
source(here::here("shiny_app", "R", "mod_visio_general.R"))
source(here::here("shiny_app", "R", "mod_rendiment_academic.R"))
source(here::here("shiny_app", "R", "mod_assistencia.R"))
source(here::here("shiny_app", "R", "mod_competencies.R"))

# Funció de càrrega de dades
load_data <- function(table_name) {
  if (file.exists("config.R")) {
    source("config.R")
  }
  
  if (exists("DATA_SOURCE") && DATA_SOURCE == "postgresql") {
    con <- DBI::dbConnect(RPostgres::Postgres(),
                          host = DB_HOST, port = as.numeric(DB_PORT), dbname = DB_NAME,
                          user = DB_USER, password = DB_PASSWORD
    )
    data <- DBI::dbReadTable(con, table_name)
    DBI::dbDisconnect(con)
    return(data)
  } else if (exists("DATA_SOURCE") && DATA_SOURCE == "parquet") {
    file_path <- file.path(PARQUET_DIR, paste0(table_name, ".parquet"))
    if (file.exists(file_path)) {
      data <- arrow::read_parquet(file_path)
      return(data)
    } else {
      stop(paste("Fitxer Parquet no trobat:", file_path))
    }
  } else {
    # Si DATA_SOURCE no existeix (com en els tests), no fem res o llancem un avís
    warning("DATA_SOURCE no definida. No es carregaran dades reals.")
    return(data.frame()) # Retornem un dataframe buit
  }
}

# Base de dades d'usuaris simplificada per a un sol usuari/rol
users_db <- data.frame(
  username = c("avalua_tfg"),
  password = c("uoc_tfg"),
  role = c("Avaluador"),
  full_name = c("Sr/a Avaluador/a"),
  stringsAsFactors = FALSE
)

# Funció d'autenticació
authenticate_user <- function(username, password) {
  user_row <- users_db[users_db$username == username & users_db$password == password, ]
  if (nrow(user_row) == 1) {
    return(list(authenticated = TRUE, role = user_row$role, name = user_row$full_name))
  } else {
    return(list(authenticated = FALSE, role = NULL, name = NULL))
  }
}