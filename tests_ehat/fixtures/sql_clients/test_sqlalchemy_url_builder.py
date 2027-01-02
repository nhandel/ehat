"""Test URL conversion from ehat format to SqlAlchemy format."""

from __future__ import annotations

import pytest

from tests_ehat.fixtures.connection_url import SqlEngineConnectionParameterSet
from tests_ehat.fixtures.sql_clients.sqlalchemy_url_builder import SqlAlchemyUrlBuilder


def test_duckdb_in_memory_url() -> None:
    """Test DuckDB in-memory URL conversion."""
    params = SqlEngineConnectionParameterSet.create_from_url("duckdb://")
    url = SqlAlchemyUrlBuilder.build_url(params, password="", schema=None)

    assert url.drivername == "duckdb"
    assert url.database is None  # In-memory


def test_duckdb_file_based_url() -> None:
    """Test DuckDB file-based URL conversion."""
    params = SqlEngineConnectionParameterSet.create_from_url("duckdb:///tmp/test.db")
    url = SqlAlchemyUrlBuilder.build_url(params, password="", schema=None)

    assert url.drivername == "duckdb"
    assert url.database == "tmp/test.db"


def test_postgresql_url() -> None:
    """Test PostgreSQL URL conversion."""
    params = SqlEngineConnectionParameterSet.create_from_url("postgresql://user@localhost:5432/testdb")
    url = SqlAlchemyUrlBuilder.build_url(params, password="secret", schema="myschema")

    assert url.drivername == "postgresql+psycopg2"
    assert url.username == "user"
    assert url.password == "secret"
    assert url.host == "localhost"
    assert url.port == 5432
    assert url.database == "testdb"
    assert "search_path=myschema" in url.query.get("options", "")


@pytest.mark.skip(reason="Databricks URL with semicolon is not yet supported")
def test_databricks_url_with_semicolon() -> None:
    """Test Databricks URL with semicolon-separated http_path."""
    params = SqlEngineConnectionParameterSet.create_from_url(
        "databricks://workspace.cloud.databricks.com:443/main;httppath=/sql/1.0/warehouses/abc"
    )
    url = SqlAlchemyUrlBuilder.build_url(params, password="dapi_token", schema="default")

    assert url.drivername == "databricks"
    assert url.username == "token"
    assert url.password == "dapi_token"
    assert url.host == "workspace.cloud.databricks.com"
    assert url.port == 443
    assert url.database == "main"
    assert (
        url.query["http_path"]
        == "databricks://workspace.cloud.databricks.com:443/main;httppath=/sql/1.0/warehouses/abc"
    )
    assert url.query["schema"] == "default"


def test_snowflake_url_with_warehouse() -> None:
    """Test Snowflake URL with warehouse parameter."""
    params = SqlEngineConnectionParameterSet.create_from_url(
        "snowflake://user@account.us-east-1:443/database?warehouse=compute_wh"
    )
    url = SqlAlchemyUrlBuilder.build_url(params, password="secret", schema="schema1")

    assert url.drivername == "snowflake"
    assert url.username == "user"
    assert url.password is None
    assert url.host == "account.us-east-1"
    assert url.database == "database"
    assert url.query["warehouse"] == "compute_wh"
    assert url.query["schema"] == "schema1"


def test_redshift_url() -> None:
    """Test Redshift URL conversion. The user of an IAM role has a colon in its name."""
    params = SqlEngineConnectionParameterSet.create_from_url(
        "redshift://IAMR%3Arole@host.redshift.amazonaws.com:5439/dev"
    )
    url = SqlAlchemyUrlBuilder.build_url(params, password="secret", schema="analytics")

    assert url.drivername == "ehat_redshift_psycopg2"
    assert url.username == "IAMR:role"
    assert url.password == "secret"
    assert url.host == "host.redshift.amazonaws.com"
    assert url.port == 5439
    assert url.database == "dev"


def test_clickhouse_url_keeps_warehouse_database() -> None:
    """ClickHouse connect-time database is the warehouse from the URL, not the per-test schema."""
    params = SqlEngineConnectionParameterSet.create_from_url("clickhouse://ehat@localhost/ehat")
    url = SqlAlchemyUrlBuilder.build_url(params, password="ehat", schema="eh_test_schema")

    assert url.drivername == "clickhousedb"
    assert url.username == "ehat"
    assert url.password == "ehat"
    assert url.host == "localhost"
    assert url.port == 8123
    assert url.database == "ehat"
    # `join_use_nulls` has to come from the compiled SQL.
    assert not url.query


def test_bigquery_url() -> None:
    """Test BigQuery URL with JSON credentials."""
    credentials_json = '{"type": "service_account", "project_id": "my-project", "client_email": "test@test.com"}'
    params = SqlEngineConnectionParameterSet.create_from_url("bigquery://")
    url = SqlAlchemyUrlBuilder.build_url(params, password=credentials_json, schema="my_dataset")

    assert url.drivername == "bigquery"
    assert url.host == "my-project"
    assert url.database == "my_dataset"
