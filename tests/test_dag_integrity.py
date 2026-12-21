"""DAG integrity tests: every DAG file in dags/ must load without errors."""
from pathlib import Path

import pytest
from airflow.dag_processing.dagbag import DagBag

DAGS_FOLDER = Path(__file__).parent.parent / "dags"


@pytest.fixture(scope="session")
def dag_bag():
    return DagBag(dag_folder=str(DAGS_FOLDER), include_examples=False)


def test_no_import_errors(dag_bag):
    assert dag_bag.import_errors == {}, f"Import errors: {dag_bag.import_errors}"


def test_dags_found(dag_bag):
    assert len(dag_bag.dags) > 0, "No DAGs found in dags/"


def test_every_dag_has_tags(dag_bag):
    missing = [dag_id for dag_id, dag in dag_bag.dags.items() if not dag.tags]
    assert not missing, f"DAGs without tags: {missing}"
