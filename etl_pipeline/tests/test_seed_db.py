import os
import sys
import pandas as pd
from sqlalchemy import create_engine, inspect, text
from sqlalchemy.orm import sessionmaker

# Afegim el directori src per poder importar el codi de prova
SRC_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', 'src'))
if SRC_DIR not in sys.path:
    sys.path.insert(0, SRC_DIR)

import seed_db
import models
import random
import datetime


def test_generate_realistic_note_returns_float_in_range():
    for _ in range(30):
        n = seed_db.generate_realistic_note()
        assert isinstance(n, float)
        assert 0.0 <= n <= 10.0


def _prepare_engine_and_session():
	# Crea un engine SQLite en memòria i inicialitza les taules del model
	engine = create_engine('sqlite:///:memory:')
	models.Base.metadata.create_all(engine)
	Session = sessionmaker(bind=engine)
	session = Session()
	return engine, session


def test_create_cursos_assignatures_professors_insert_rows():
    engine, session = _prepare_engine_and_session()

    cursos = seed_db.create_cursos(session)
    assignatures = seed_db.create_assignatures(session)
    professors = seed_db.create_professors(session)

    with engine.connect() as conn:
        res = conn.execute(text('SELECT COUNT(*) FROM "CURSOS"'))
        assert res.scalar() == len(cursos)
        res = conn.execute(text('SELECT COUNT(*) FROM "ASSIGNATURES"'))
        assert res.scalar() == len(assignatures)
        res = conn.execute(text('SELECT COUNT(*) FROM "PROFESSORS"'))
        assert res.scalar() == len(professors)


def test_create_grups_and_alumnes_and_related_objects():
	# Test d'integració per grups, alumnes, notes, assistència i proves
	random.seed(0)
	engine, session = _prepare_engine_and_session()

	cursos = seed_db.create_cursos(session)
	assignatures = seed_db.create_assignatures(session)
	professors = seed_db.create_professors(session)

	all_alumnes, all_grups = seed_db.create_grups_i_alumnes(session, cursos)

	with engine.connect() as conn:
		res = conn.execute(text('SELECT COUNT(*) FROM "GRUPS"'))
		assert res.scalar() >= 1
		res = conn.execute(text('SELECT COUNT(*) FROM "ALUMNES"'))
		assert res.scalar() >= 1

	seed_db.create_notes(session, all_alumnes, assignatures, professors)
	orig_execute = session.execute

	def execute_wrapper(stmt, params=None, *args, **kwargs):
		# Wrapper que converteix dates/hores abans de delegar a session.execute
		def convert_value(v):
			if isinstance(v, datetime.time):
				return v.strftime("%H:%M:%S")
			if isinstance(v, datetime.date):
				return v.isoformat()
			return v

		if params is None:
			return orig_execute(stmt, params, *args, **kwargs)

		if isinstance(params, (list, tuple)):
			new_params = []
			for p in params:
				if isinstance(p, dict):
					new_params.append({k: convert_value(v) for k, v in p.items()})
				elif isinstance(p, (list, tuple)):
					new_params.append(tuple(convert_value(v) for v in p))
				else:
					new_params.append(p)
			return orig_execute(stmt, new_params, *args, **kwargs)

		if isinstance(params, dict):
			new_p = {k: convert_value(v) for k, v in params.items()}
			return orig_execute(stmt, new_p, *args, **kwargs)

		return orig_execute(stmt, params, *args, **kwargs)

	session.execute = execute_wrapper
	try:
		seed_db.create_assistencia(session, all_alumnes, assignatures)
	finally:
		# Restaurar execució original per no contaminar altres operacions
		session.execute = orig_execute
	seed_db.create_proves_competencies(session, all_alumnes)

	with engine.connect() as conn:
		res = conn.execute(text('SELECT COUNT(*) FROM "NOTES"'))
		notes_cnt = res.scalar()
		res = conn.execute(text('SELECT COUNT(*) FROM "ASSISTENCIA"'))
		assist_cnt = res.scalar()
		res = conn.execute(text('SELECT COUNT(*) FROM "PROVES_COMPETENCIES"'))
		proves_cnt = res.scalar()

	assert notes_cnt is not None and notes_cnt >= 1
	assert assist_cnt is not None and assist_cnt >= 1
	assert proves_cnt is not None


def test_populate_aggregated_stats_from_csv_inserts_table(tmp_path):
	# Construeix un CSV petit amb les columnes necessàries i comprova inserció
	csv_path = tmp_path / 'sample.csv'
	df = pd.DataFrame([
		{
			'ANY': 2023,
			'PCAT': 8.5,
			'PCAST': 7.0,
			'PANG': 6.0,
			'PMAT': 5.5,
			'PCIEN': 6.5,
			'GENERE': 'M',
			'NATURALESA': 'Public',
			'ÀREA TERRITORIAL': 'Zone1'
		},
		{
			'ANY': 2023,
			'PCAT': 9.0,
			'PCAST': 8.0,
			'PANG': 7.0,
			'PMAT': 6.5,
			'PCIEN': 7.5,
			'GENERE': 'F',
			'NATURALESA': 'Public',
			'ÀREA TERRITORIAL': 'Zone1'
		}
	])
	df.to_csv(csv_path, index=False)

	engine = create_engine('sqlite:///:memory:')
	Session = sessionmaker(bind=engine)
	session = Session()

	seed_db.populate_aggregated_stats_from_csv(session, str(csv_path))

	insp = inspect(engine)
	assert 'ESTADISTIQUES_AGREGADES_COMPETENCIES' in insp.get_table_names()

	with engine.connect() as conn:
		res = conn.execute(text('SELECT COUNT(*) FROM "ESTADISTIQUES_AGREGADES_COMPETENCIES"'))
		cnt = res.scalar()
	assert cnt is not None and cnt > 0
