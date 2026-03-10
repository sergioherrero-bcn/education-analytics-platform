import os
from sqlalchemy import create_engine
from sqlalchemy.engine import Engine

# Carrega les variables d'entorn per a les credencials de la base de dades
# Utilitzem valors per defecte si les variables d'entorn no estan definides,
# per facilitar el desenvolupament local, però és bona pràctica assegurar-se
# que es defineixen en entorns de producció.
DB_HOST = os.getenv("DB_HOST", "localhost")
DB_PORT = os.getenv("DB_PORT", "5432")
DB_NAME = os.getenv("DB_NAME", "tfg_database")
DB_USER = os.getenv("DB_USER", "user_tfg")
DB_PASSWORD = os.getenv("DB_PASSWORD", "uoc_tfg")

# La cadena de connexió per PostgreSQL
DATABASE_URL = f"postgresql://{DB_USER}:{DB_PASSWORD}@{DB_HOST}:{DB_PORT}/{DB_NAME}"

# Variable global per emmagatzemar l'engine una vegada que ha estat creat
_engine: Engine | None = None

# Funció per obtenir l'engine de la base de dades
def get_db_engine() -> Engine:
    """
    Retorna una instància de SQLAlchemy Engine per connectar-se a la base de dades.
    Si l'engine ja existeix, retorna la instància existent (Singleton pattern bàsic).
    """
    global _engine
    if _engine is None:
        try:
            _engine = create_engine(DATABASE_URL)
            print(f"Connexió a la base de dades establerta a: {DB_HOST}:{DB_PORT}/{DB_NAME}")
        except Exception as e:
            print(f"Error en connectar a la base de dades: {e}")
            raise # Re-llança l'excepció perquè l'script cridant pugui manejar-la
    return _engine

# Funció per tancar l'engine de la base de dades
def dispose_db_engine():
    """
    Disposa (tanca) l'engine de la base de dades si existeix.
    """
    global _engine
    if _engine is not None:
        _engine.dispose()
        _engine = None
        print("Connexió a la base de dades tancada.")

if __name__ == "__main__":
    # Exemple d'ús directe per provar la connexió
    try:
        engine = get_db_engine()
        # Aquí fem una petita prova, per exemple, llistar taules
        with engine.connect() as connection:
            result = connection.execute("SELECT 1")
            print("Connexió de prova exitosa:", result.scalar())
    except Exception as e:
        print(f"La prova de connexió ha fallat: {e}")
    finally:
        dispose_db_engine() # Assegurem que l'engine es tanca després de la prova