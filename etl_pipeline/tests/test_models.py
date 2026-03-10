import os
import sys
from sqlalchemy import create_engine, inspect

# Afegim src al path per poder importar els models
SRC_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', 'src'))
if SRC_DIR not in sys.path:
    sys.path.insert(0, SRC_DIR)

import models


def test_models_metadata_creates_tables():
    # Verifica que la metadata dels models pot crear les taules sense errors
    engine = create_engine('sqlite:///:memory:')
    models.Base.metadata.create_all(engine)

    insp = inspect(engine)
    tables = insp.get_table_names()

    expected = [
        'CURSOS', 'GRUPS', 'ALUMNES', 'ASSIGNATURES', 'PROFESSORS',
        'NOTES', 'ASSISTENCIA', 'PROVES_COMPETENCIES', 'ESTADISTIQUES_AGREGADES_COMPETENCIES'
    ]

    for t in expected:
        assert t in tables
