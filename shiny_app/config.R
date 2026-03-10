# Defineix la font de dades. Pot ser "postgresql" o "parquet".
# Per defecte a PostgreSQL si no s'estableix la variable d'entorn
# DATA_SOURCE <- Sys.getenv("DATA_SOURCE", "postgresql")
DATA_SOURCE <- Sys.getenv("DATA_SOURCE", "parquet")

# Configuració per PostgreSQL (si DATA_SOURCE == "postgresql")
DB_HOST <- Sys.getenv("DB_HOST", "localhost")
DB_PORT <- Sys.getenv("DB_PORT", "5432")
DB_NAME <- Sys.getenv("DB_NAME", "tfg_database")
DB_USER <- Sys.getenv("DB_USER", "user_tfg")
DB_PASSWORD <- Sys.getenv("DB_PASSWORD", "uoc_tfg")

# Configuració per Parquet (si DATA_SOURCE == "parquet")
# PARQUET_DIR <- Sys.getenv("PARQUET_DIR", "../data/processed_data") # Directori on es guarden els fitxers Parquet
PARQUET_DIR <- Sys.getenv("PARQUET_DIR", here::here("data", "processed_data"))
