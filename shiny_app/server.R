# Paquets per a la lògica del servidor
library(shiny)
library(dplyr)
library(tidyr)
library(ggplot2)
library(plotly)
library(DT)
library(scales)
library(lubridate)
library(shinyjs)

# Bloc Server de l'aplicació Shiny
server <- function(input, output, session) {
  # Valors reactius per a l'autenticació
  values <- reactiveValues(
    authenticated = FALSE,
    user_role = NULL,
    user_name = NULL,
    login_attempts = 0
  )

  # Sorida reactiva per a l'estat d'autenticació
  output$authenticated <- reactive({
    values$authenticated
  })
  outputOptions(output, "authenticated", suspendWhenHidden = FALSE)

  # Observer per al botó de login
  observeEvent(input$login_btn, {
    req(input$username, input$password)

    # Simulem un procés d'autenticació
    shinyjs::disable("login_btn")
    shinyjs::html("login_btn", "Accedint...")
    Sys.sleep(0.5)
    auth_result <- authenticate_user(input$username, input$password)

    if (auth_result$authenticated) {
      values$authenticated <- TRUE
      values$user_role <- auth_result$role
      values$user_name <- auth_result$name
      values$login_attempts <- 0

      showNotification(
        paste("Benvingut/da,", auth_result$name, "!"),
        type = "default",
        duration = 3
      )

      removeUI("body > *") # Neteja la pàgina de login
      insertUI(
        selector = "body",
        where = "afterBegin",
        ui = div(
          class = "dashboard-container",
          # 1. Barra de navegació superior
          div(
            class = "navbar navbar-custom mb-4",
            div(
              class = "container-fluid",
              div(
                class = "navbar-brand text-white",
                fa_i("graduation-cap", class = "me-2"),
                "Institut Athanor - SI"
              ),
              div(
                class = "navbar-nav ms-auto d-flex flex-row align-items-center",
                span(
                  class = "user-info",
                  paste("Benvingut/da,", values$user_name)
                ),
                actionButton("logout_btn", "Tancar la sessió",
                  class = "btn logout-btn btn-sm"
                )
              )
            )
          ),

          # 2. Contingut principal amb pestanyes
          div(
            class = "container-fluid",
            navset_tab(
              id = "main_tabs",
              # --- PESTANYA "VISIÓ GENERAL" ---
              nav_panel(
                title = "Visió General",
                icon = fa_i("house"),
                # Crida al bloc UI del mòdul "Visió General"
                mod_visio_generalUI("vision_general")
              ),
              # --- PESTANYA "RENDIMENT ACADÈMIC" ---
              nav_panel(
                title = "Rendiment Acadèmic",
                icon = fa_i("chart-line"),
                # Crida al bloc UI del mòdul "Rendiment Acadèmic"
                mod_rendiment_academicUI(
                  "rendiment_academic",
                  # Passem les llistes de valors necessàries
                  choices_list = filter_choices
                )
              ),
              # --- PESTANYA "ASSISTÈNCIA I ABSENTISME" ---
              nav_panel(
                title = "Assistència i Absentisme",
                icon = fa_i("clipboard-check"),
                # Crida al bloc UI del mòdul "Assistència i Absentisme"
                mod_assistenciaUI(
                  "assistencia_absentisme",
                  # Passem les llistes de valors necessàries
                  choices_list = filter_choices
                )
              ),
              # --- PESTANYA "PROVES DE COMPETÈNCIES" ---
              nav_panel(
                title = "Proves de Competències",
                icon = fa_i("tachometer-alt"),
                # Crida al bloc UI del mòdul "Proves de Competències"
                mod_competenciesUI(
                  "competencies",
                  # Passem les llistes de valors necessàries
                  choices_list = list(
                    cursos_academics = filter_choices$cursos_competencies,
                    competencies = filter_choices$competencies
                  )
                )
              )
            )
          )
        )
      )
    } else {
      # Lògica d'error de login
      values$login_attempts <- values$login_attempts + 1
      output$login_error <- renderUI({
        div(
          class = "alert alert-error",
          fa_i("exclamation-triangle", class = "me-2"),
          "Nom d'usuari o contrasenya no vàlids. Si us plau, torneu-ho a intentar.",
          if (values$login_attempts >= 3) {
            tags$br()
            tags$small("S'han detectat diversos intents erronis. Poseu-vos en contacte amb el servei d'assistència tècnica.")
          }
        )
      })
      shinyjs::enable("login_btn")
      shinyjs::html("login_btn", "Inicia la sessió")
      updateTextInput(session, "password", value = "")
    }
  })

  # Bloc Server del mòdul "Visió General"
  mod_visio_generalServer(
    id = "vision_general",
    df_notes = df_notes,
    df_alumnes = df_alumnes,
    df_assignatures = df_assignatures,
    df_assistencia = df_assistencia,
    df_grups = df_grups,
    df_cursos = df_cursos,
    df_proves_comp = df_proves_comp
  )

  # Bloc Server del mòdul "Rendiment Acadèmic"
  mod_rendiment_academicServer(
    id = "rendiment_academic",
    df_notes = df_notes,
    df_alumnes = df_alumnes,
    df_assignatures = df_assignatures,
    df_grups = df_grups,
    df_professors = df_professors,
    df_cursos = df_cursos,
    choices_list = filter_choices
  )

  # Bloc Server del mòdul "Assistència i Absentisme"
  mod_assistenciaServer(
    id = "assistencia_absentisme",
    df_assistencia = df_assistencia,
    df_alumnes = df_alumnes,
    df_assignatures = df_assignatures,
    df_grups = df_grups,
    df_cursos = df_cursos
  )

  # Bloc Server del mòdul "Proves de Competències"
  mod_competenciesServer(
    id = "competencies",
    df_proves_comp = df_proves_comp,
    df_alumnes = df_alumnes,
    df_grups = df_grups,
    df_est_agr_comp = df_est_agr_comp,
    df_notes = df_notes,
    df_assistencia = df_assistencia
  )

  # Observer per al botó de logout
  observeEvent(input$logout_btn, {
    showModal(modalDialog(
      title = "Confirma el tancament de sessió",
      "Segur que vols tancar la sessió?",
      footer = tagList(
        modalButton("Cancel·la"),
        actionButton("confirm_logout", "Tanca la sessió", class = "btn-danger")
      )
    ))
  })

  # Confirmació de logout
  observeEvent(input$confirm_logout, {
    removeModal()
    session$reload()
  })

  # Gestió de l'event "Enter" al camp de contrasenya
  observeEvent(input$password, {
    if (length(input$password) > 0) {
      runjs("
        $('#password').keypress(function(e) {
          if (e.which == 13) {
            $('#login_btn').click();
          }
        });
      ")
    }
  })
}
