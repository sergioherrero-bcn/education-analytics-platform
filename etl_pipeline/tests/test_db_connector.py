import os
import sys
import importlib
import pytest

# Afegim src al path per poder importar db_connector
SRC_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', 'src'))
if SRC_DIR not in sys.path:
    sys.path.insert(0, SRC_DIR)

import db_connector


def test_get_and_dispose_engine(monkeypatch):
    # Comprova que get_db_engine crida create_engine una vegada i dispose_db_engine crida dispose()
    disposed = {'called': False}

    class DummyEngine:
        def dispose(self):
            disposed['called'] = True

    def dummy_create_engine(url):
        return DummyEngine()

    db_connector._engine = None
    monkeypatch.setattr(db_connector, 'create_engine', dummy_create_engine)

    e1 = db_connector.get_db_engine()
    assert isinstance(e1, DummyEngine)

    e2 = db_connector.get_db_engine()
    assert e1 is e2

    db_connector.dispose_db_engine()
    assert disposed['called'] is True
    assert db_connector._engine is None


def test_get_db_engine_raises_when_create_fails(monkeypatch):
    # Comprova que l'excepció de create_engine es repropaga
    def raise_exc(url):
        raise RuntimeError("create_engine failed")

    db_connector._engine = None
    monkeypatch.setattr(db_connector, 'create_engine', raise_exc)

    with pytest.raises(RuntimeError):
        db_connector.get_db_engine()
