# ./R/mod_assistencia.R

# --- Bloc UI del mòdul ---
mod_assistenciaUI <- function(id, choices_list) {
  ns <- NS(id)

  tagList(
    # Fila 1: Filtres Globals de la pestanya
    card(
      class = "mt-4",
      card_header("Filtres de selecció"),
      card_body(
        layout_columns(
          col_widths = c(3, 3, 2, 2, 2),
          pickerInput(
            inputId = ns("curs_academic"),
            label = "Curs acadèmic",
            choices = choices_list$cursos_academics,
            selected = choices_list$cursos_academics[1],
            options = pickerOptions(container = "body", actionsBox = TRUE)
          ),
          pickerInput(
            inputId = ns("nivell"),
            label = "Nivell",
            choices = choices_list$nivells,
            selected = choices_list$nivells[1],
            options = pickerOptions(container = "body")
          ),
          pickerInput(
            inputId = ns("grup"),
            label = "Grup",
            choices = c("Tots els grups" = "Tots", choices_list$grups),
            selected = "Tots",
            options = pickerOptions(container = "body")
          ),
          airDatepickerInput(
            inputId = ns("periode_inici"),
            label = "Període inici",
            value = floor_date(Sys.Date(), "year"),
            autoClose = TRUE,
            addon = "none",
            language = "es"
          ),
          airDatepickerInput(
            inputId = ns("periode_final"),
            label = "Període final",
            value = Sys.Date(),
            autoClose = TRUE,
            addon = "none",
            language = "es"
          )
        )
      )
    ),

    # Fila 2: Gràfics
    layout_columns(
      col_widths = c(6, 6),
      # Gràfic 1: Evolució de l'índex d'absentisme
      card(
        full_screen = TRUE,
        card_header(
          tags$h4("Evolució de l'índex d'absentisme", class = "mb-0"),
          tags$small("Seguiment trimestral del percentatge d'absències", class = "text-muted")
        ),
        card_body(
          dropdown(
            inputId = ns("dropdown_evolucio"),
            label = "Filtres del gràfic",
            icon = icon("filter"),
            status = "primary",
            container = "body",
            # Filtre per a Matèries
            pickerInput(
              inputId = ns("materies_evolucio"),
              label = "Mostra matèries:",
              choices = choices_list$assignatures,
              selected = choices_list$assignatures,
              multiple = TRUE,
              options = pickerOptions(actionsBox = TRUE, container = "body", selectedTextFormat = "count > 3")
            ),
            # Filtre per Tipus d'absència
            radioButtons(
              inputId = ns("tipus_absencia_evolucio"),
              label = "Tipus d'absència:",
              choices = c("Totes", "Justificades", "No justificades"),
              selected = "Totes",
              inline = TRUE
            )
          ),
          br(),
          shinycssloaders::withSpinner(plotlyOutput(ns("evolucio_absentisme_plot")), type = 6, color = "#2c3e50")
        )
      ),
      # Gràfic 2: Índex d'absentisme per matèria
      card(
        full_screen = TRUE,
        card_header(
          tags$h4("Índex d'absentisme per matèria", class = "mb-0"),
          tags$small("Comparativa del percentatge d'absències entre matèries", class = "text-muted")
        ),
        card_body(
          pickerInput(
            inputId = ns("tipus_absencia_materia"),
            label = "Selecciona el tipus d'absència:",
            choices = c(
              "Totes les absències" = "Totes",
              "Absències Justificades" = "Justificada",
              "Absències No Justificades" = "No justificada"
            ),
            selected = "Totes",
            options = pickerOptions(container = "body")
          ),
          shinycssloaders::withSpinner(plotlyOutput(ns("absentisme_materia_plot")), type = 6, color = "#2c3e50")
        )
      )
    ),

    # Fila 3: Taula de detall
    card(
      full_screen = TRUE,
      card_header(
        div(
          style = "display: flex; justify-content: space-between; align-items: center;",

          # Element esquerre: Títol i subtítol
          div(
            tags$h4(
              "Detall d'absentisme per alumne",
              # Icona d'informació amb tooltip
              tooltip(
                span(
                  icon("info-circle", class = "text-primary"),
                  style = "cursor: help; margin-left: 8px;"
                ),
                HTML("
                  <div style='text-align: left;'>
                    <strong>Definició del Risc d'Absentisme</strong><br>
                    Apareix una icona d'avís vermella quan el percentatge d'absentisme d'un alumne
                    <strong>supera el 20% en una matèria i trimestre concrets.</strong><br><br>
                    Aquest mètode permet detectar problemes localitzats (p. ex., dificultats amb una assignatura específica)
                    encara que l'absentisme general de l'alumne no sigui elevat.
                  </div>
                "),
                placement = "right"
              )
            ),
            tags$small("Cerca i filtra les absències per alumne, matèria i trimestre", class = "text-muted")
          ),

          # Element dret: Botó d'exportació
          downloadButton(ns("export_csv"), "Exportar a CSV", class = "btn-outline-primary btn-sm")
        )
      ),
      card_body(
        layout_columns(
          col_widths = c(4, 4, 4),
          selectInput(ns("materia_taula"), "Filtra per matèria", choices = c("Totes" = "Totes", choices_list$assignatures)),
          selectInput(ns("trimestre_taula"), "Filtra per trimestre", choices = c("Tots" = 0, "1r" = 1, "2n" = 2, "3r" = 3)),
          # Espai buit per alinear correctament els controls
          div()
        ),
        hr(),
        shinycssloaders::withSpinner(DT::dataTableOutput(ns("taula_absentisme")), type = 6, color = "#2c3e50")
      )
    )
  )
}

# --- Bloc Server del mòdul ---
mod_assistenciaServer <- function(id, df_assistencia, df_alumnes, df_assignatures, df_grups, df_cursos) {
  moduleServer(id, function(input, output, session) {
    # --- Funció auxiliar per embolcallar text ---
    wrap_labels <- function(text, width) {
      sapply(text, function(t) {
        paste(strwrap(t, width = width), collapse = "<br>")
      }, USE.NAMES = FALSE)
    }

    # 1. SINCRONITZACIÓ AUTOMÀTICA DE FILTRES DE DATES
    observeEvent(input$curs_academic,
      {
        req(input$curs_academic)
        any_inici_curs <- as.numeric(strsplit(input$curs_academic, "-")[[1]][1])
        data_inici <- as.Date(paste0(any_inici_curs, "-09-01"))
        data_fi <- as.Date(paste0(any_inici_curs + 1, "-06-30"))
        shinyWidgets::updateAirDateInput(session = session, inputId = "periode_inici", value = data_inici)
        shinyWidgets::updateAirDateInput(session = session, inputId = "periode_final", value = data_fi)
        # Forcem l'actualització del filtre de grups quan canvia l'any
        update_grups()
      },
      ignoreInit = FALSE,
      ignoreNULL = TRUE
    )

    # S'activa quan canvia el nivell
    observeEvent(input$nivell,
      {
        update_grups()
      },
      ignoreInit = TRUE,
      ignoreNULL = TRUE
    )

    # Funció auxiliar per actualitzar els grups
    update_grups <- function() {
      req(input$nivell, input$curs_academic)
      id_curs_seleccionat <- df_cursos %>%
        filter(nom_curs == input$nivell) %>%
        pull(id_curs)
      grups_disponibles <- df_grups %>%
        filter(id_curs == id_curs_seleccionat, any_academic == input$curs_academic) %>%
        distinct(nom_grup) %>%
        pull(nom_grup) %>%
        sort()
      choices_grups <- c("Tots els grups" = "Tots", grups_disponibles)
      shinyWidgets::updatePickerInput(session = session, inputId = "grup", choices = choices_grups, selected = "Tots")
    }


    # --- Dades de Context Unificades ---
    df_context_alumnes <- df_alumnes %>%
      inner_join(df_grups, by = c("id_grup", "any_academic")) %>%
      inner_join(df_cursos, by = "id_curs") %>%
      select(id_alumne, any_academic, nom, cognom, nom_grup, nom_curs)

    # --- Dades Reactives Filtrades ---
    dades_filtrades <- reactive({
      req(input$curs_academic, input$nivell, input$periode_inici, input$periode_final)

      assistencia_amb_any <- df_assistencia %>%
        mutate(
          any_curs = if_else(month(data_classe) >= 9, year(data_classe), year(data_classe) - 1),
          any_academic = paste0(any_curs, "-", any_curs + 1)
        )

      df_complet <- assistencia_amb_any %>%
        inner_join(df_context_alumnes, by = c("id_alumne", "any_academic")) %>%
        inner_join(df_assignatures, by = "id_assignatura")

      validate(need(nrow(df_complet) > 0, "Error de dades: No s'ha pogut establir una correspondència entre l'assistència i els alumnes registrats."))

      df_filtrat <- df_complet %>%
        filter(
          any_academic == input$curs_academic,
          nom_curs == input$nivell,
          data_classe >= input$periode_inici,
          data_classe <= input$periode_final
        )

      if (input$grup != "Tots") {
        df_filtrat <- df_filtrat %>% filter(nom_grup == input$grup)
      }

      validate(need(nrow(df_filtrat) > 0, "No s'han trobat dades d'assistència per als filtres seleccionats."))

      df_filtrat %>%
        mutate(
          hores_absencia = if_else(!present, as.numeric(difftime(hora_final, hora_inici, units = "hours")), 0),
          trimestre = case_when(
            month(data_classe) %in% 9:12 ~ 1,
            month(data_classe) %in% 1:3 ~ 2,
            month(data_classe) %in% 4:6 ~ 3,
            TRUE ~ NA_real_
          )
        )
    })

    # --- Gràfic 1: Evolució de l'índex d'absentisme ---
    output$evolucio_absentisme_plot <- renderPlotly({
      df_graf <- dades_filtrades()
      validate(need(nrow(df_graf) > 0, "No hi ha dades per als filtres principals."))

      df_graf <- df_graf %>% filter(nom_assignatura %in% input$materies_evolucio)

      # LÒGICA DE CÀLCUL
      df_resum <- df_graf %>%
        group_by(trimestre, nom_assignatura) %>%
        summarise(
          total_hores_lectives = n(),
          hores_absents = case_when(
            input$tipus_absencia_evolucio == "Justificades" ~ sum(if_else(causa_absencia == "Justificada" & !is.na(causa_absencia), hores_absencia, 0), na.rm = TRUE),
            input$tipus_absencia_evolucio == "No justificades" ~ sum(if_else(causa_absencia == "No justificada" & !is.na(causa_absencia), hores_absencia, 0), na.rm = TRUE),
            TRUE ~ sum(hores_absencia, na.rm = TRUE)
          ),
          .groups = "drop"
        ) %>%
        filter(!is.na(trimestre)) %>%
        mutate(index_absentisme = (hores_absents / total_hores_lectives) * 100)

      validate(need(nrow(df_resum) > 0, "Sense dades per a les matèries seleccionades."))

      plot_ly(df_resum, x = ~trimestre, y = ~index_absentisme, color = ~nom_assignatura, type = "scatter", mode = "lines+markers", line = list(shape = "spline")) %>%
        layout(yaxis = list(title = "Percentatge d'absències (%)", ticksuffix = "%"), xaxis = list(title = "Trimestre", tickmode = "array", tickvals = c(1, 2, 3), ticktext = c("1r", "2n", "3r")), legend = list(orientation = "h", xanchor = "center", x = 0.5, y = -0.2)) %>%
        config(
          modeBarButtonsToRemove = c("select2d", "lasso2d", "toggleSpikelines", "hoverClosestCartesian", "hoverCompareCartesian"),
          displaylogo = FALSE
        )
    })

    # --- Gràfic 2: Índex d'absentisme per matèria ---
    output$absentisme_materia_plot <- renderPlotly({
      df_graf <- dades_filtrades()
      validate(need(nrow(df_graf) > 0, "No hi ha dades per als filtres principals."))

      # <<-- Lògica per a les tres opcions -->>
      df_resum <- df_graf %>%
        group_by(nom_assignatura) %>%
        summarise(
          total_hores_lectives = n(),
          hores_absents = case_when(
            input$tipus_absencia_materia == "Justificada" ~ sum(if_else(causa_absencia == "Justificada" & !is.na(causa_absencia), hores_absencia, 0), na.rm = TRUE),
            input$tipus_absencia_materia == "No justificada" ~ sum(if_else(causa_absencia == "No justificada" & !is.na(causa_absencia), hores_absencia, 0), na.rm = TRUE),
            TRUE ~ sum(hores_absencia, na.rm = TRUE) # Aquest és el cas per a "Totes"
          ),
          .groups = "drop"
        ) %>%
        mutate(
          index_absentisme = (hores_absents / total_hores_lectives) * 100,
          nom_assignatura_wrap = wrap_labels(nom_assignatura, 15)
        )

      validate(need(nrow(df_resum) > 0, "Sense dades per al tipus d'absència seleccionat."))

      plot_ly(
        df_resum,
        x = ~ reorder(nom_assignatura, -index_absentisme),
        y = ~index_absentisme,
        type = "bar",
        marker = list(color = "#3498db"),
        text = ~ paste0(round(index_absentisme, 1), "%"),
        textposition = "auto",
        hovertemplate = "<b>%{customdata}</b><br>Absentisme: %{y:.1f}%<extra></extra>",
        customdata = ~nom_assignatura
      ) %>%
        layout(
          yaxis = list(title = "Percentatge d'absències (%)", ticksuffix = "%"),
          xaxis = list(
            title = "",
            categoryorder = "array",
            categoryarray = ~ reorder(nom_assignatura, -index_absentisme),
            tickmode = "array",
            tickvals = ~nom_assignatura,
            ticktext = ~nom_assignatura_wrap
          ),
          margin = list(b = 100)
        ) %>%
        config(
          modeBarButtonsToRemove = c("select2d", "lasso2d", "autoscale", "toggleSpikelines", "hoverClosestCartesian", "hoverCompareCartesian"),
          displaylogo = FALSE
        )
    })

    # --- Taula de dades ---
    output$taula_absentisme <- DT::renderDataTable({
      # 1. Partim de les dades ja filtrades pels controls principals
      df_taula_pre <- dades_filtrades()

      # 2. Apliquem els filtres interns de la taula (Matèria i Trimestre)
      if (input$materia_taula != "Totes") {
        df_taula_pre <- df_taula_pre %>% filter(nom_assignatura == input$materia_taula)
      }
      trimestre_sel <- as.numeric(input$trimestre_taula)
      if (trimestre_sel != 0) {
        df_taula_pre <- df_taula_pre %>% filter(trimestre == trimestre_sel)
      }

      # 3. Agrupem per alumne, matèria i trimestre per calcular el risc
      df_taula <- df_taula_pre %>%
        filter(!is.na(trimestre)) %>% # Ens assegurem de no tenir trimestres buits
        group_by(id_alumne, nom, cognom, nom_grup, nom_assignatura, trimestre) %>%
        summarise(
          hores_totals_absencia = sum(hores_absencia, na.rm = TRUE),
          total_hores_lectives = n(),
          .groups = "drop"
        ) %>%
        # Calculem el percentatge i només ens quedem amb els casos on hi ha hagut absències
        mutate(percentatge_absentisme = (hores_totals_absencia / total_hores_lectives) * 100) %>%
        filter(hores_totals_absencia > 0) %>%
        # Ordenem per mostrar els casos més greus primer
        arrange(desc(percentatge_absentisme)) %>%
        # Creem les columnes finals, incloent la de Risc
        mutate(
          `% Absentisme` = paste0(round(percentatge_absentisme, 2), " %"),
          `Risc?` = if_else(
            percentatge_absentisme >= 20, # Llindar de risc del 20%
            as.character(icon("warning", class = "text-danger", title = "Absentisme elevat")),
            ""
          ),
          Trimestre = paste0(trimestre, "r")
        ) %>%
        # Seleccionem i reanomenem les columnes per a la visualització final
        select(
          Cognom = cognom,
          Nom = nom,
          Grup = nom_grup,
          Matèria = nom_assignatura,
          Trimestre,
          `% Absentisme`,
          `Hores Absència` = hores_totals_absencia,
          `Risc?`
        )

      validate(need(nrow(df_taula) > 0, "No hi ha alumnes amb absències per a aquests filtres."))

      DT::datatable(df_taula, escape = FALSE, rownames = FALSE, options = list(pageLength = 8))
    })

    # --- Descàrrega CSV ---
    output$export_csv <- downloadHandler(
      filename = function() {
        paste0("absentisme_", Sys.Date(), ".csv")
      },
      content = function(file) {
        # Reutilitzem la lògica de la taula per a consistència
        df_export_pre <- dades_filtrades()
        if (input$materia_taula != "Totes") {
          df_export_pre <- df_export_pre %>% filter(nom_assignatura == input$materia_taula)
        }
        trimestre_sel <- as.numeric(input$trimestre_taula)
        if (trimestre_sel != 0) {
          df_export_pre <- df_export_pre %>% filter(trimestre == trimestre_sel)
        }
        df_export <- df_export_pre %>%
          group_by(id_alumne, nom, cognom, nom_grup) %>%
          summarise(
            hores_totals_absencia = sum(hores_absencia, na.rm = TRUE),
            total_hores_lectives = n(),
            percentatge_absentisme = (hores_totals_absencia / total_hores_lectives) * 100,
            .groups = "drop"
          ) %>%
          filter(hores_totals_absencia > 0) %>%
          select(cognom, nom, grup = nom_grup, percentatge_absentisme, hores_absencia = hores_totals_absencia)

        write.csv(df_export, file, row.names = FALSE, na = "")
      }
    )
  })
}
