# --- DADES DE MOSTRA COMPLETES I DEFINITIVES ---

options(dplyr.summarise.inform = FALSE)

df_cursos <- data.frame(
  id_curs = 1,
  nom_curs = "1r ESO"
)

df_grups <- data.frame(
  id_grup = 1:2,
  nom_grup = c("1A", "1B"),
  id_curs = 1,
  any_academic = "2023-2024"
)

df_alumnes <- data.frame(
  id_alumne = 1:4,
  nom = c("Joan", "Maria", "Pere", "Anna"),
  cognom = c("Soler", "Vila", "Martí", "Puig"),
  # AFEGIM 'any_academic' AQUÍ, crucial per als joins
  any_academic = "2023-2024", 
  id_grup = c(1, 1, 2, 2)
)

df_assignatures <- data.frame(
  id_assignatura = 1:2,
  nom_assignatura = c("Matemàtiques", "Català")
)

df_professors <- data.frame(
  id_professor = 1,
  nom_professor = "Carles",
  cognom_professor = "García"
)

df_notes <- data.frame(
  id_alumne = c(1, 2, 3, 4),
  id_assignatura = c(1, 1, 2, 2),
  id_grup = c(1, 1, 2, 2),
  id_professor = 1,
  any_academic = "2023-2024",
  nota = c(4.0, 7.0, 8.0, 6.0),
  data_avaluacio = as.Date("2023-10-15"),
  trimestre = 1
)

df_assistencia <- data.frame(
  id_alumne = c(1, 1, 1, 1, 2),
  id_assignatura = 1,
  data_classe = as.Date("2023-10-05") + 0:4,
  present = c(FALSE, FALSE, FALSE, TRUE, TRUE),
  hora_inici = as.POSIXct(rep("2023-01-01 08:00:00", 5)),
  hora_final = as.POSIXct(rep("2023-01-01 09:00:00", 5))
)

df_proves_comp <- data.frame(
  any_academic = "2023-2024",
  cat_linguistica = 8, cas_linguistica = 7, estr_linguistica = 6,
  matematica = 5, cientifica = 9
)

filter_choices_mock <- list(
  cursos_academics = "2023-2024",
  nivells = "1r ESO"
)