import datetime
import inspect
import pytest
from sqlalchemy.orm import session as _session


# Fixture que parcheja Session.execute per convertir objectes date/time a cadenes
# Això evita avisos del adaptador sqlite3 quan es fan executemany amb dates/hores
@pytest.fixture(autouse=True, scope='session')
def patch_session_execute_for_dates():
    """Patch SQLAlchemy Session.execute to convert date/time params to strings.

    This ensures tests which bulk-insert Python date/time objects won't trigger
    the sqlite3 default adapter deprecation warnings during executemany.
    """
    orig_execute = _session.Session.execute

    def convert_value(v):
        # Converteix time a "HH:MM:SS" i date a ISO (YYYY-MM-DD)
        if isinstance(v, datetime.time):
            return v.strftime("%H:%M:%S")
        if isinstance(v, datetime.date):
            return v.isoformat()
        return v

    def wrapped_execute(self, statement, params=None, *args, **kwargs):
        # Gestiona diferents formes de params: None, llista/tupla (executemany) o dict
        if params is None:
            return orig_execute(self, statement, params, *args, **kwargs)

        if isinstance(params, (list, tuple)):
            new_params = []
            for p in params:
                if isinstance(p, dict):
                    new_params.append({k: convert_value(v) for k, v in p.items()})
                elif isinstance(p, (list, tuple)):
                    new_params.append(tuple(convert_value(v) for v in p))
                else:
                    new_params.append(p)
            return orig_execute(self, statement, new_params, *args, **kwargs)

        if isinstance(params, dict):
            new_p = {k: convert_value(v) for k, v in params.items()}
            return orig_execute(self, statement, new_p, *args, **kwargs)

        return orig_execute(self, statement, params, *args, **kwargs)

    _session.Session.execute = wrapped_execute

    try:
        yield
    finally:
        # Restaurar el mètode original per no afectar altres tests
        _session.Session.execute = orig_execute
