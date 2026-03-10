import os
import pandas as pd
import pyarrow.parquet as pq
import pyarrow as pa
from sqlalchemy import text
from sqlalchemy import inspect

# Importa les funcions de connexió a la base de dades
from db_connector import get_db_engine, dispose_db_engine

# Defineix el directori de sortida per als fitxers Parquet
# Igual que abans, utilitzem variables d'entorn amb un valor per defecte.
PARQUET_OUTPUT_DIR = os.getenv("PARQUET_OUTPUT_DIR", r"C:\Users\Serch\python_envs\uoc\tfg\data\processed_data")

def safe_read_table(engine, table_name: str) -> pd.DataFrame:
    """
    Intenta llegir una taula de manera robusta:
    1) prova pd.read_sql_table()
    2) si falla, prova pd.read_sql_query amb el nom de taula entre cometes (per noms amb majúscules/quotes)
    """
    try:
        df = pd.read_sql_table(table_name, con=engine)
        return df
    except Exception:
        # Fallback: executar SELECT * FROM "TABLE_NAME" per si calen cometes
        try:
            query = f'SELECT * FROM "{table_name}"'
            df = pd.read_sql_query(query, con=engine)
            return df
        except Exception as e:
            print(f"ERROR llegint taula '{table_name}' amb fallback: {e}")
            return pd.DataFrame()

def extract_data(table_name: str, engine) -> pd.DataFrame:
    """
    Extreu dades d'una taula específica de la base de dades.
    """
    print(f"Extreient dades de la taula: {table_name}")
    try:
        inspector = inspect(engine)
        # Comprovem si la taula existeix (sense schema o amb schema pública)
        tables = [t.lower() for t in inspector.get_table_names()]
        if table_name.lower() not in tables:
            # intentem també amb variants (pot ser que el SGBD hagi creat noms en majúscules)
            # si no existeix, fem el fallback directe i deixem que safe_read_table gestioni errors
            pass
        df = safe_read_table(engine, table_name)
        print(f"  Extretes {len(df)} files de '{table_name}'.")
        return df
    except Exception as e:
        print(f"Error en extreure dades de '{table_name}': {e}")
        return pd.DataFrame() # Retorna un DataFrame buit en cas d'error

def transform_data(df: pd.DataFrame, table_name: str) -> pd.DataFrame:
    """
    Aplica transformacions a les dades.
    Aquesta funció hauria de ser adaptada per a cada tipus de dades.
    """
    print(f"Transformant dades per: {table_name}")
    if df.empty:
        return df
    tn = table_name.lower()
    if 'nota' in tn or tn == 'notes':
        # Exemple genèric: assegurar que la columna 'nota' és float
        if 'nota' in df.columns:
            df['nota'] = pd.to_numeric(df['nota'], errors='coerce')
    if 'assist' in tn or tn == 'assistencia':
        # Exemple genèric: assegurar dies_lectius/dies_present com a enters si existeixen
        if 'dies_present' in df.columns:
            df['dies_present'] = pd.to_numeric(df['dies_present'], errors='coerce').fillna(0).astype(int)
        if 'dies_lectius' in df.columns:
            df['dies_lectius'] = pd.to_numeric(df['dies_lectius'], errors='coerce').fillna(0).astype(int)
        if 'dies_present' in df.columns and 'dies_lectius' in df.columns:
            df['percent_absentisme'] = ((df['dies_lectius'] - df['dies_present']) / df['dies_lectius'].replace(0, pd.NA)) * 100
            df['percent_absentisme'] = df['percent_absentisme'].fillna(0.0)
    # Deixar la funció oberta per afegir més regles específiques si cal
    return df

def load_data_to_parquet(df: pd.DataFrame, file_name: str):
    """
    Carrega el DataFrame transformat a un fitxer Parquet.
    """
    if df.empty:
        print(f"No hi ha dades per carregar a Parquet per '{file_name}'.")
        return

    # Assegura que el directori de sortida existeix
    if not os.path.exists(PARQUET_OUTPUT_DIR):
        os.makedirs(PARQUET_OUTPUT_DIR, exist_ok=True)
        print(f"Directori creat: {PARQUET_OUTPUT_DIR}")

    safe_name = file_name.lower().replace(' ', '_')
    file_path = os.path.join(PARQUET_OUTPUT_DIR, f"{safe_name}.parquet")
    
    try:
        # Fem servir pyarrow via pandas per escriure Parquet amb compressió snappy
        df.to_parquet(file_path, engine='pyarrow', compression='snappy', index=False)
        print(f"Dades de '{file_name}' guardades a '{file_path}' ({len(df)} files).")
    except Exception as e:
        print(f"Error en guardar dades a Parquet per '{file_name}': {e}")

def run_etl():
    """
    Funció principal per executar la pipeline ETL completa.
    """
    engine = None
    try:
        engine = get_db_engine() # Obtenir l'engine de la base de dades

        tables_to_process = [
            "CURSOS",
            "GRUPS",
            "ALUMNES",
            "ASSIGNATURES",
            "PROFESSORS",
            "NOTES",
            "ASSISTENCIA",
            "PROVES_COMPETENCIES",
            "ESTADISTIQUES_AGREGADES_COMPETENCIES"
        ]

        for table_name in tables_to_process:
            print(f"\n--- Iniciant procés ETL per la taula: {table_name} ---")
            
            df_raw = extract_data(table_name, engine)
            if not df_raw.empty:
                df_transformed = transform_data(df_raw, table_name)
                load_data_to_parquet(df_transformed, table_name)
            else:
                print(f"No s'han pogut extreure dades de '{table_name}', saltant la transformació i càrrega.")

        print("\n--- Procés ETL completat ---")

    except Exception as e:
        print(f"La pipeline ETL ha fallat: {e}")
    finally:
        dispose_db_engine() # Assegura que la connexió es tanca al final

if __name__ == "__main__":
    run_etl()