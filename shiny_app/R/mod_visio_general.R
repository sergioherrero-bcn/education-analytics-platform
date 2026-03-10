# ./R/mod_visio_general.R

# Bloc UI del mòdul
mod_visio_generalUI <- function(id) {
  # El namespace (ns) assegura que els IDs siguin únics a tota l'app
  ns <- NS(id)

  tagList(
    # Fila 1: KPIs amb Value Boxes
    layout_columns(
      col_widths = 3,
      class = "mt-4",
      value_box(
        title = "Nota mitjana global",
        value = textOutput(ns("notaMitjanaGlobal")),
        showcase = fa_i("graduation-cap"),
        theme = "primary"
      ),
      value_box(
        title = "Alumnes amb algun suspens",
        value = textOutput(ns("percentatgeSuspensos")),
        showcase = fa_i("triangle-exclamation"),
        theme = "warning"
      ),
      value_box(
        title = "Absentisme mitjà",
        value = textOutput(ns("absentismeMitja")),
        showcase = fa_i("user-minus"),
        theme = "info"
      ),
      value_box(
        title = "Resultat mitjà PC",
        value = textOutput(ns("resultatMitjaPC")),
        showcase = fa_i("gauge-high"),
        theme = "secondary"
      )
    ),

    # Fila 2: Gràfics
    layout_columns(
      col_widths = 6,
      # Gràfic 1: Evolució de la nota mitjana
      card(
        full_screen = TRUE,
        card_header(
          tags$h4("Evolució de la nota mitjana per matèria", class = "mb-0"),
          tags$small("Gràfic interactiu de l'evolució mensual de les notes", class = "text-muted")
        ),
        shinycssloaders::withSpinner(
          plotlyOutput(ns("evolucioNotes"), height = "500px"),
          type = 6, color = "#2c3e50"
        )
      ),
      # Gràfic 2: Evolució de l'absentisme
      card(
        full_screen = TRUE,
        card_header(
          tags$h4("Evolució de l'absentisme per nivell", class = "mb-0"),
          tags$small("Gràfic interactiu de l'evolució mensual de l'absentisme", class = "text-muted")
        ),
        shinycssloaders::withSpinner(
          plotlyOutput(ns("evolucioAbsentisme"), height = "500px"),
          type = 6, color = "#2c3e50"
        )
      )
    ),

    # Fila 3: Gràfics
    layout_columns(
      col_widths = 6,
      # Gràfic 3: Top 5 matèries amb suspensos
      card(
        full_screen = TRUE,
        card_header(
          tags$h4("Top 5 històric de matèries amb major nombre de suspensos", class = "mb-0"),
          tags$small("Gràfic interactiu de les 5 matèries amb major nombre de suspensos", class = "text-muted")
        ),
        shinycssloaders::withSpinner(
          plotlyOutput(ns("topSuspensos"), height = "500px"),
          type = 6, color = "#2c3e50"
        )
      ),
      # Gràfic 4: Evolució resultats proves de competències
      card(
        full_screen = TRUE,
        card_header(
          tags$h4("Evolució dels resultats de les proves de competències", class = "mb-0"),
          tags$small("Gràfic interactiu de l'evolució dels resultats a les proves de competències de 4t ESO", class = "text-muted")
        ),
        shinycssloaders::withSpinner(
          plotlyOutput(ns("evolucioCompetencies"), height = "500px"),
          type = 6, color = "#2c3e50"
        )
      )
    )
  )
}

# Bloc server del mòdul
mod_visio_generalServer <- function(id, df_notes, df_alumnes, df_assignatures, df_assistencia, df_grups, df_cursos, df_proves_comp) {
  moduleServer(id, function(input, output, session) {
    # --- LÒGICA DELS INDICADORS (KPIs) ---
    # Nota mitjana global
    output$notaMitjanaGlobal <- renderText({
      nota_mitjana <- mean(df_notes$nota, na.rm = TRUE)
      format(round(nota_mitjana, 2), nsmall = 2)
    })

    # Percentatge d'alumnes amb algun suspens
    output$percentatgeSuspensos <- renderText({
      alumnes_suspensos <- df_notes %>%
        filter(nota < 5) %>%
        distinct(id_alumne) %>%
        nrow()
      total_alumnes <- n_distinct(df_alumnes$id_alumne)
      percentatge <- (alumnes_suspensos / total_alumnes) * 100
      paste0(round(percentatge, 1), " %")
    })

    # Absentisme mitjà
    output$absentismeMitja <- renderText({
      total_absencies <- df_assistencia %>%
        filter(!present) %>%
        nrow()
      total_registres <- nrow(df_assistencia)
      percentatge <- (total_absencies / total_registres) * 100
      paste0(round(percentatge, 1), " %")
    })

    # Resultat mitjà proves de competències
    output$resultatMitjaPC <- renderText({
      columns_to_average <- c("cat_linguistica", "cas_linguistica", "estr_linguistica", "matematica", "cientifica")
      nota_mitjana_pc <- mean(as.matrix(df_proves_comp[, columns_to_average]), na.rm = TRUE)
      format(round(nota_mitjana_pc, 2), nsmall = 2)
    })

    # --- LÒGICA DELS GRÀFICS PLOTLY ---

    # Gràfic 1: Evolució de la nota mitjana
    output$evolucioNotes <- renderPlotly({
      df_notes_amb_curs <- df_notes %>%
        mutate(curs_academic = if_else(month(data_avaluacio) >= 9, year(data_avaluacio) + 1, year(data_avaluacio)))

      ultim_curs <- max(df_notes_amb_curs$curs_academic, na.rm = TRUE)

      data_grafic <- df_notes_amb_curs %>%
        filter(curs_academic == ultim_curs) %>%
        left_join(df_assignatures, by = "id_assignatura") %>%
        mutate(mes_inici_curs = floor_date(data_avaluacio, "month")) %>%
        group_by(mes_inici_curs, nom_assignatura) %>%
        summarise(nota_mitjana = mean(nota, na.rm = TRUE), .groups = "drop") %>%
        arrange(mes_inici_curs)

      if (nrow(data_grafic) == 0) {
        return(
          plot_ly() %>%
            layout(title = "No s'han trobat dades...")
        )
      }

      dates_uniques <- unique(data_grafic$mes_inici_curs)

      mesos_catalans_map <- c(
        `1` = "Gen",
        `2` = "Feb",
        `3` = "Mar",
        `4` = "Abr",
        `5` = "Mai",
        `6` = "Jun",
        `7` = "Jul",
        `8` = "Ago",
        `9` = "Set",
        `10` = "Oct",
        `11` = "Nov",
        `12` = "Des"
      )

      etiquetes_eix_x <- paste0(mesos_catalans_map[as.character(month(dates_uniques))], " '", format(dates_uniques, "%y"))

      plot_ly(
        data = data_grafic,
        x = ~mes_inici_curs,
        y = ~nota_mitjana,
        color = ~nom_assignatura,
        type = "scatter",
        mode = "lines+markers",
        hovertemplate = "<b>%{fullData.name}</b><br>Nota: %{y:.2f}<extra></extra>",
        line = list(
          width = 3,
          shape = "spline"
        ),
        marker = list(
          size = 8,
          symbol = "circle"
        )
      ) %>%
        layout(
          title = "",
          xaxis = list(
            title = list(
              text = "Mes de l'any acadèmic",
              standoff = 15
            ),
            tickvals = dates_uniques,
            ticktext = etiquetes_eix_x,
            tickangle = -45,
            showgrid = FALSE,
            linecolor = "#E5E5E5"
          ),
          yaxis = list(
            title = list(
              text = "Nota mitjana",
              standoff = 15
            ),
            range = c(0, 10),
            showgrid = TRUE,
            gridcolor = "#E5E5E5",
            zerolinecolor = "#CCCCCC"
          ),
          legend = list(
            orientation = "h",
            xanchor = "center",
            x = 0.5,
            y = -0.25,
            title = list(text = "")
          ),
          margin = list(
            l = 60,
            r = 30,
            t = 20,
            b = 120
          ),
          hovermode = "x unified"
        ) %>%
        config(
          modeBarButtonsToRemove = c("select2d", "lasso2d", "toggleSpikelines", "hoverClosestCartesian", "hoverCompareCartesian"),
          displaylogo = FALSE
        )
    })

    # Gràfic 2: Evolució de l'absentisme
    output$evolucioAbsentisme <- renderPlotly({
      df_assistencia_amb_curs <- df_assistencia %>%
        mutate(curs_academic = if_else(month(data_classe) >= 9, year(data_classe) + 1, year(data_classe)))

      ultim_curs <- max(df_assistencia_amb_curs$curs_academic, na.rm = TRUE)

      data_grafic <- df_assistencia_amb_curs %>%
        filter(curs_academic == ultim_curs) %>%
        left_join(df_alumnes, by = "id_alumne") %>%
        left_join(df_grups, by = "id_grup") %>%
        left_join(df_cursos, by = "id_curs") %>%
        mutate(mes_inici_curs = floor_date(data_classe, "month")) %>%
        filter(!is.na(nom_curs)) %>%
        group_by(mes_inici_curs, nom_curs) %>%
        summarise(percentatge_absencia = (sum(!present, na.rm = TRUE) / n()) * 100, .groups = "drop") %>%
        arrange(mes_inici_curs, nom_curs)

      if (nrow(data_grafic) == 0) {
        return(
          plot_ly() %>%
            layout(title = "No s'han trobat dades...")
        )
      }

      dates_uniques <- unique(data_grafic$mes_inici_curs)

      mesos_catalans_map <- c(
        `1` = "Gen",
        `2` = "Feb",
        `3` = "Mar",
        `4` = "Abr",
        `5` = "Mai",
        `6` = "Jun",
        `7` = "Jul",
        `8` = "Ago",
        `9` = "Set",
        `10` = "Oct",
        `11` = "Nov",
        `12` = "Des"
      )

      etiquetes_eix_x <- paste0(mesos_catalans_map[as.character(month(dates_uniques))], " '", format(dates_uniques, "%y"))

      plot_ly(
        data = data_grafic,
        x = ~mes_inici_curs,
        y = ~percentatge_absencia,
        color = ~nom_curs,
        type = "scatter",
        mode = "lines+markers",
        hovertemplate = "<b>%{fullData.name}</b><br>Absentisme: %{y:.1f}%<extra></extra>",
        line = list(
          width = 3,
          shape = "spline"
        ),
        marker = list(size = 8)
      ) %>%
        layout(
          title = "",
          xaxis = list(
            title = list(
              text = "Mes de l'any acadèmic",
              standoff = 15
            ),
            tickvals = dates_uniques,
            ticktext = etiquetes_eix_x,
            tickangle = -45,
            showgrid = FALSE,
            linecolor = "#E5E5E5"
          ),
          yaxis = list(
            title = list(
              text = "Percentatge d'absentisme (%)",
              standoff = 15
            ),
            ticksuffix = "%",
            range = c(0, max(data_grafic$percentatge_absencia, na.rm = TRUE) * 1.1),
            showgrid = TRUE,
            gridcolor = "#E5E5E5"
          ),
          legend = list(
            orientation = "h",
            xanchor = "center",
            x = 0.5,
            y = -0.25,
            title = list(
              text = ""
            )
          ),
          margin = list(
            l = 60,
            r = 30,
            t = 20,
            b = 120
          ),
          hovermode = "x unified"
        ) %>%
        config(
          modeBarButtonsToRemove = c("select2d", "lasso2d", "toggleSpikelines", "hoverClosestCartesian", "hoverCompareCartesian"),
          displaylogo = FALSE
        )
    })

    # Gràfic 3: Top 5 matèries amb suspensos
    output$topSuspensos <- renderPlotly({
      data_grafic <- df_notes %>%
        filter(nota < 5) %>%
        left_join(df_assignatures, by = "id_assignatura") %>%
        count(nom_assignatura, name = "total_suspensos") %>%
        top_n(5, total_suspensos) %>%
        mutate(nom_assignatura = reorder(nom_assignatura, total_suspensos))

      if (nrow(data_grafic) == 0) {
        return(
          plot_ly() %>%
            layout(title = "Excel·lent! No s'han trobat...")
        )
      }

      p <- ggplot(
        data_grafic,
        aes(x = total_suspensos, y = nom_assignatura, text = paste0("<b>", nom_assignatura, "</b><br>", "Total de suspensos: ", total_suspensos))
      ) +
        geom_col(fill = "#e74c3c", width = 0.7) +
        geom_text(aes(label = total_suspensos), hjust = -0.3, size = 3.5, color = "#34495e", fontface = "bold") +
        labs(x = "Nombre total de suspensos", y = NULL) +
        scale_x_continuous(limits = c(0, max(data_grafic$total_suspensos) * 1.15)) +
        theme_minimal(base_family = "Source Sans Pro") +
        theme(
          panel.grid.major.y = element_blank(),
          panel.grid.minor.x = element_blank(),
          panel.grid.major.x = element_line(linetype = "dashed", color = "#bdc3c7"),
          axis.title.x = element_text(margin = margin(t = 15), face = "bold", color = "#2c3e50"),
          axis.text.y = element_text(size = 11, color = "#2c3e50")
        )

      ggplotly(p, tooltip = "text") %>%
        layout(
          showlegend = FALSE,
          margin = list(
            l = 10,
            r = 20,
            t = 20,
            b = 60
          )
        ) %>%
        config(
          modeBarButtonsToRemove = c("select2d", "lasso2d", "zoomIn2d", "zoomOut2d", "autoscale", "toggleSpikelines", "hoverClosestCartesian", "hoverCompareCartesian"),
          displaylogo = FALSE
        )
    })

    # Gràfic 4: Evolució resultats proves de competències
    output$evolucioCompetencies <- renderPlotly({
      df_proves_comp_long <- df_proves_comp %>%
        tidyr::pivot_longer(
          cols = c("cat_linguistica", "cas_linguistica", "estr_linguistica", "matematica", "cientifica"),
          names_to = "competencia_clau",
          values_to = "nota"
        )

      map_competencies <- data.frame(
        competencia_clau = c("cat_linguistica", "cas_linguistica", "estr_linguistica", "matematica", "cientifica"),
        id_assignatura = c(1, 2, 3, 4, 5)
      )

      df_unit <- df_proves_comp_long %>%
        left_join(map_competencies, by = "competencia_clau") %>%
        left_join(df_assignatures, by = "id_assignatura")

      data_grafic <- df_unit %>%
        mutate(nota = as.numeric(gsub(",", ".", nota))) %>%
        group_by(any_academic, nom_assignatura) %>%
        summarise(nota_mitjana = mean(nota, na.rm = TRUE), .groups = "drop") %>%
        arrange(any_academic, nom_assignatura)

      if (nrow(data_grafic) < 2) {
        return(
          plot_ly() %>%
            layout(title = "No hi ha prou dades...")
        )
      }

      plot_ly(
        data = data_grafic,
        x = ~any_academic,
        y = ~nota_mitjana,
        color = ~nom_assignatura,
        type = "scatter",
        mode = "lines+markers",
        hovertemplate = "<b>%{fullData.name}</b><br>Nota mitjana: %{y:.2f}<extra></extra>",
        line = list(
          width = 3,
          shape = "spline"
        ),
        marker = list(
          size = 9,
          symbol = "circle-open"
        )
      ) %>%
        layout(
          title = "",
          xaxis = list(
            title = list(
              text = "Any Acadèmic",
              standoff = 15
            ),
            type = "category",
            showgrid = FALSE,
            linecolor = "#E5E5E5"
          ),
          yaxis = list(
            title = list(
              text = "Resultat mitjà (0-10)",
              standoff = 15
            ),
            range = c(0, 10),
            showgrid = TRUE,
            gridcolor = "#E5E5E5"
          ),
          legend = list(
            orientation = "h",
            xanchor = "center",
            x = 0.5,
            y = -0.25,
            title = list(text = "")
          ),
          margin = list(
            l = 60,
            r = 30,
            t = 20,
            b = 120
          ),
          hovermode = "x unified"
        ) %>%
        config(
          modeBarButtonsToRemove = c("select2d", "lasso2d", "toggleSpikelines", "hoverClosestCartesian", "hoverCompareCartesian"),
          displaylogo = FALSE
        )
    })
  })
}
