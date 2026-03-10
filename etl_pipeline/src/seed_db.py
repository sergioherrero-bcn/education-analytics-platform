# Mòdul per generar i inserir dades simulades i agregades a la BD.
# Aquest script crea cursos, assignatures, professors, grups, alumnes,
# notes, registres d'assistència i processa un CSV real per generar
# estadístiques agregades que s'insereixen a la taula ESTADISTIQUES_AGREGADES_COMPETENCIES.

import os
import io
import random
import pandas as pd
import numpy as np
from faker import Faker
from datetime import date, timedelta, time
from sqlalchemy.orm import sessionmaker
from sqlalchemy import text
from typing import List, Dict
from sqlalchemy.exc import ProgrammingError
from collections import defaultdict
from db_connector import get_db_engine, dispose_db_engine

# Paràmetres i constants de configuració del seeding (nombre d'elements, probabilitats, etc.)
NUM_CURSOS, GRUPS_PER_NIVELL, ALUMNES_PER_GRUP, NUM_PROFESSORS, NUM_ASSIGNATURES, TRIMESTRES_PER_CURS = 4, 4, 25, 30, 5, 3
ANYS_ACADEMICS_SIMULATS = ["2022-2023", "2021-2022", "2020-2021", "2019-2020", "2018-2019"]
PROBABILITAT_ASSISTENCIA, PROBABILITAT_APROVAT = 0.95, 0.75
# Generador de dades falses en català/espanyol
fake = Faker('es_CA')
# Noms d'assignatures i horari de classes ús per l'assistència simulada
NOM_ASSIGNATURES = ["Llengua Catalana i Literatura", "Llengua Castellana i Literatura", "Llengua Estrangera (Anglès)", "Matemàtiques", "Cultura Científica"]
HORARI_CLASSES = [(time(8, 0), time(9, 0)), (time(9, 0), time(10, 0)), (time(10, 0), time(11, 0)), (time(11, 30), time(12, 30)), (time(12, 30), time(13, 30))]

# Funcions d'ajuda per al procés de seeding
def generate_date_in_academic_year(start_year: int) -> date:
    """
    Genera una data aleatòria dins d'un curs escolar específic (de setembre a juny).
    """
    start_date = date(start_year, 9, 1)
    end_date = date(start_year + 1, 6, 30)
    return fake.date_between(start_date=start_date, end_date=end_date)

def clear_data(session):
	# Neteja totes les taules utilitzades pel seeding.
	# Fa TRUNCATE amb RESTART IDENTITY i gestiona el cas que la taula no existeixi.
    print("Netejant les taules existents...")
    tables = ["ESTADISTIQUES_AGREGADES_COMPETENCIES", "PROVES_COMPETENCIES", "ASSISTENCIA", "NOTES", "ALUMNES", "GRUPS", "CURSOS", "PROFESSORS", "ASSIGNATURES"]
    for table in tables:
        try:
            session.execute(text(f'TRUNCATE TABLE "{table}" RESTART IDENTITY CASCADE;'))
            print(f"  - Taula '{table}' netejada.")
        except ProgrammingError as e:
            if hasattr(e.orig, 'pgcode') and e.orig.pgcode == '42P01':
                print(f"  - Taula '{table}' no existeix, s'omet la neteja.")
                session.rollback()
            else: raise

def create_cursos(session):
	# Insereix una llista fixa de cursos a la taula CURSOS i retorna l'estructura creada.
    print("Creant cursos...")
    noms_cursos = ["1r ESO", "2n ESO", "3r ESO", "4t ESO"]
    cursos = [{"id_curs": i + 1, "nom_curs": nom, "any_inici": 2019 + i, "any_final": 2020 + i} for i, nom in enumerate(noms_cursos)]
    session.execute(text('INSERT INTO "CURSOS" (id_curs, nom_curs, any_inici, any_final) VALUES (:id_curs, :nom_curs, :any_inici, :any_final)'), cursos)
    return cursos

def create_assignatures(session):
	# Insereix les assignatures definides a la taula ASSIGNATURES i retorna la llista.
    print("Creant assignatures...")
    assignatures = [{"id_assignatura": i + 1, "nom_assignatura": nom, "area_coneixement": "Troncal"} for i, nom in enumerate(NOM_ASSIGNATURES)]
    session.execute(text('INSERT INTO "ASSIGNATURES" (id_assignatura, nom_assignatura, area_coneixement) VALUES (:id_assignatura, :nom_assignatura, :area_coneixement)'), assignatures)
    return assignatures

def create_professors(session):
	# Genera professors amb nom coherent al gènere. No afegim clau nova a la inserció SQL per evitar canvis d'esquema.
    print("Creant professors...")
    professors_full = []
    professors_for_insert = []
    for i in range(NUM_PROFESSORS):
        id_prof = i + 1
        genere = random.choice(['M', 'F'])
        if genere == 'M':
            nom = fake.first_name_male()
        else:
            nom = fake.first_name_female()
        cognom = fake.last_name()
        especialitat = random.choice(NOM_ASSIGNATURES)
        professors_full.append({"id_professor": id_prof, "nom_professor": nom, "cognom_professor": cognom, "especialitat": especialitat, "genere": genere})
        professors_for_insert.append({"id_professor": id_prof, "nom_professor": nom, "cognom_professor": cognom, "especialitat": especialitat})
    session.execute(text('INSERT INTO "PROFESSORS" (id_professor, nom_professor, cognom_professor, especialitat) VALUES (:id_professor, :nom_professor, :cognom_professor, :especialitat)'), professors_for_insert)
    return professors_full

def create_grups_i_alumnes(session, cursos_data: List[Dict]):
	# Crea grups i alumnes; retorna també un mapping id_alumne -> baseline de rendiment (no s'insereix a la BD)
    print("Creant grups i alumnes...")
    all_grups, all_alumnes = [], []
    id_grup_counter, id_alumne_counter = 1, 1
    alumnes_baseline = {}
    # Utilitzem una distribució beta per tenir majoria d'alumnes amb bon rendiment i reduir suspensos globals
    for any_academic in ANYS_ACADEMICS_SIMULATS:
        for curs in cursos_data:
            for i in range(GRUPS_PER_NIVELL):
                nom_grup = f"{curs['id_curs']}{chr(ord('A') + i)}"
                all_grups.append({"id_grup": id_grup_counter, "id_curs": curs["id_curs"], "nom_grup": nom_grup, "any_academic": any_academic})
                for _ in range(ALUMNES_PER_GRUP):
                    genere = random.choice(['M', 'F'])
                    if genere == 'M':
                        nom = fake.first_name_male()
                    else:
                        nom = fake.first_name_female()
                    cognom = fake.last_name()
                    data_naixement = fake.date_of_birth(minimum_age=12, maximum_age=16)
                    # baseline entre 0 i 1 (beta skewed a la dreta)
                    baseline = float(np.random.beta(6, 2))
                    alumnes_baseline[id_alumne_counter] = baseline
                    all_alumnes.append({"id_alumne": id_alumne_counter, "id_grup": id_grup_counter, "nom": nom, "cognom": cognom, "data_naixement": data_naixement, "genere": genere, "nivell_educatiu": "ESO", "curs": curs["nom_curs"], "any_academic": any_academic})
                    id_alumne_counter += 1
                id_grup_counter += 1
    session.execute(text('INSERT INTO "GRUPS" (id_grup, id_curs, nom_grup, any_academic) VALUES (:id_grup, :id_curs, :nom_grup, :any_academic)'), all_grups)
    session.execute(text('INSERT INTO "ALUMNES" (id_alumne, id_grup, nom, cognom, data_naixement, genere, nivell_educatiu, curs, any_academic) VALUES (:id_alumne, :id_grup, :nom, :cognom, :data_naixement, :genere, :nivell_educatiu, :curs, :any_academic)'), all_alumnes)
    return all_alumnes, all_grups, alumnes_baseline

# Reemplaç a la funció de generar nota per acceptar baseline i tendència anual
def generate_realistic_note(baseline: float, year_trend: float, subject_difficulty: float = 0.0) -> float:
	# baseline en [0,1], year_trend petit (pos/neg), subject_difficulty en [-0.2,0.2]
    # Construïm una mitjana entre 4.0 i 8.5 segons baseline i trend, amb una mica de soroll
    mean = 5.0 + 4.0 * (0.35 + 0.6 * baseline + year_trend * 0.5 - subject_difficulty)
    sd = 1.0 + (0.6 * (1 - baseline))
    val = random.gauss(mean, sd)
    val = max(0.0, min(10.0, val))
    return round(val, 2)

def create_notes(session, alumnes_data: List[Dict], assignatures_data: List[Dict], professors_data: List[Dict], alumnes_baseline: Dict[int, float], year_trends: Dict[str, float]):
    # Genera notes utilitzant baseline i year_trends per reduir suspensos i crear tendències interanuals.
    print("Creant notes amb coherència històrica i baseline d'alumnes...")
    notes = []
    id_nota_counter = 1

    alumnes_per_any = defaultdict(list)
    for alumne in alumnes_data:
        alumnes_per_any[alumne['any_academic']].append(alumne)

    # assignem petites dificultats per assignatura per variar resultats
    subject_difficulty = {a['id_assignatura']: random.uniform(-0.05, 0.1) for a in assignatures_data}

    for any_academic, alumnes_del_any in alumnes_per_any.items():
        print(f"  Generant notes per a l'any {any_academic}...")
        start_year = int(any_academic.split('-')[0])
        year_trend = year_trends.get(any_academic, 0.0)

        for alumne in alumnes_del_any:
            baseline = alumnes_baseline.get(alumne['id_alumne'], 0.5)
            for assignatura in assignatures_data:
                for trimestre in range(1, TRIMESTRES_PER_CURS + 1):
                    nota = generate_realistic_note(baseline, year_trend, subject_difficulty.get(assignatura['id_assignatura'], 0.0))
                    notes.append({
                        "id_nota": id_nota_counter, "id_alumne": alumne["id_alumne"],
                        "id_assignatura": assignatura["id_assignatura"],
                        "id_professor": random.choice(professors_data)["id_professor"],
                        "trimestre": trimestre, "nota": nota,
                        "data_avaluacio": generate_date_in_academic_year(start_year)
                    })
                    id_nota_counter += 1
    session.execute(text('INSERT INTO "NOTES" (id_nota, id_alumne, id_assignatura, id_professor, trimestre, nota, data_avaluacio) VALUES (:id_nota, :id_alumne, :id_assignatura, :id_professor, :trimestre, :nota, :data_avaluacio)'), notes)

def create_assistencia(session, alumnes_data: List[Dict], assignatures_data: List[Dict], alumnes_baseline: Dict[int, float], year_trends: Dict[str, float]):
	# Genera registres d'assistència on la probabilitat d'assistir depèn del baseline i la tendència anual.
    print("Creant registres d'assistència amb coherència històrica i baseline...")
    assistencies = []
    id_assistencia_counter = 1

    alumnes_per_any = defaultdict(list)
    for alumne in alumnes_data:
        alumnes_per_any[alumne['any_academic']].append(alumne)

    for any_academic, alumnes_del_any in alumnes_per_any.items():
        print(f"  Generant assistència per a l'any {any_academic}...")
        start_year = int(any_academic.split('-')[0])
        start_date_curs = date(start_year, 9, 15)
        end_date_curs = date(start_year + 1, 6, 20)
        alumnes_mostra = random.sample(alumnes_del_any, k=min(len(alumnes_del_any), max(5, len(alumnes_del_any) // 6)))

        year_trend = year_trends.get(any_academic, 0.0)

        for alumne in alumnes_mostra:
            baseline = alumnes_baseline.get(alumne['id_alumne'], 0.5)
            dies_lectius_generats = set()
            for _ in range(30):
                dia_lectiu = fake.date_between(start_date=start_date_curs, end_date=end_date_curs)
                while dia_lectiu in dies_lectius_generats or dia_lectiu.weekday() >= 5:
                    dia_lectiu = fake.date_between(start_date=start_date_curs, end_date=end_date_curs)
                dies_lectius_generats.add(dia_lectiu)

                assignatures_diaries = random.sample(assignatures_data, k=len(HORARI_CLASSES))
                for (hora_inici, hora_final), assignatura in zip(HORARI_CLASSES, assignatures_diaries):
                    # augmentem la probabilitat d'assistència per alumnes amb baseline alt i segons la tendència anual
                    present_prob = min(0.99, max(0.4, PROBABILITAT_ASSISTENCIA + (baseline - 0.5) * 0.2 + year_trend * 0.1))
                    present = random.random() < present_prob
                    if not present:
                        causa = "Justificada" if random.random() < 0.3 else "No justificada"
                    else:
                        causa = None
                    assistencies.append({
                        "id_assistencia": id_assistencia_counter,
                        "id_alumne": alumne["id_alumne"],
                        "id_assignatura": assignatura["id_assignatura"],
                        "data_classe": dia_lectiu,
                        "hora_inici": hora_inici,
                        "hora_final": hora_final,
                        "present": present,
                        "causa_absencia": causa
                    })
                    id_assistencia_counter += 1
    session.execute(text('INSERT INTO "ASSISTENCIA" (id_assistencia, id_alumne, id_assignatura, data_classe, hora_inici, hora_final, present, causa_absencia) VALUES (:id_assistencia, :id_alumne, :id_assignatura, :data_classe, :hora_inici, :hora_final, :present, :causa_absencia)'), assistencies)

def create_proves_competencies(session, alumnes_data: List[Dict], alumnes_baseline: Dict[int, float], year_trends: Dict[str, float]):
	# Genera proves de competències utilitzant baseline i tendència per fer resultats més realístics i coherents.
    print("Creant resultats de proves de competències...")
    proves = []
    id_prova_counter = 1
    alumnes_4t = [a for a in alumnes_data if a["curs"] == "4t ESO"]
    if not alumnes_4t:
        print("AVÍS: No s'han trobat alumnes de 4t d'ESO. S'omet la creació de proves de competències.")
        return
    for alumne in alumnes_4t:
        baseline = alumnes_baseline.get(alumne['id_alumne'], 0.5)
        year_trend = year_trends.get(alumne['any_academic'], 0.0)
        # crear puntuacions amb baseline i trend; escalar a rang plausible i afegir soroll
        def comp_score(scale=1.0):
            raw = baseline * 8.5 + year_trend * 1.5 + random.gauss(0, 0.6)
            return round(max(0.0, min(10.0, raw)), 2)
        proves.append({"id_prova": id_prova_counter, "id_alumne": alumne["id_alumne"], "any_academic": alumne["any_academic"], "cat_linguistica": comp_score(), "cas_linguistica": comp_score(), "estr_linguistica": comp_score(), "matematica": comp_score(), "cientifica": comp_score()})
        id_prova_counter += 1
    session.execute(text('INSERT INTO "PROVES_COMPETENCIES" (id_prova, id_alumne, any_academic, cat_linguistica, cas_linguistica, estr_linguistica, matematica, cientifica) VALUES (:id_prova, :id_alumne, :any_academic, :cat_linguistica, :cas_linguistica, :estr_linguistica, :matematica, :cientifica)'), proves)

def populate_aggregated_stats_from_csv(session, filepath: str):
	# Llegeix un CSV real amb resultats de proves, normalitza columnes,
	# fa melt per posar les competències en forma "long" i calcula agregats
	# per totes les combinacions possibles de columnes d'agrupació.
	# Calcula mitjana, desviació poblacional (ddof=0) i nombre d'alumnes.
    print(f"Processant el fitxer CSV real: {filepath}")
    try:
        df = pd.read_csv(filepath, sep=',', decimal='.', encoding='utf-8')
    except FileNotFoundError:
        print(f"ERROR: El fitxer {filepath} no s'ha trobat. Assegura't que la ruta és correcta.")
        return
    except Exception as e:
        print(f"ERROR: S'ha produït un error en llegir el fitxer CSV: {e}")
        return

    expected_renames = {
        'ANY': 'any',
        'PCAT': 'cat_linguistica',
        'PCAST': 'cas_linguistica',
        'PANG': 'estr_linguistica',
        'PMAT': 'matematica',
        'PCIEN': 'cientifica',
        'GENERE': 'genere',
        'NATURALESA': 'tipus_centre',
        'ÀREA TERRITORIAL': 'servei_territorial'
    }
    rename_actual = {k: v for k, v in expected_renames.items() if k in df.columns}
    if rename_actual:
        df.rename(columns=rename_actual, inplace=True)

    if 'any' in df.columns:
        df['any'] = pd.to_numeric(df['any'], errors='coerce')
        df['any_academic'] = df['any'].apply(lambda y: f"{int(y)-1}-{int(y)}" if pd.notna(y) else None)
    else:
        df['any_academic'] = None

    competencies = ['cat_linguistica', 'cas_linguistica', 'estr_linguistica', 'matematica', 'cientifica']
    columnes_agrupacio = ['any_academic', 'genere', 'tipus_centre', 'servei_territorial']

    for col in columnes_agrupacio:
        if col not in df.columns:
            df[col] = None

    value_vars = [c for c in competencies if c in df.columns]
    if not value_vars:
        print("ERROR: No s'han trobat columnes de competències al CSV. S'omet la generació d'agregats.")
        return

    for col in value_vars:
        s_raw = df[col].astype(str).fillna('')
        s_clean = s_raw.str.replace(',', '.', regex=False).str.strip()
        s_clean = s_clean.str.replace(r'[^\d\.\-]', '', regex=True)
        s_clean = s_clean.replace('', np.nan)
        df[col] = pd.to_numeric(s_clean, errors='coerce')

        n_total = len(df)
        n_valid = df[col].notna().sum()
        n_na = n_total - n_valid
        print(f"  - Columna {col}: total={n_total}, vàlids={n_valid}, no_numeric/NaN={n_na}")

    df_melted = df.melt(id_vars=columnes_agrupacio, value_vars=value_vars, var_name='nom_competencia', value_name='puntuacio')
    df_melted['puntuacio'] = pd.to_numeric(df_melted['puntuacio'], errors='coerce')
    df_melted.dropna(subset=['puntuacio'], inplace=True)

    if df_melted.empty:
        print("No hi ha dades vàlides després del melt i la neteja; s'omet la generació d'agregats.")
        return

    resultats_agregats = []
    from itertools import combinations
    for i in range(len(columnes_agrupacio) + 1):
        for combo in combinations(columnes_agrupacio, i):
            grouping_cols = list(combo) if combo else []
            groupby_cols = grouping_cols + ['nom_competencia']
            agg_result = df_melted.groupby(groupby_cols, as_index=False).agg(
                mitjana_puntuacio=('puntuacio', 'mean'),
                desviacio_estandard=('puntuacio', lambda x: float(np.std(x.to_numpy(), ddof=0)) if len(x) > 0 else 0.0),
                nombre_alumnes=('puntuacio', 'size')
            )
            for col in columnes_agrupacio:
                if col not in agg_result.columns:
                    agg_result[col] = None
            resultats_agregats.append(agg_result)

    if not resultats_agregats:
        print("No s'han generat resultats agregats (no hi havia dades vàlides).")
        return

    final_df = pd.concat(resultats_agregats, ignore_index=True)
    final_df = final_df[['any_academic', 'nom_competencia', 'genere', 'tipus_centre', 'servei_territorial', 'mitjana_puntuacio', 'desviacio_estandard', 'nombre_alumnes']]

    agrup_cols = ['any_academic', 'genere', 'tipus_centre', 'servei_territorial']
    for c in agrup_cols:
        final_df[c] = final_df[c].fillna('Tots')

    final_df['nombre_alumnes'] = final_df['nombre_alumnes'].fillna(0).astype(int)
    final_df['mitjana_puntuacio'] = final_df['mitjana_puntuacio'].fillna(0.0).astype(float)
    final_df['desviacio_estandard'] = final_df['desviacio_estandard'].fillna(0.0).astype(float)
    final_df = final_df.where(pd.notnull(final_df), None)

    print(f"S'han generat {len(final_df)} registres agregats. Inserint a la base de dades...")
    try:
        print("Tipus de columnes abans d'insert:", final_df.dtypes.to_dict())
        print("Mostra 3 registres abans d'insert:", final_df.head(3).to_dict(orient='records'))

        final_df.to_sql('ESTADISTIQUES_AGREGADES_COMPETENCIES', con=session.get_bind(), if_exists='append', index=False, chunksize=1000, method='multi')
    except Exception as e:
        print(f"ERROR en inserir a la base de dades: {e}")
        print("Mostra de les columnes del dataframe abans de l'insert:", final_df.columns.tolist())
        print("Primers 10 registres del dataframe:", final_df.head(10).to_dict(orient='records'))
        raise

    print("Dades agregades inserides correctament.")

def main():
	# Punt d'entrada: obre la connexió, crea dades simulades i processa el CSV.
    engine = get_db_engine()
    Session = sessionmaker(bind=engine)
    session = Session()
    ruta_csv_real = r"C:\Users\Serch\python_envs\uoc\tfg\data\raw_data\Avaluació_de_quart_d’Educació_Secundària_Obligatòria_20251021.csv"

    # Calculem una petita trend per any acadèmic per simular evolució (ex.: última any lleugerament millor)
    year_trends = {}
    # assignem incrementalment una millora lleu per l'any més recent
    for idx, any_academic in enumerate(ANYS_ACADEMICS_SIMULATS):
        # centralitzem al 0, últims anys +0.03, anys antics -0.03
        rel = (idx - (len(ANYS_ACADEMICS_SIMULATS)-1)/2) / max(1, len(ANYS_ACADEMICS_SIMULATS))
        year_trends[any_academic] = float(rel * 0.08)  # petites variacions en [-0.08,0.08]

    try:
        clear_data(session)
        session.commit()
        print("--- Neteja de dades completada i confirmada (COMMIT) ---\n")

        cursos = create_cursos(session)
        assignatures = create_assignatures(session)
        professors = create_professors(session)
        session.commit()
        print("--- Cursos, assignatures i professors creats i confirmats (COMMIT) ---\n")

        alumnes, _, alumnes_baseline = create_grups_i_alumnes(session, cursos)
        create_notes(session, alumnes, assignatures, professors, alumnes_baseline, year_trends)
        create_assistencia(session, alumnes, assignatures, alumnes_baseline, year_trends)
        create_proves_competencies(session, alumnes, alumnes_baseline, year_trends)
        session.commit()
        print("--- Alumnes, notes, assistència i proves simulades creades i confirmades (COMMIT) ---\n")

        populate_aggregated_stats_from_csv(session, ruta_csv_real)
        session.commit()
        print("--- Dades agregades del CSV inserides i confirmades (COMMIT) ---\n")

        print("\n=> Procés de seeding completat amb èxit!")

    except Exception as e:
        print(f"\nS'HA PRODUÏT UN ERROR DURANT L'EXECUCIÓ: {e}")
        print("Fent rollback de l'última transacció no confirmada...")
        session.rollback()
    finally:
        session.close()
        dispose_db_engine()

if __name__ == "__main__":
    main()