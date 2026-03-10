import os
import sys
from sqlalchemy import create_engine, inspect

# Afegim src al path per poder importar create_schema
SRC_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', 'src'))
if SRC_DIR not in sys.path:
    sys.path.insert(0, SRC_DIR)

import create_schema


def test_create_database_schema_creates_tables_and_disposes(monkeypatch):
    # Crea un engine fals i comprova que la funció crea taules i crida dispose
    engine = create_engine('sqlite:///:memory:')

    def fake_get_engine():
        return engine

    disposed = {'called': False}

    def fake_dispose():
        disposed['called'] = True

    monkeypatch.setattr(create_schema, 'get_db_engine', fake_get_engine)
    monkeypatch.setattr(create_schema, 'dispose_db_engine', fake_dispose)

    create_schema.create_database_schema()

    insp = inspect(engine)
    assert 'CURSOS' in insp.get_table_names()
    assert disposed['called'] is True
