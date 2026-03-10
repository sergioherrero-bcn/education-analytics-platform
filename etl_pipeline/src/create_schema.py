# Mòdul per crear l'esquema de la base de dades a partir dels models SQLAlchemy.
# Utilitza get_db_engine() per obtenir una connexió i Base.metadata.create_all()
# per crear totes les taules definides al fitxer models.py.

from db_connector import get_db_engine, dispose_db_engine
from models import Base # Importem la Base declarativa dels nostres models

def create_database_schema():
    """
    Crea totes les taules definides en els models a la base de dades.

    Obté un engine amb get_db_engine(), crida Base.metadata.create_all(engine)
    per materialitzar les taules i tanca els recursos amb dispose_db_engine().
    """
    engine = get_db_engine()
    try:
        print("Creant l'esquema de la base de dades...")
        # Crida a SQLAlchemy per crear totes les taules declaratives
        Base.metadata.create_all(engine)
        print("Esquema creat correctament a la base de dades.")
    except Exception as e:
        # Mostra l'error si alguna operació DDL falla
        print(f"S'ha produït un error en crear l'esquema: {e}")
    finally:
        # Assegura el tancament/neteja de l'engine i connexions
        dispose_db_engine()

if __name__ == "__main__":
    # Punt d'entrada quan s'executa el script directament
    create_database_schema()