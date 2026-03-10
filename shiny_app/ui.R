# Paquets per construir la interfície d'usuari (UI)
library(shiny)
library(bslib)
library(shinyWidgets)
library(shinycssloaders)
library(fontawesome)
library(DT)
library(plotly)
library(shinyjs)

# Bloc d'interfície d'usuari (UI) per a l'aplicació Shiny
ui <- page_fillable(
  theme = bs_theme(
    bootswatch = "flatly",
    primary = "#2c3e50",
    secondary = "#18bc9c",
    base_font = font_google("Source Sans Pro"),
    heading_font = font_google("Roboto Slab")
  ),
  useShinyjs(),

  # CSS personalitzat per a l'estilització
  tags$head(
    tags$style(HTML("
      .login-container {
        background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
        min-height: 100vh;
        display: flex;
        align-items: center;
        justify-content: center;
      }

      .login-card {
        background: rgba(255, 255, 255, 0.95);
        backdrop-filter: blur(10px);
        border-radius: 20px;
        box-shadow: 0 20px 40px rgba(0, 0, 0, 0.1);
        border: none;
        max-width: 450px;
        width: 90%;
        margin: auto;
      }

      .school-logo {
        width: 80px;
        height: 80px;
        background: linear-gradient(45deg, #667eea, #764ba2);
        border-radius: 50%;
        display: flex;
        align-items: center;
        justify-content: center;
        margin: 0 auto 20px auto;
        color: white;
        font-size: 2rem;
      }

      .login-title {
        color: #2c3e50;
        text-align: center;
        font-weight: 600;
        margin-bottom: 30px;
      }

      .form-control {
        border-radius: 10px;
        border: 2px solid #e8f4fd;
        padding: 12px 15px;
        transition: all 0.3s ease;
      }

      .form-control:focus {
        border-color: #667eea;
        box-shadow: 0 0 0 0.2rem rgba(102, 126, 234, 0.25);
      }

      .btn-login {
        background: linear-gradient(45deg, #667eea, #764ba2);
        border: none;
        border-radius: 10px;
        padding: 12px 30px;
        font-weight: 600;
        text-transform: uppercase;
        letter-spacing: 1px;
        transition: all 0.3s ease;
        width: 100%;
      }

      .btn-login:hover {
        transform: translateY(-2px);
        box-shadow: 0 10px 20px rgba(102, 126, 234, 0.3);
      }

      .alert-error {
        background-color: #f8d7da;
        border: 1px solid #f5c6cb;
        color: #721c24;
        border-radius: 10px;
        margin-top: 15px;
      }

      .dashboard-container {
        background: #f8f9fa;
        min-height: 100vh;
        padding: 20px;
      }

      .navbar-custom {
        background: linear-gradient(45deg, #667eea, #764ba2);
        border: none;
        box-shadow: 0 2px 10px rgba(0, 0, 0, 0.1);
      }

      .user-info {
        color: white;
        margin-right: 15px;
      }

      .logout-btn {
        background: rgba(255, 255, 255, 0.2);
        border: 1px solid rgba(255, 255, 255, 0.3);
        color: white;
        border-radius: 5px;
      }

      .logout-btn:hover {
        background: rgba(255, 255, 255, 0.3);
        color: white;
      }
    "))
  ),

  # Bloc condicional per a la pàgina de login
  conditionalPanel(
    condition = "!output.authenticated",
    div(
      class = "login-container",
      div(
        class = "container",
        div(
          class = "row justify-content-center",
          div(
            class = "col-md-6",
            div(
              class = "login-card card",
              div(
                class = "card-body p-5",
                # Logo del centre educatiu
                div(
                  class = "school-logo",
                  fa_i("graduation-cap")
                ),

                # Títol de la pàgina de login
                h2(class = "login-title", "Institut Athanor"),
                h5(class = "text-center text-muted mb-4", "Sistema d'Informació"),

                # Formulari de login
                div(
                  id = "login-form",
                  div(
                    class = "mb-3",
                    tags$label("Usuari", class = "form-label"),
                    textInput("username", NULL,
                      placeholder = "Introdueix el teu usuari",
                      width = "100%"
                    )
                  ),
                  div(
                    class = "mb-3",
                    tags$label("Contrasenya", class = "form-label"),
                    passwordInput("password", NULL,
                      placeholder = "Introdueix la teva contrasenya",
                      width = "100%"
                    )
                  ),
                  div(
                    class = "mb-3",
                    checkboxInput("remember_me", "Recorda les meves dades", value = FALSE)
                  ),
                  actionButton("login_btn", "Iniciar la sessió",
                    class = "btn btn-primary btn-login",
                    width = "100%"
                  ),

                  # Missatge d'error de login
                  uiOutput("login_error")
                ),

                # Credencials d'accés per a l'usuari de prova
                hr(),
                div(
                  class = "text-center",
                  h6("Credencials:", class = "text-muted"),
                  tags$small(
                    class = "text-muted",
                    "Usuari: avalua_tfg | Contrasenya: uoc_tfg"
                  )
                )
              )
            )
          )
        )
      )
    )
  )
)
