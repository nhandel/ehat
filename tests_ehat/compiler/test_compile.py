"""Tests the SQL from `EhatCompiler.compile()` and what it reports about the SQL."""

from __future__ import annotations

import logging
from collections.abc import Mapping, Sequence
from dataclasses import replace
from datetime import datetime
from typing import NamedTuple, Optional

import duckdb
import pytest
import sqlglot
from sqlglot import expressions

from ehat import CompileResult, EhatCompiler, EhatQueryError
from ehat.engine.ehat_engine import EhatQueryRequest
from ehat.protocols.sql_client import SqlClient, SqlEngine
from ehat_semantic_interfaces.implementations.semantic_manifest import PydanticSemanticManifest
from tests_ehat.fixtures.manifest_fixtures import EhatEngineTestFixture, SemanticManifestSetup

logger = logging.getLogger(__name__)

pytestmark = pytest.mark.duckdb_only


class _Query(NamedTuple):
    metrics: Sequence[str]
    group_by: Sequence[str] = ()
    where: Sequence[str] = ()


# All types of metrics, filters and joins.
_QUERIES: dict[str, _Query] = {
    "simple": _Query(["revenue"], ["metric_time__week"]),
    "filtered": _Query(["revenue", "us_revenue"], ["order__channel"], ["{{ Dimension('seller__country') }} = 'CA'"]),
    "derived": _Query(["margin"], ["buyer__country"]),
    "offset": _Query(["revenue_growth"], ["metric_time__day"]),
    "ratio": _Query(["cost_share"], ["seller"]),
    "cumulative": _Query(["revenue_last_3_days", "revenue_month_to_date"], ["metric_time__day"]),
    "conversion": _Query(["signup_rate"], ["user__region__region_name"]),
    "multi_hop_roles": _Query(["revenue"], ["buyer__region__region_name", "seller__country"]),
    "two_facts": _Query(["order_count", "visits"], ["metric_time__day"]),
    "filter_by_metric": _Query(
        ["order_count"], ["metric_time__day"], ["{{ Metric('revenue', group_by=['seller']) }} > 10"]
    ),
    "group_by_metric": _Query(["order_count"], ["Metric('revenue', group_by=['seller'])"]),
    "subquery_in_filter": _Query(["revenue"], where=["{{ Entity('buyer') }} IN (SELECT user_id FROM shop.signups)"]),
    "distinct_values": _Query([], ["user__country", "region__region_name"]),
}


def _tables(sql: str) -> frozenset[str]:
    """Return the tables in SQL text, without CTEs."""
    statement = sqlglot.parse_one(sql, read="duckdb")
    cte_names = {cte.alias for cte in statement.find_all(expressions.CTE)}
    tables = {expressions.table_name(table) for table in statement.find_all(expressions.Table)}
    return frozenset(tables - cte_names)


def _check_lineage(result: CompileResult, queried_relations: frozenset[str]) -> None:
    """Check the relations against the tables in the SQL and the ones of the models that the query parser found."""
    relations = frozenset(item.relation for item in result.referenced_relations)
    assert relations == _tables(result.sql)
    assert queried_relations <= relations


@pytest.mark.parametrize("query", _QUERIES.values(), ids=_QUERIES.keys())
def test_lineage(shop_compiler: EhatCompiler, shop_database: duckdb.DuckDBPyConnection, query: _Query) -> None:
    """The reported relations are the tables in the SQL and include the ones of all queried models. The SQL runs."""
    result = shop_compiler.compile(*query)
    parse_result = shop_compiler._planner.query_parser.parse_and_validate_query(
        metric_names=query.metrics,
        group_by_names=[item for item in query.group_by if not item.startswith("Metric(")],
        where_constraint_strs=query.where,
    )
    model_to_relation = {
        model.name: model.node_relation.relation_name for model in shop_compiler._planner.manifest.semantic_models
    }
    queried_relations = frozenset(
        model_to_relation[model.semantic_model_name] for model in parse_result.queried_semantic_models
    )
    assert queried_relations
    _check_lineage(result, queried_relations)

    assert shop_database.execute(result.sql).fetchall()
    assert tuple(column[0] for column in shop_database.description or ()) == result.output_columns


@pytest.mark.parametrize("missing_index", range(3))
def test_lineage_check_finds_a_missing_relation(shop_compiler: EhatCompiler, missing_index: int) -> None:
    """Negative control: the check in `test_lineage` fails if any table is left out."""
    result = shop_compiler.compile(*_QUERIES["multi_hop_roles"])
    _check_lineage(result, frozenset())
    relations = result.referenced_relations
    assert len(relations) == 3
    incomplete_result = replace(result, referenced_relations=relations[:missing_index] + relations[missing_index + 1 :])
    with pytest.raises(AssertionError):
        _check_lineage(incomplete_result, frozenset())


def test_relation_details(shop_compiler: EhatCompiler) -> None:
    """Relations have their kind and time columns. A table in a subquery of a filter is included."""
    result = shop_compiler.compile(
        ["revenue_last_3_days"],
        ["metric_time__day", "buyer__country"],
        ["{{ Entity('buyer') }} IN (SELECT user_id FROM shop.signups)"],
    )
    assert {item.relation: (item.kind, item.time_columns) for item in result.referenced_relations} == {
        "shop.orders": ("fact", ("ordered_at",)),
        "shop.users": ("dimension", ("joined_at",)),
        "shop.signups": ("dimension", ("signed_up_at",)),
        "shop.days": ("time_spine", ("ds",)),
    }


@pytest.mark.parametrize("subquery", ("SELECT user_id FROM shop.signups", "FROM shop.signups", "TABLE shop.signups"))
def test_table_in_filter_text(shop_compiler: EhatCompiler, subquery: str) -> None:
    """All ways to write a subquery are found."""
    result = shop_compiler.compile(["revenue"], where=[f"{{{{ Entity('buyer') }}}} IN ({subquery})"])
    assert {item.relation for item in result.referenced_relations} == {"shop.orders", "shop.signups"}


def test_function_without_tables_in_filter_text(shop_compiler: EhatCompiler) -> None:
    """Negative control for `test_unknown_table_in_filter_text`: not every function is rejected."""
    result = shop_compiler.compile(["revenue"], where=["{{ Entity('buyer') }} IN (SELECT * FROM range(2))"])
    assert {item.relation for item in result.referenced_relations} == {"shop.orders"}


@pytest.mark.parametrize(
    "where",
    (
        # SQLGlot returns the text of this statement without parsing it.
        "EXPLAIN SELECT * FROM shop.signups",
        "{{ Entity('buyer') }} IN (SELECT user_id FROM query_table('shop.signups'))",
        "{{ Entity('buyer') }} IN (SELECT user_id FROM read_csv('signups.csv'))",
        "{{ Entity('buyer') }} IN (SELECT user_id FROM",
    ),
)
def test_unknown_table_in_filter_text(shop_compiler: EhatCompiler, where: str) -> None:
    """A query fails if its relations could be incomplete."""
    with pytest.raises(EhatQueryError) as exception_info:
        shop_compiler.compile(["revenue"], where=[where])
    assert exception_info.value.code == "INVALID_QUERY"


def test_sql_does_not_depend_on_earlier_queries(
    shop_manifest: PydanticSemanticManifest, shop_compiler: EhatCompiler
) -> None:
    """A query gives the same result on a new compiler and after other queries, in any order."""
    first_results = {name: EhatCompiler(shop_manifest, "duckdb").compile(*query) for name, query in _QUERIES.items()}
    for name in (*_QUERIES, *reversed(_QUERIES)):
        assert shop_compiler.compile(*_QUERIES[name]) == first_results[name]


def test_sql_does_not_depend_on_shared_nodes(shop_manifest: PydanticSemanticManifest) -> None:
    """If the second plan had nodes of the first one, some IDs would be duplicates, and the SQL would be longer."""
    first_query = _Query(["visitor_events"], ["metric_time__day"])
    second_query = _Query(["visitor_events", "revenue_growth", "revenue"], ["metric_time__day"])
    compiler = EhatCompiler(shop_manifest, "duckdb")
    compiler.compile(*first_query)
    assert compiler.compile(*second_query) == EhatCompiler(shop_manifest, "duckdb").compile(*second_query)


@pytest.mark.parametrize(
    "metric_names, group_by_names",
    (
        (["bookings"], ["listing__country_latest"]),
        (["bookings_per_booker", "views"], ["metric_time__month"]),
        (["trailing_2_months_revenue", "bookings_growth_2_weeks"], ["metric_time__day"]),
        (["visit_buy_conversion_rate_7days"], ["metric_time__day"]),
        ([], ["listing__country_latest", "listing__is_lux_latest"]),
    ),
)
def test_same_sql_as_engine(
    ehat_engine_test_fixture_mapping: Mapping[SemanticManifestSetup, EhatEngineTestFixture],
    simple_semantic_manifest: PydanticSemanticManifest,
    sql_client: SqlClient,
    metric_names: Sequence[str],
    group_by_names: Sequence[str],
) -> None:
    """The compiler uses the same optimizers and column order as `EhatEngine`."""
    engine = ehat_engine_test_fixture_mapping[SemanticManifestSetup.SIMPLE_MANIFEST].ehat_engine
    request = EhatQueryRequest.create(metric_names=metric_names, group_by_names=group_by_names)
    compiler = EhatCompiler(simple_semantic_manifest, sql_client.sql_engine_type)
    assert compiler.compile(metric_names, group_by_names).sql == engine.explain(request).sql_statement.sql


def test_dialects(shop_manifest: PydanticSemanticManifest) -> None:
    """Every dialect works as an engine and as a name, and gives SQL that is valid in it."""
    query = _Query(["revenue_last_3_days", "signup_rate"], ["metric_time__day"])
    engine_to_sql: dict[SqlEngine, str] = {}
    for engine in SqlEngine:
        name = engine.value.lower()
        result = EhatCompiler(shop_manifest, engine).compile(*query)
        assert result == EhatCompiler.from_manifest_json(shop_manifest.json(), name).compile(*query)
        assert sqlglot.parse_one(result.sql, read=name) is not None
        assert {item.relation for item in result.referenced_relations} == {
            "shop.orders",
            "shop.visits",
            "shop.signups",
            "shop.days",
        }
        engine_to_sql[engine] = result.sql
    assert len(engine_to_sql) == 7
    # Negative control: the dialect is not ignored.
    assert len({engine_to_sql[engine] for engine in (SqlEngine.BIGQUERY, SqlEngine.CLICKHOUSE, SqlEngine.DUCKDB)}) == 3


@pytest.mark.parametrize("engine", SqlEngine)
def test_rolling_total_adds_up_each_day_first(shop_manifest: PydanticSemanticManifest, engine: SqlEngine) -> None:
    """The optimizer for rolling totals is used for every engine."""
    sql = EhatCompiler(shop_manifest, engine).compile(["revenue_last_3_days"], ["metric_time__day"]).sql
    sum_count = len(list(sqlglot.parse_one(sql, read=engine.value.lower()).find_all(expressions.Sum)))
    if sum_count != 2:
        pytest.fail(f"Expected 2 SUMs on {engine.value}, got {sum_count}:\n{sql}")


def test_unsupported_dialect(shop_manifest: PydanticSemanticManifest) -> None:  # noqa: D103
    with pytest.raises(EhatQueryError) as exception_info:
        EhatCompiler(shop_manifest, "trino")
    assert exception_info.value.code == "UNSUPPORTED_DIALECT_FEATURE"
    assert "duckdb" in exception_info.value.candidates


@pytest.mark.parametrize(
    "metric_name, on_empty, expected_value",
    (
        ("order_count", "NULL", None),
        ("buyers", "ZERO", 0),
        ("revenue", "NULL", None),
        ("average_amount", "NULL", None),
        ("smallest_amount", "NULL", None),
        ("largest_amount", "NULL", None),
        ("median_amount", "NULL", None),
        ("revenue_or_0", "ZERO", 0),
        ("revenue_or_7", "FILL:7", 7),
        ("all_time_buyers", "ZERO", 0),
        ("all_time_revenue_or_7", "FILL:7", 7),
        ("all_time_revenue_or_3", "FILL:3", 3),
        ("margin", "COMPUTED", None),
        ("cost_share", "COMPUTED", None),
    ),
)
def test_empty_set_behavior(
    shop_compiler: EhatCompiler,
    shop_database: duckdb.DuckDBPyConnection,
    metric_name: str,
    on_empty: str,
    expected_value: Optional[int],
) -> None:
    """The reported value is what DuckDB returns if no rows match."""
    result = shop_compiler.compile([metric_name], where=["{{ Dimension('order__channel') }} = 'phone'"])
    (behavior,) = result.empty_set_behaviors
    assert (behavior.output_column, behavior.on_empty) == (metric_name, on_empty)
    assert shop_database.execute(result.sql).fetchall() == [(expected_value,)]
    # Negative control: the value is not the same if some rows match.
    assert shop_database.execute(shop_compiler.compile([metric_name]).sql).fetchall() != [(expected_value,)]


def test_time_constraint(shop_compiler: EhatCompiler, shop_database: duckdb.DuckDBPyConnection) -> None:
    """Both ends are included, and either can be left out."""

    def _order_count(start: Optional[datetime], end: Optional[datetime]) -> int:
        result = shop_compiler.compile(["order_count"], time_constraint_start=start, time_constraint_end=end)
        ((count,),) = shop_database.execute(result.sql).fetchall()
        return count

    january_30, february_2 = datetime(2024, 1, 30), datetime(2024, 2, 2)
    assert _order_count(None, None) == 91
    assert _order_count(january_30, february_2) == 4
    assert _order_count(january_30, None) == 91 - 29
    assert _order_count(None, february_2) == 33
    with pytest.raises(EhatQueryError) as exception_info:
        _order_count(february_2, january_30)
    assert exception_info.value.code == "INVALID_QUERY"


def test_saved_query(shop_compiler: EhatCompiler, shop_database: duckdb.DuckDBPyConnection) -> None:
    """The SQL has the filters of the saved query and of the call, but not its order and limit."""
    result = shop_compiler.compile(saved_query="big_sellers")
    assert set(result.output_columns) == {
        "metric_time__week",
        "seller",
        "buyer__region__region_name",
        "seller__revenue",
        "revenue",
        "order_count",
    }
    assert len(shop_database.execute(result.sql).fetchall()) > 5

    def _order_count(where: Sequence[str]) -> int:
        sql = shop_compiler.compile(saved_query="big_sellers", where=where).sql
        ((count,),) = shop_database.execute(f"SELECT SUM(order_count) FROM ({sql})").fetchall()
        return count

    web_order_ids = [order_id for order_id in range(91) if order_id % 4 != 0]
    assert _order_count(()) == len(web_order_ids)
    assert _order_count(["{{ Entity('buyer') }} = 1"]) == sum(1 for order_id in web_order_ids if order_id % 3 == 1)
    for query in (_Query(["revenue"]), _Query([], ["seller"])):
        with pytest.raises(EhatQueryError, match="not valid: big_sellers"):
            shop_compiler.compile(*query, saved_query="big_sellers")


def test_partition_composable(shop_compiler: EhatCompiler) -> None:
    """Results that can't be updated by period say why."""
    assert shop_compiler.compile(["revenue"], ["metric_time__day"]).partition_composable
    for item in ("Metric('revenue', group_by=['seller'])", "TimeDimension('metric_time', date_part_name='month')"):
        result = shop_compiler.compile(["revenue"], [item])
        assert not result.partition_composable
        assert result.warnings == ("live_only_grouping",)
