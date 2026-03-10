# 1. Carregar objectes globals, dades i funcions
#    global.R s'executa automàticament si existeix, però ser explícit és millor.
# source("global.R", local = TRUE)
source(here::here("shiny_app", "global.R"), local = TRUE)

# 2. Carregar la definició de la UI des del fitxer ui.R
# source("ui.R", local = TRUE)
# L'arxiu ui.R ha de definir una variable anomenada 'ui'
source(here::here("shiny_app", "ui.R"), local = TRUE)

# 3. Carregar la definició del Server des del fitxer server.R
# source("server.R", local = TRUE)
# L'arxiu server.R ha de definir una variable anomenada 'server'
source(here::here("shiny_app", "server.R"), local = TRUE)

# 4. Crear i llançar l'objecte de l'aplicació Shiny
shinyApp(ui = ui, server = server)