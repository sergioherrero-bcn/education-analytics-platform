# ./R/mod_rendiment_academic.R

# Bloc UI del mòdul
mod_rendiment_academicUI <- function(id, choices_list) {
  ns <- NS(id)

  tagList(
    # Fila 1: Filtres globals de la pestanya
    card(
      class = "mt-4",
      card_header("Filtres de selecció"),
      card_body(
        layout_columns(
          col_widths = c(4, 4, 4),
          pickerInput(
            inputId = ns("curs_academic"),
            label = "Curs acadèmic",
            choices = choices_list$cursos_academics,
            selected = choices_list$cursos_academics[1],
            options = pickerOptions(actionsBox = TRUE, container = "body")
          ),
          pickerInput(
            inputId = ns("nivell"),
            label = "Nivell",
            choices = choices_list$nivells,
            selected = choices_list$nivells[1],
            options = pickerOptions(actionsBox = TRUE, container = "body")
          ),
          pickerInput(
            inputId = ns("trimestre"),
            label = "Trimestre",
            choices = choices_list$trimestre,
            selected = 0,
            options = pickerOptions(container = "body")
          )
        )
      )
    ),

    # Fila 2: Gràfics superiors
    layout_columns(
      col_widths = 6,
      # Gràfic 1: Nota mitjana per matèria
      card(
        full_screen = TRUE,
        card_header(
          tags$h4("Nota mitjana per matèria", class = "mb-0"),
          tags$small("Comparativa de la nota mitjana entre grups", class = "text-muted")
        ),
        shinycssloaders::withSpinner(plotlyOutput(ns("nota_mitjana_materia")), type = 6, color = "#2c3e50")
      ),
      # Gràfic 2: Evolució de la nota mitjana
      card(
        full_screen = TRUE,
        card_header(
          tags$h4("Evolució de la nota mitjana", class = "mb-0"),
          tags$small("Seguiment trimestral de les notes mitjanes", class = "text-muted")
        ),
        shinycssloaders::withSpinner(plotlyOutput(ns("evolucio_nota_mitjana")), type = 6, color = "#2c3e50")
      )
    ),

    # Fila 3: Gràfics inferiors
    layout_columns(
      col_widths = 6,
      # Gràfic 3: Distribució de notes
      card(
        full_screen = TRUE,
        card_header(
          tags$h4("Distribució de notes per matèria", class = "mb-0"),
          tags$small("Histograma de freqüència de les qualificacions", class = "text-muted")
        ),
        card_body(
          # --- Implementació del Dropdown amb filtres ---
          dropdown(
            inputId = ns("dropdown_distribucio"),
            label = "Filtres del gràfic",
            icon = icon("sliders-h"),
            status = "primary",
            width = "300px",
            tooltip = tooltipOptions(title = "Filtra per matèria i grup"),

            # Filtre 1: Matèria
            pickerInput(
              inputId = ns("materia_distribucio"),
              label = "Selecciona una matèria:",
              choices = choices_list$assignatures,
              selected = choices_list$assignatures[1],
              options = pickerOptions(container = "body")
            ),

            # Filtre 2: Filtre per a Grup
            pickerInput(
              inputId = ns("grup_distribucio"),
              label = "Selecciona un grup:",
              choices = NULL,
              selected = NULL,
              options = pickerOptions(container = "body")
            )
          ),

          # Afegim un espai entre el botó i el gràfic
          br(),
          shinycssloaders::withSpinner(plotlyOutput(ns("distribucio_notes")), type = 6, color = "#2c3e50")
        )
      ),
      # Gràfic 4: Percentatge d'alumnat suspès
      card(
        full_screen = TRUE,
        card_header(
          tags$h4("Percentatge d'alumnat suspès", class = "mb-0"),
          tags$small("Comparativa del percentatge de suspensos entre matèries", class = "text-muted")
        ),
        card_body(
          style = "padding-top: 25px;",
          shinycssloaders::withSpinner(
            plotlyOutput(ns("proporcio_aprovats_suspensos"), height = "400px"), type = 6, color = "#2c3e50"
          )
        )
      )
    ),

    # Fila 4: Taula de dades
    card(
      full_screen = TRUE,
      card_header(
        div(
          style = "display: flex; justify-content: space-between; align-items: center;",

          # Element esquerre: Títol i subtítol
          div(
            tags$h4("Detall de notes", class = "mb-0"),
            tags$small("Cerca i filtra totes les qualificacions registrades", class = "text-muted")
          ),

          # Element dret: Botó d'exportació
          downloadButton(
            ns("export_csv"),
            "Exportar",
            class = "btn-outline-primary btn-sm",
            icon = icon("download")
          )
        )
      ),
      card_body(
        DT::dataTableOutput(ns("taula_notes_detall"))
      )
    )
  )
}

# Bloc Server del mòdul
mod_rendiment_academicServer <- function(id, df_notes, df_alumnes, df_assignatures, df_grups, df_professors, df_cursos, choices_list) {
  moduleServer(id, function(input, output, session) {
    # --- Observador per actualitzar el filtre de grups ---
    observeEvent(input$nivell,
      {
        # Assegurem que input$nivell té un valor abans de continuar
        req(input$nivell)

        # 1. Trobar l'ID del curs corresponent al nivell seleccionat
        id_curs_seleccionat <- df_cursos %>%
          filter(nom_curs == input$nivell) %>%
          pull(id_curs)

        # 2. Filtrar els grups que pertanyen a aquest ID de curs
        grups_disponibles <- df_grups %>%
          filter(id_curs %in% id_curs_seleccionat) %>%
          pull(nom_grup) %>%
          unique() %>%
          sort()

        # 3. Crear la llista d'opcions, incloent-hi "Tots"
        choices_actualitzades <- c("Tots" = "Tots", grups_disponibles)

        # 4. Actualitzar el pickerInput del dropdown
        updatePickerInput(
          session = session,
          inputId = "grup_distribucio",
          choices = choices_actualitzades,
          selected = "Tots" # Sempre seleccionem "Tots" per defecte en un canvi
        )
      },
      ignoreNULL = TRUE,
      ignoreInit = FALSE
    )

    # --- Dades Reactives ---
    # Creem una base de dades reactiva que s'actualitza quan canvien els filtres principals
    dades_filtrades <- reactive({
      req(input$curs_academic, input$nivell, !is.null(input$trimestre))

      df_complet <- df_alumnes %>%
        inner_join(df_grups, by = c("id_grup", "any_academic")) %>%
        inner_join(df_cursos, by = "id_curs") %>%
        left_join(df_notes, by = "id_alumne") %>%
        left_join(df_assignatures, by = "id_assignatura") %>%
        left_join(df_professors, by = "id_professor")

      df <- df_complet %>%
        filter(any_academic == input$curs_academic) %>%
        filter(nom_curs == input$nivell)

      # Assegurem que el filtre de trimestre sigui numèric
      trimestre_seleccionat <- as.numeric(input$trimestre)
      if (trimestre_seleccionat != 0) {
        df <- df %>% filter(trimestre == trimestre_seleccionat)
      }

      df
    })

    # --- LÒGICA DELS GRÀFICS PLOTLY ---
    # --- Gràfic 1: Nota mitjana per matèria (Barres) ---
    output$nota_mitjana_materia <- renderPlotly({
      wrap_labels <- function(text, width) {
        sapply(text, function(t) {
          paste(strwrap(t, width = width), collapse = "<br>")
        }, USE.NAMES = FALSE)
      }

      df_graf <- dades_filtrades() %>%
        filter(!is.na(nota)) %>%
        group_by(nom_assignatura, nom_grup) %>%
        summarise(nota_mitjana = mean(nota, na.rm = TRUE), .groups = "drop") %>%
        mutate(nom_assignatura_wrap = wrap_labels(nom_assignatura, 15))

      if (nrow(df_graf) == 0) {
        return(plot_ly() %>% layout(title = "No hi ha dades per a la selecció actual."))
      }

      plot_ly(
        df_graf,
        x = ~nom_assignatura_wrap,
        y = ~nota_mitjana,
        color = ~nom_grup,
        type = "bar",
        hovertemplate = paste(
          "<b>%{customdata}</b><br><br>",
          "Grup: %{fullData.name}<br>",
          "Nota mitjana: %{y:.2f}",
          "<extra></extra>"
        ),
        customdata = ~nom_assignatura
      ) %>%
        layout(
          yaxis = list(title = "Nota mitjana", range = c(0, 10)),
          xaxis = list(
            title = "",
            showgrid = FALSE,
            categoryorder = "array",
            categoryarray = ~nom_assignatura_wrap
          ),
          barmode = "group",
          legend = list(
            orientation = "h",
            xanchor = "center",
            x = 0.5,
            y = -0.25
          ),
          margin = list(b = 100)
        ) %>%
        config(
          # Afegim en aquest cas la funcionalitat de hover múltiple per facilitar la comparació
          modeBarButtonsToRemove = c("select2d", "lasso2d", "autoscale", "toggleSpikelines"),
          displaylogo = FALSE
        )
    })

    # --- Gràfic 2: Evolució de la nota mitjana (Línies) ---
    output$evolucio_nota_mitjana <- renderPlotly({
      df_graf <- dades_filtrades() %>%
        filter(!is.na(nota)) %>%
        group_by(trimestre, nom_assignatura) %>%
        summarise(nota_mitjana = mean(nota, na.rm = TRUE), .groups = "drop")

      if (nrow(df_graf) == 0) {
        return(plot_ly() %>% layout(title = "No hi ha dades per a la selecció actual."))
      }

      plot_ly(
        df_graf,
        x = ~trimestre,
        y = ~nota_mitjana,
        color = ~nom_assignatura,
        type = "scatter",
        mode = "lines+markers",
        line = list(width = 3, shape = "spline"),
        marker = list(size = 8),
        hovertemplate = "Nota: %{y:.2f}<extra></extra>"
      ) %>%
        layout(
          yaxis = list(title = "Nota mitjana", range = c(0, 10.5), showgrid = TRUE),
          xaxis = list(
            title = list(text = "Trimestre", standoff = 25),
            tickmode = "array",
            tickvals = c(1, 2, 3),
            ticktext = c("1r Trimestre", "2n Trimestre", "3r Trimestre"),
            showgrid = FALSE
          ),
          hovermode = "x unified",
          legend = list(
            orientation = "h",
            xanchor = "center",
            x = 0.5,
            y = -0.3
          ),
          margin = list(b = 120, t = 20)
        ) %>%
        config(
          modeBarButtonsToRemove = c("select2d", "lasso2d", "toggleSpikelines", "hoverClosestCartesian", "hoverCompareCartesian"),
          displaylogo = FALSE
        )
    })

    # --- Gràfic 3: Distribució de notes (Histograma) ---
    output$distribucio_notes <- renderPlotly({
      # Esperem que els dos filtres del dropdown tinguin un valor
      req(input$materia_distribucio, input$grup_distribucio)

      # Comencem amb les dades ja filtrades pels controls principals
      df_graf <- dades_filtrades() %>%
        filter(nom_assignatura == input$materia_distribucio)

      if (input$grup_distribucio != "Tots") {
        df_graf <- df_graf %>%
          filter(nom_grup == input$grup_distribucio)
      }

      if (nrow(df_graf) == 0) {
        return(plot_ly() %>% layout(title = "No hi ha dades per a la selecció actual."))
      }

      plot_ly(df_graf,
        x = ~nota, type = "histogram", nbinsx = 10,
        marker = list(color = "#2c3e50"),
        hovertemplate = "Rang de nota: %{x}<br>Alumnes: %{y}<extra></extra>"
      ) %>%
        layout(
          yaxis = list(title = "Volum d'alumnes"),
          xaxis = list(title = "Nota", range = c(0, 10)),
          bargap = 0.1
        ) %>%
        config(
          modeBarButtonsToRemove = c("select2d", "lasso2d", "autoscale", "toggleSpikelines", "hoverClosestCartesian", "hoverCompareCartesian"),
          displaylogo = FALSE
        )
    })

    # --- Gràfic 4: Percentatge d'alumnat suspès ---
    output$proporcio_aprovats_suspensos <- renderPlotly({
      # Funció per fer el wrap dels labels llargs
      wrap_labels <- function(text, width) {
        sapply(text, function(t) {
          paste(strwrap(t, width = width), collapse = "<br>")
        }, USE.NAMES = FALSE)
      }

      # Preparació de les dades
      df_graf <- dades_filtrades() %>%
        filter(!is.na(nota)) %>%
        mutate(resultat = ifelse(nota >= 5, "Aproven", "Suspenen")) %>%
        count(nom_assignatura, resultat) %>%
        group_by(nom_assignatura) %>%
        mutate(
          total_n = sum(n),
          percentatge = n / total_n
        ) %>%
        ungroup() %>%
        filter(resultat == "Suspenen") %>%
        mutate(
          percentatge_per_grafic = percentatge * 100,
          text_hover = paste0(
            "Suspesos: ", n, " alumnes de ", total_n, " (",
            scales::percent(percentatge, accuracy = 0.01), ")"
          )
        ) %>%
        mutate(nom_assignatura_wrap = wrap_labels(nom_assignatura, 15))

      # Comprovem si hi ha dades per mostrar
      if (nrow(df_graf) == 0) {
        return(plot_ly() %>% layout(title = "Felicitats! No hi ha suspensos per a la selecció actual."))
      }

      plot_ly(
        df_graf,
        x = ~nom_assignatura_wrap,
        y = ~percentatge_per_grafic,
        type = "bar",
        marker = list(color = "#e74c3c"),
        text = ~text_hover,
        hovertemplate = "<b>%{customdata}</b><br><br>%{text}<extra></extra>",
        customdata = ~nom_assignatura
      ) %>%
        layout(
          yaxis = list(
            title = "Percentatge d'alumnat suspès",
            ticksuffix = "%",
            range = c(0, max(df_graf$percentatge_per_grafic, na.rm = TRUE) * 1.15 + 1)
          ),
          xaxis = list(
            title = "",
            categoryorder = "array",
            categoryarray = ~nom_assignatura_wrap
          ),
          margin = list(b = 100, t = 80)
        ) %>%
        config(
          modeBarButtonsToRemove = c("select2d", "lasso2d", "autoscale", "toggleSpikelines", "hoverClosestCartesian", "hoverCompareCartesian"),
          displaylogo = FALSE
        )
    })

    # --- Taula de dades ---
    output$taula_notes_detall <- DT::renderDataTable({
      df_taula <- dades_filtrades() %>%
        mutate(
          `Professor/a` = paste(nom_professor, cognom_professor)
        ) %>%
        select(
          Cognom = cognom,
          Nom = nom,
          Grup = nom_grup,
          Matèria = nom_assignatura,
          `Professor/a`,
          Trimestre = trimestre,
          Nota = nota,
          `Data Avaluació` = data_avaluacio
        )

      DT::datatable(df_taula, options = list(pageLength = 10), rownames = FALSE, filter = "top")
    })

    # --- Descàrrega CSV ---
    output$export_csv <- downloadHandler(
      filename = function() {
        paste0("rendiment_academic_", Sys.Date(), ".csv")
      },
      content = function(file) {
        df_export <- dades_filtrades() %>%
          rename(nom_alumne = nom) %>%
          mutate(
            `Professor/a` = paste(nom_professor, cognom_professor)
          ) %>%
          select(
            Cognom = cognom,
            Nom = nom_alumne,
            Grup = nom_grup,
            Matèria = nom_assignatura,
            `Professor/a`,
            Trimestre = trimestre,
            Nota = nota,
            `Data Avaluació` = data_avaluacio
          )
        write.csv(df_export, file, row.names = FALSE)
      }
    )
  })
}
