# ./R/mod_competencies.R

# --- Bloc UI del mòdul ---
mod_competenciesUI <- function(id, choices_list) {
  ns <- NS(id)

  tagList(
    # Fila 1: Gràfic d'Evolució (Independent dels filtres)
    card(
      class = "mt-4",
      card_header(
        tags$h4("Evolució dels resultats de les proves de competències", class = "mb-0"),
        tags$small("Resultats mitjans històrics per a 4t d'ESO", class = "text-muted")
      ),
      shinycssloaders::withSpinner(plotlyOutput(ns("evolucio_resultats")), type = 6, color = "#2c3e50")
    ),

    # Fila 2: Filtres Globals de Selecció
    card(
      class = "mt-4",
      card_header("Filtres de selecció"),
      card_body(
        layout_columns(
          col_widths = c(8, 4),

          # Columna esquerra: Filtres estàndard
          layout_columns(
            col_widths = c(4, 4, 4),
            pickerInput(
              inputId = ns("curs_academic"),
              label = "Curs acadèmic",
              choices = choices_list$cursos_academics,
              selected = choices_list$cursos_academics[1],
              options = pickerOptions(container = "body")
            ),
            pickerInput(
              inputId = ns("grup"),
              label = "Grup",
              choices = NULL,
              options = pickerOptions(container = "body")
            ),
            pickerInput(
              inputId = ns("genere"),
              label = "Gènere",
              choices = c("Tots" = "Tots", "Home" = "H", "Dona" = "D"),
              selected = "Tots",
              options = pickerOptions(container = "body")
            )
          ),

          # Columna dreta: Opcions de comparació
          div(
            style = "display: flex; align-items: center; gap: 20px; height: 100%;",
            tags$div(style = "border-left: 1px solid #dee2e6; height: 50px;"), # Separador
            div(
              style = "display: flex; flex-direction: column; justify-content: center;",
              materialSwitch(
                inputId = ns("comparacio_naturalesa"),
                label = "Comparar amb centres de naturalesa similar",
                status = "primary", right = TRUE, width = "auto"
              ),
              materialSwitch(
                inputId = ns("comparacio_territorial"),
                label = "Comparar amb centres del mateix servei territorial",
                status = "primary", right = TRUE, width = "auto"
              )
            )
          )
        )
      )
    ),

    # Fila 3: Gràfics de Resultats Globals i Comparativa
    layout_columns(
      col_widths = c(6, 6),
      # Gràfic Radar de Competències
      card(
        height = "600px",
        card_header(
          tags$h4("Resultats del centre per competència global", class = "mb-0"),
          tags$small("Visió global del rendiment per a la selecció actual", class = "text-muted")
        ),
        card_body(
          fill = TRUE,
          shinycssloaders::withSpinner(plotlyOutput(ns("radar_competencies"), height = "100%"), type = 6, color = "#2c3e50")
        )
      ),
      # Gràfic Comparatiu amb Mitjanes Externes
      card(
        full_screen = TRUE,
        card_header(
          tags$h4("Comparativa del centre amb mitjanes externes", class = "mb-0"),
          # --- Subtítol dinàmic per explicar la comparació ---
          uiOutput(ns("comparativa_subtitle_ui"))
        ),
        card_body(
          padding = "20px",
          fill = FALSE,
          shinycssloaders::withSpinner(plotlyOutput(ns("comparativa_externa"), height = "450px"), type = 6, color = "#2c3e50")
        )
      )
    ),

    # Fila 4: Gràfics de Correlació
    layout_columns(
      col_widths = c(6, 6),
      # Gràfic de Correlació amb Rendiment Intern
      card(
        full_screen = TRUE,
        card_header(
          div(
            style = "display: flex; justify-content: space-between; align-items: center;",
            div(
              tags$h4("Correlació entre competències i rendiment intern", class = "mb-0"),
              # Subtítol dinàmic que es generarà al servidor
              textOutput(ns("corr_rendiment_subtitle"), inline = TRUE)
            ),
            # Icona d'informació amb tooltip explicatiu
            tooltip(
              span(icon("info-circle", class = "text-primary"), style = "cursor: help;"),
              HTML("
                <div style='text-align: left;'>
                  <strong>Línia de Tendència:</strong> Mostra la direcció general de la relació.<br>
                  <strong>Interval de Confiança (zona ombrejada):</strong> Representa l'àrea on probablement<br>
                  es troba la tendència real (amb un 95% de confiança).<br>
                  Una zona més ampla indica una major incertesa.
                </div>
              "),
              placement = "left"
            )
          )
        ),
        card_body(
          dropdown(
            inputId = ns("dropdown_corr_rendiment"), label = "Selecciona",
            icon = icon("cogs"), status = "primary",
            pickerInput(
              inputId = ns("competencia_rendiment"), label = "Competència a analitzar:",
              choices = choices_list$competencies, options = pickerOptions(container = "body")
            )
          ),
          br(),
          shinycssloaders::withSpinner(plotlyOutput(ns("correlacio_rendiment")), type = 6, color = "#2c3e50")
        )
      ),
      # Gràfic de Correlació amb Assistència
      card(
        full_screen = TRUE,
        card_header(
          div(
            style = "display: flex; justify-content: space-between; align-items: center;",
            div(
              tags$h4("Correlació entre competències i assistència", class = "mb-0"),
              # Subtítol dinàmic que es generarà al servidor
              textOutput(ns("corr_assistencia_subtitle"), inline = TRUE)
            ),
            # Icona d'informació amb tooltip explicatiu
            tooltip(
              span(icon("info-circle", class = "text-primary"), style = "cursor: help;"),
              HTML("
                <div style='text-align: left;'>
                  <strong>Línia de Tendència:</strong> Mostra la direcció general de la relació.<br>
                  <strong>Interval de Confiança (zona ombrejada):</strong> Representa l'àrea on probablement<br>
                  es troba la tendència real (amb un 95% de confiança).<br>
                  Una zona més ampla indica una major incertesa.
                </div>
              "),
              placement = "left"
            )
          )
        ),
        card_body(
          dropdown(
            inputId = ns("dropdown_corr_assistencia"), label = "Selecciona",
            icon = icon("cogs"), status = "primary",
            pickerInput(
              inputId = ns("competencia_assistencia"), label = "Competència a analitzar:",
              choices = choices_list$competencies, options = pickerOptions(container = "body")
            )
          ),
          br(),
          shinycssloaders::withSpinner(plotlyOutput(ns("correlacio_assistencia")), type = 6, color = "#2c3e50")
        )
      )
    ),

    # Fila 5: Taula de Dades
    card(
      full_screen = TRUE,
      card_header(
        div(
          style = "display: flex; justify-content: space-between; align-items: center;",
          div(
            tags$h4("Detall de resultats per alumne", class = "mb-0"),
            tags$small("Dades individuals de les proves de competències", class = "text-muted")
          ),
          downloadButton(ns("export_csv"), "Exportar a CSV", class = "btn-outline-primary btn-sm")
        )
      ),
      card_body(
        shinycssloaders::withSpinner(DT::dataTableOutput(ns("taula_detall")), type = 6, color = "#2c3e50")
      )
    )
  )
}

# --- Bloc Server del mòdul ---
mod_competenciesServer <- function(id, df_proves_comp, df_alumnes, df_grups, df_est_agr_comp, df_notes, df_assistencia) {
  moduleServer(id, function(input, output, session) {
    # Mapeig de noms de competències per a visualització
    competency_mapping <- c(
      "cat_linguistica" = "PCAT", "cas_linguistica" = "PCAST",
      "estr_linguistica" = "PANG", "matematica" = "PMAT", "cientifica" = "PCIEN"
    )

    # --- Lògica per a la gestió dels filtres i dades ---
    observeEvent(input$curs_academic,
      {
        req(input$curs_academic)
        grups_disponibles <- df_alumnes %>%
          filter(any_academic == input$curs_academic, nivell_educatiu == "ESO", curs == "4t ESO") %>%
          left_join(df_grups, by = "id_grup") %>%
          pull(nom_grup) %>%
          unique() %>%
          sort()
        updatePickerInput(session, "grup", choices = c("Tots" = "Tots", grups_disponibles), selected = "Tots")
      },
      ignoreNULL = TRUE,
      ignoreInit = FALSE
    )

    # Reactive per filtrar les dades segons els inputs de l'usuari
    dades_filtrades <- reactive({
      # 1. Assegurem que tots els filtres tenen un valor abans de continuar
      req(input$curs_academic, input$grup, input$genere)

      # 2. Creem una taula de context d'alumnes neta i unívoca
      # Aquesta taula conté tota la informació demogràfica i de grup per a cada alumne
      student_context <- df_alumnes %>%
        left_join(df_grups, by = c("id_grup", "any_academic"))

      # 3. Preparem i unim les dades de proves de manera segura
      df <- df_proves_comp %>%
        # Assegurem que les columnes de notes siguin sempre numèriques abans de qualsevol operació
        mutate(across(all_of(names(competency_mapping)), as.numeric)) %>%
        # Unim amb la taula de context utilitzant la clau composta (ID + ANY).
        # Això garanteix una unió 1-a-1 i evita la duplicació de files que causava l'error.
        left_join(student_context, by = c("id_alumne", "any_academic")) %>%
        # Filtrem pel curs acadèmic seleccionat després d'haver unit les dades correctament
        filter(any_academic == input$curs_academic) %>%
        # Afegim una capa de seguretat: eliminem files on la unió hagi pogut fallar
        # (p. ex., un alumne sense grup assignat)
        filter(!is.na(nom_grup))

      # 4. Apliquem la resta de filtres de la interfície d'usuari
      if (input$grup != "Tots") {
        df <- df %>% filter(nom_grup == input$grup)
      }
      if (input$genere != "Tots") {
        genere_map <- c("H" = "M", "D" = "F")
        df <- df %>% filter(genere == genere_map[input$genere])
      }

      # 5. Validem que, després de tots els filtres, encara tenim dades per mostrar
      validate(need(nrow(df) > 0, "No s'han trobat dades per als filtres seleccionats."))

      # 6. Retornem el dataframe final, net i correctament dimensionat
      df
    })

    # --- Lògica del Gràfic d'Evolució Històrica ---
    output$evolucio_resultats <- renderPlotly({
      df_graf <- df_proves_comp %>%
        pivot_longer(cols = all_of(names(competency_mapping)), names_to = "competencia", values_to = "nota") %>%
        mutate(competencia = recode(competencia, !!!competency_mapping)) %>%
        group_by(any_academic, competencia) %>%
        summarise(nota_mitjana = mean(nota, na.rm = TRUE), .groups = "drop")

      plot_ly(df_graf,
        x = ~any_academic, y = ~nota_mitjana, color = ~competencia,
        type = "scatter", mode = "lines+markers",
        hovertemplate = "<b>%{fullData.name}</b>: %{y:.2f}<extra></extra>",
        line = list(
          width = 3,
          shape = "spline"
        )
      ) %>%
        layout(
          yaxis = list(title = "Resultat mitjà", range = c(0, 10)),
          xaxis = list(title = "", type = "category"),
          hovermode = "x unified",
          legend = list(orientation = "h", xanchor = "center", x = 0.5, y = -0.2)
        ) %>%
        config(
          modeBarButtonsToRemove = c("select2d", "lasso2d", "toggleSpikelines", "hoverClosestCartesian", "hoverCompareCartesian"),
          displaylogo = FALSE
        )
    })

    # --- Lògica del Gràfic Radar de Competències ---
    output$radar_competencies <- renderPlotly({
      df_radar <- dades_filtrades() %>%
        summarise(across(all_of(names(competency_mapping)), ~ mean(.x, na.rm = TRUE))) %>%
        pivot_longer(cols = everything(), names_to = "competencia", values_to = "nota_mitjana") %>%
        mutate(competencia_display = recode(competencia, !!!competency_mapping))

      plot_ly(
        df_radar,
        type = "scatterpolar",
        r = ~nota_mitjana,
        theta = ~competencia_display,
        fill = "toself",
        mode = "lines+markers",
        name = "Resultat del Centre",
        hovertemplate = paste(
          "<b>%{theta}</b><br>",
          "Nota mitjana: %{r:.2f}",
          "<extra></extra>"
        )
      ) %>%
        layout(
          polar = list(
            radialaxis = list(visible = TRUE, range = c(0, 10))
          ),
          showlegend = FALSE,
          margin = list(t = 50, b = 50)
        ) %>%
        config(
          displaylogo = FALSE,
          modeBarButtonsToRemove = c("zoom2d", "pan2d", "select2d", "lasso2d", "zoomIn2d", "zoomOut2d", "resetScale2d", "hoverClosestCartesian", "hoverCompareCartesian"),
          toImageButtonOptions = list(
            format = "png",
            filename = paste0("radar_competencies_", input$curs_academic),
            height = 600,
            width = 800,
            scale = 1
          )
        )
    })

    # --- LÒGICA DEL GRÀFIC COMPARATIU ---
    # Reactive que determina quina és la mitjana de referència a utilitzar
    dades_referencia <- reactive({
      # Valors base que sempre s'apliquen
      any_filtre <- input$curs_academic
      # El filtre de gènere de la UI ('Tots', 'H', 'D') coincideix amb el del dataframe
      genere_filtre <- input$genere

      # Variables per definir els filtres i la llegenda
      filtre_tipus <- "Tots"
      filtre_territori <- "Tots"
      nom_llegenda <- "Mitjana General"

      # Lògica condicional
      if (input$comparacio_naturalesa && input$comparacio_territorial) {
        # Cas 1: Ambdues seleccions
        filtre_tipus <- "Pública"
        filtre_territori <- "Vallès Occidental"
        nom_llegenda <- "Mitjana Públics - Vallès Occidental"
      } else if (input$comparacio_naturalesa) {
        # Cas 3: Només naturalesa
        filtre_tipus <- "Pública"
        filtre_territori <- "Tots"
        nom_llegenda <- "Mitjana Centres Públics"
      } else if (input$comparacio_territorial) {
        # Cas 4: Només territorial
        filtre_tipus <- "Tots"
        filtre_territori <- "Vallès Occidental"
        nom_llegenda <- "Mitjana Vallès Occidental"
      }
      # El cas 2 és el per defecte: cap selecció, ja definit abans

      # Neteja de dades
      df_est_agr_comp_numeric <- df_est_agr_comp %>%
        mutate(mitjana_puntuacio = as.numeric(gsub(",", ".", mitjana_puntuacio)))

      # Filtrem el dataframe amb la lògica determinada
      df_filtrat <- df_est_agr_comp_numeric %>%
        filter(
          any_academic == any_filtre,
          genere == genere_filtre,
          tipus_centre == filtre_tipus,
          servei_territorial == filtre_territori
        ) %>%
        mutate(nota = mitjana_puntuacio / 10) %>%
        select(competencia = nom_competencia, nota) %>%
        mutate(tipus = nom_llegenda)

      validate(need(
        nrow(df_filtrat) > 0,
        paste("No s'han trobat dades de referència per a la selecció actual.")
      ))

      return(df_filtrat)
    })

    # Renderitzat del subtítol dinàmic
    output$comparativa_subtitle_ui <- renderUI({
      df_ref <- dades_referencia()
      # Extraiem el nom de la llegenda, que ens serveix de títol
      nom_comparacio <- unique(df_ref$tipus)

      tags$p(
        class = "text-muted small mb-0",
        HTML(paste0("Comparant amb: <b>", nom_comparacio, "</b>"))
      )
    })

    # Renderitzat del gràfic final
    output$comparativa_externa <- renderPlotly({
      # Iniciem la llista sempre amb les dades del nostre centre
      llista_dfs <- list()
      df_centre <- dades_filtrades() %>%
        summarise(across(all_of(names(competency_mapping)), ~ mean(.x, na.rm = TRUE))) %>%
        pivot_longer(cols = everything(), names_to = "competencia", values_to = "nota") %>%
        mutate(tipus = "El meu centre")
      llista_dfs[["centre"]] <- df_centre

      # Neteja de dades externes
      df_est_agr_comp_numeric <- df_est_agr_comp %>%
        mutate(mitjana_puntuacio = as.numeric(gsub(",", ".", mitjana_puntuacio)))

      # Afegim les dades externes a la llista
      if (input$comparacio_naturalesa && input$comparacio_territorial) {
        # Lógica per al cas 1
        df_filtrat <- df_est_agr_comp_numeric %>%
          filter(any_academic == input$curs_academic, genere == input$genere, tipus_centre == "Pública", servei_territorial == "Vallès Occidental") %>%
          mutate(nota = mitjana_puntuacio / 10, tipus = "Mitjana Públics - Vallès Occidental") %>%
          select(competencia = nom_competencia, nota, tipus)
        validate(need(nrow(df_filtrat) > 0, "No hi ha dades per a la selecció combinada."))
        llista_dfs[["ref"]] <- df_filtrat
      } else if (input$comparacio_naturalesa) {
        # Lógica per al cas 3
        df_filtrat <- df_est_agr_comp_numeric %>%
          filter(any_academic == input$curs_academic, genere == input$genere, tipus_centre == "Pública", servei_territorial == "Tots") %>%
          mutate(nota = mitjana_puntuacio / 10, tipus = "Mitjana Centres Públics") %>%
          select(competencia = nom_competencia, nota, tipus)
        validate(need(nrow(df_filtrat) > 0, "No hi ha dades per a Centres Públics."))
        llista_dfs[["ref"]] <- df_filtrat
      } else if (input$comparacio_territorial) {
        # Lógica per al cas 4
        df_filtrat <- df_est_agr_comp_numeric %>%
          filter(any_academic == input$curs_academic, genere == input$genere, tipus_centre == "Tots", servei_territorial == "Vallès Occidental") %>%
          mutate(nota = mitjana_puntuacio / 10, tipus = "Mitjana Vallès Occidental") %>%
          select(competencia = nom_competencia, nota, tipus)
        validate(need(nrow(df_filtrat) > 0, "No hi ha dades per al Vallès Occidental."))
        llista_dfs[["ref"]] <- df_filtrat
      } else {
        # Lógica per al cas 2 (per defecte)
        df_filtrat <- df_est_agr_comp_numeric %>%
          filter(any_academic == input$curs_academic, genere == input$genere, tipus_centre == "Tots", servei_territorial == "Tots") %>%
          mutate(nota = mitjana_puntuacio / 10, tipus = "Mitjana General") %>%
          select(competencia = nom_competencia, nota, tipus)
        validate(need(nrow(df_filtrat) > 0, "No hi ha dades per a la Mitjana General."))
        llista_dfs[["ref"]] <- df_filtrat
      }

      # Unim els dataframes
      df_final <- bind_rows(llista_dfs) %>%
        mutate(competencia_display = recode(competencia, !!!competency_mapping))

      # Definim colors
      colors_map <- setNames(
        c("#2c3e50", "#18bc9c"),
        c("El meu centre", unique(llista_dfs$ref$tipus))
      )

      # Fem la crida a plot_ly
      plot_ly(
        data = df_final,
        x = ~competencia_display,
        y = ~nota,
        color = ~tipus,
        colors = colors_map,
        type = "bar",
        # --- CANVI CLAU AQUÍ: NOU HOVER TEMPLATE ---
        hovertemplate = paste(
          "<b>%{data.name}</b>",
          "<br>Resultat: <b>%{y:.2f}</b>",
          "<extra></extra>"
        )
      ) %>%
        layout(
          barmode = "group",
          yaxis = list(title = "Resultat mitjà", range = c(0, 10.5)),
          xaxis = list(title = "", categoryorder = "array", categoryarray = ~competencia_display),
          legend = list(orientation = "h", xanchor = "center", x = 0.5, y = -0.2)
        ) %>%
        config(
          displaylogo = FALSE,
          modeBarButtonsToRemove = c("select2d", "lasso2d", "autoScale2d")
        )
    })

    # --- Lògica per a subtítols dinàmics ---
    # Funció auxiliar per interpretar el coeficient de correlació (r)
    interpretar_correlacio <- function(r) {
      r_abs <- abs(r)
      direccio <- if (r > 0) "Positiva" else "Negativa"

      forca <- case_when(
        r_abs < 0.1 ~ "gairebé inexistent",
        r_abs < 0.3 ~ "feble",
        r_abs < 0.5 ~ "moderada",
        r_abs < 0.7 ~ "forta",
        TRUE ~ "molt forta"
      )

      # Si la correlació és gairebé inexistent, no cal direcció
      if (forca == "gairebé inexistent") {
        return(paste0("Correlació ", forca, " (r = ", round(r, 2), ")"))
      } else {
        return(paste0("Correlació ", tolower(direccio), " ", forca, " (r = ", round(r, 2), ")"))
      }
    }

    # Dades reactives per als gràfics de correlació
    dades_correlacio_rendiment <- reactive({
      req(input$competencia_rendiment)
      competencia_seleccionada <- names(which(competency_mapping == input$competencia_rendiment))
      df_comp <- dades_filtrades() %>% select(id_alumne, nom, cognom, nota_competencies = all_of(competencia_seleccionada))
      df_rendiment <- df_notes %>%
        filter(id_alumne %in% df_comp$id_alumne) %>%
        group_by(id_alumne) %>%
        summarise(nota_mitjana_interna = mean(nota, na.rm = TRUE))
      inner_join(df_comp, df_rendiment, by = "id_alumne")
    })

    # Dades reactives per al gràfic de correlació amb assistència
    dades_correlacio_assistencia <- reactive({
      req(input$competencia_assistencia)
      competencia_seleccionada <- names(which(competency_mapping == input$competencia_assistencia))
      df_comp <- dades_filtrades() %>% select(id_alumne, nom, cognom, nota_competencies = all_of(competencia_seleccionada))
      df_assist <- df_assistencia %>%
        mutate(
          any_curs = if_else(month(data_classe) >= 9, year(data_classe), year(data_classe) - 1),
          any_academic_assist = paste0(any_curs, "-", any_curs + 1)
        ) %>%
        filter(any_academic_assist == input$curs_academic, id_alumne %in% df_comp$id_alumne) %>%
        group_by(id_alumne) %>%
        summarise(index_assistencia = (sum(present, na.rm = TRUE) / n()) * 100)
      inner_join(df_comp, df_assist, by = "id_alumne")
    })

    # Renderitzat dels subtítols
    output$corr_rendiment_subtitle <- renderText({
      df_graf <- dades_correlacio_rendiment()
      validate(need(nrow(df_graf) > 1, "No hi ha prou dades."))
      cor_value <- cor(df_graf$nota_competencies, df_graf$nota_mitjana_interna, use = "complete.obs")
      interpretar_correlacio(cor_value)
    })

    # Renderitzat del subtítol per a assistència
    output$corr_assistencia_subtitle <- renderText({
      df_graf <- dades_correlacio_assistencia()
      validate(need(nrow(df_graf) > 1, "No hi ha prou dades."))
      cor_value <- cor(df_graf$nota_competencies, df_graf$index_assistencia, use = "complete.obs")
      interpretar_correlacio(cor_value)
    })

    # --- Gràfic 4: Correlació amb Rendiment Intern ---
    output$correlacio_rendiment <- renderPlotly({
      df_graf <- dades_correlacio_rendiment()
      validate(need(nrow(df_graf) > 1, ""))

      p <- ggplot(df_graf, aes(x = nota_competencies, y = nota_mitjana_interna)) +
        geom_point(aes(text = paste0("<b>", nom, " ", cognom, "</b><br>Nota Prova: ", round(nota_competencies, 2), "<br>Nota Mitjana: ", round(nota_mitjana_interna, 2))),
          color = "#667eea", alpha = 0.6, size = 2
        ) +
        geom_smooth(method = "lm", se = TRUE, color = "#2c3e50", fill = "#bdc3c7", alpha = 0.2) +
        labs(x = paste("Nota", input$competencia_rendiment), y = "Nota mitjana interna") +
        theme_minimal()

      ggplotly(p, tooltip = "text") %>%
        config(displaylogo = FALSE, modeBarButtonsToRemove = c("select2d", "lasso2d", "toggleSpikelines", "autoScale2d", "hoverClosestCartesian", "hoverCompareCartesian"))
    })

    # --- Gràfic 5: Correlació amb Assistència ---
    output$correlacio_assistencia <- renderPlotly({
      df_graf <- dades_correlacio_assistencia()
      validate(need(nrow(df_graf) > 1, ""))

      p <- ggplot(df_graf, aes(x = nota_competencies, y = index_assistencia)) +
        geom_point(aes(text = paste0("<b>", nom, " ", cognom, "</b><br>Nota Prova: ", round(nota_competencies, 2), "<br>Assistència: ", round(index_assistencia, 1), "%")),
          color = "#e74c3c", alpha = 0.6, size = 2
        ) +
        geom_smooth(method = "lm", se = TRUE, color = "#7f8c8d", fill = "#ecf0f1", alpha = 0.3) +
        labs(x = paste("Nota", input$competencia_assistencia), y = "Índex d'assistència (%)") +
        theme_minimal()

      ggplotly(p, tooltip = "text") %>%
        config(displaylogo = FALSE, modeBarButtonsToRemove = c("select2d", "lasso2d", "toggleSpikelines", "autoScale2d", "hoverClosestCartesian", "hoverCompareCartesian"))
    })

    # --- Taula de Dades ---
    output$taula_detall <- DT::renderDataTable({
      df_taula <- dades_filtrades() %>%
        select(
          Any = any_academic,
          Cognom = cognom,
          Nom = nom,
          Grup = nom_grup,
          Gènere = genere,
          PCAT = cat_linguistica,
          PCAST = cas_linguistica,
          PANG = estr_linguistica,
          PMAT = matematica,
          PCIEN = cientifica
        ) %>%
        mutate(
          Gènere = recode(Gènere, "F" = "Dona", "M" = "Home")
        )

      # Columnes a les quals aplicarem el format
      columnes_notes <- c("PCAT", "PCAST", "PANG", "PMAT", "PCIEN")

      datatable(df_taula, options = list(pageLength = 10), rownames = FALSE, filter = "top") %>%
        # Apliquem format condicional a les notes
        formatStyle(
          columns = columnes_notes,
          backgroundColor = styleInterval(
            cuts = c(5, 7, 9), # Els punts de tall: <5, 5-7, 7-9, >9
            values = c("#ffebe6", "#fff6e0", "#e6f2e8", "#d4edda") # Els 4 colors per als intervals
          )
        ) %>%
        # Arrondim les notes a 2 decimals
        formatRound(
          columns = columnes_notes,
          digits = 2
        )
    })

    # --- Exportació a CSV ---
    output$export_csv <- downloadHandler(
      filename = function() {
        paste0("resultats_competencies_", input$curs_academic, ".csv")
      },
      content = function(file) {
        df_export <- dades_filtrades() %>%
          select(
            any_academic = any_academic,
            cognom = cognom,
            nom = nom,
            grup = nom_grup,
            genere = genere,
            PCAT = cat_linguistica,
            PCAST = cas_linguistica,
            PANG = estr_linguistica,
            PMAT = matematica,
            PCIEN = cientifica
          )
        write.csv(df_export, file, row.names = FALSE, na = "")
      }
    )
  })
}
