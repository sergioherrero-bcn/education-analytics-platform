# ===================================================================
# Contingut Final per a: test-all-modules.R
# ===================================================================

options(dplyr.summarise.inform = FALSE)

# ---- Test del Mòdul de Visió General ----
test_that("Visió General: KPIs es calculen correctament", {
  testServer(mod_visio_generalServer,
             args = list(
               df_notes = df_notes, df_alumnes = df_alumnes, df_assignatures = df_assignatures,
               df_assistencia = df_assistencia, df_grups = df_grups, df_cursos = df_cursos,
               df_proves_comp = df_proves_comp
             ),
             {
               expect_match(output$notaMitjanaGlobal, "6.25")
               expect_match(output$percentatgeSuspensos, "25")
               expect_match(output$absentismeMitja, "60")
             }
  )
})

# ---- Test del Mòdul de Rendiment Acadèmic ----
test_that("Rendiment Acadèmic: Filtra correctament", {
  
  # Creem un df_notes LOCAL que estem 100% segurs que té la columna 'id_grup'
  df_notes_local <- data.frame(
    id_alumne = c(1, 2, 3, 4),
    id_assignatura = c(1, 1, 2, 2),
    id_grup = c(1, 1, 2, 2),
    id_professor = 1,
    nota = c(4.0, 7.0, 8.0, 6.0),
    data_avaluacio = as.Date("2023-10-15"),
    trimestre = 1
  )
  
  testServer(mod_rendiment_academicServer,
             # Passem aquest df_notes_local en lloc del global
             args = list(
               df_notes = df_notes_local, 
               df_alumnes = df_alumnes, df_assignatures = df_assignatures,
               df_grups = df_grups, df_professors = df_professors, df_cursos = df_cursos,
               choices_list = filter_choices_mock
             ),
             {
               session$setInputs(curs_academic = "2023-2024", nivell = "1r ESO", trimestre = 0)
               expect_equal(nrow(dades_filtrades()), 4)
             }
  )
})

# ---- Test del Mòdul d'Assistència ----
test_that("Assistència: Càlcul de Risc és correcte", {
  testServer(mod_assistenciaServer,
             args = list(
               df_assistencia = df_assistencia, df_alumnes = df_alumnes,
               df_assignatures = df_assignatures, df_grups = df_grups, df_cursos = df_cursos
             ),
             {
               session$setInputs(
                 curs_academic = "2023-2024", nivell = "1r ESO", grup = "Tots",
                 periode_inici = as.Date("2023-09-01"), periode_final = as.Date("2024-06-30")
               )
               
               df_filtrat <- dades_filtrades()
               
               df_taula_calculada <- df_filtrat %>%
                 filter(id_assignatura == 1) %>%
                 mutate(hores_absencia = if_else(!present, 1, 0)) %>%
                 group_by(id_alumne, nom) %>%
                 summarise(
                   hores_totals_absencia = sum(hores_absencia, na.rm = TRUE),
                   total_hores_lectives = n(),
                   .groups = "drop"
                 ) %>%
                 mutate(percentatge_absentisme = (hores_totals_absencia / total_hores_lectives) * 100)
               
               alumne_1 <- df_taula_calculada %>% filter(nom == "Joan")
               expect_equal(alumne_1$percentatge_absentisme, 75)
             }
  )
})