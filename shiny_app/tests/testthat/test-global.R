# ===================================================================
# Contingut per a: test-global.R
# ===================================================================

# No cal carregar cap llibreria ni fer 'source' aquí.
# El fitxer 'helper-setup.R' ja ha preparat l'entorn.

test_that("La funció d'autenticació funciona correctament", {
  
  # Cas 1: Credencials correctes
  resultat_ok <- authenticate_user("avalua_tfg", "uoc_tfg")
  expect_true(resultat_ok$authenticated)
  expect_equal(resultat_ok$role, "Avaluador")
  expect_equal(resultat_ok$name, "Sr/a Avaluador/a")
  
  # Cas 2: Contrasenya incorrecta
  resultat_ko_pwd <- authenticate_user("avalua_tfg", "contrasenya_erronia")
  expect_false(resultat_ko_pwd$authenticated)
  expect_null(resultat_ko_pwd$role)
  expect_null(resultat_ko_pwd$name)
  
  # Cas 3: Usuari incorrecte
  resultat_ko_user <- authenticate_user("usuari_inexistent", "uoc_tfg")
  expect_false(resultat_ko_user$authenticated)
  
  # Cas 4: Camps buits (hauria de fallar)
  resultat_buit <- authenticate_user("", "")
  expect_false(resultat_buit$authenticated)
  
})