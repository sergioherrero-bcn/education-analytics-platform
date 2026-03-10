import os
import sys
import pandas as pd
import pytest

# Afegim src al path per poder importar el script ETL
SRC_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', 'src'))
if SRC_DIR not in sys.path:
    sys.path.insert(0, SRC_DIR)

import etl_script


def test_transform_data_notes():
    # Comprova la transformació de la columna 'nota' a tipus numèric
    df = pd.DataFrame({'nota': ['8.5', 'NaN', '5.25']})
    out = etl_script.transform_data(df.copy(), 'notes')
    assert 'nota' in out.columns
    assert out['nota'].dtype.kind in 'fi'
    assert pytest.approx(8.5, rel=1e-6) == out['nota'].iloc[0]


def test_transform_data_assistencia():
    # Comprova càlcul d'absentisme percentual a partir dels dies
    df = pd.DataFrame({'dies_present': [18, 5], 'dies_lectius': [20, 10]})
    out = etl_script.transform_data(df.copy(), 'assistencia')
    assert 'percent_absentisme' in out.columns
    assert out['percent_absentisme'].iloc[0] == pytest.approx(((20 - 18) / 20) * 100)


def test_load_data_to_parquet_writes_file(tmp_path):
    # Verifica que la funció escriu un fitxer parquet amb nom normalitzat
    etl_script.PARQUET_OUTPUT_DIR = str(tmp_path)
    df = pd.DataFrame({'a': [1, 2, 3]})
    etl_script.load_data_to_parquet(df, 'My Table')

    expected_file = tmp_path / 'my_table.parquet'
    assert expected_file.exists()

    df2 = pd.read_parquet(str(expected_file))
    assert len(df2) == 3
