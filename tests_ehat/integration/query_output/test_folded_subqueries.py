"""Folding a subquery into the query that reads it must not change the rows."""

from __future__ import annotations

import logging
from typing import Optional, Tuple

import pytest
from ehat_semantics.specs.where_filter.where_filter_spec_factory import _split_at_columns
from ehat_semantics.sql.reserved_words import mark_name_in_filter
from ehat_semantics.sql.sql_bind_parameters import SqlBindParameterSet
from ehat_semantics.sql.sql_exprs import (
    SqlAggregateFunctionExpression,
    SqlColumnAliasReferenceExpression,
    SqlColumnReference,
    SqlColumnReferenceExpression,
    SqlComparison,
    SqlComparisonExpression,
    SqlExpressionNode,
    SqlFunction,
    SqlGenerateUuidExpression,
    SqlIntegerExpression,
    SqlStringExpression,
    SqlStringLiteralExpression,
)
from ehat_semantics.sql.sql_join_type import SqlJoinType
from ehat_semantics.sql.sql_table import SqlTable

from ehat.engine.ehat_engine import EhatQueryRequest
from ehat.protocols.sql_client import SqlEngine
from ehat.sql.optimizer.optimization_levels import SqlOptimizationLevel
from ehat.sql.optimizer.rewriting_sub_query_reducer import SqlRewritingSubQueryReducer
from ehat.sql.sql_plan import SqlPlan, SqlSelectColumn
from ehat.sql.sql_select_node import SqlJoinDescription, SqlSelectStatementNode
from ehat.sql.sql_table_node import SqlTableNode
from tests_ehat.integration.conftest import IntegrationTestHelpers

logger = logging.getLogger(__name__)

_COUNTRY = "{{ Dimension('listing__country_latest') }}"
_IS_INSTANT = "{{ Dimension('booking__is_instant') }}"


def _query_and_check_rows(
    it_helpers: IntegrationTestHelpers, group_by_names: Tuple[str, ...], where: Optional[str]
) -> Tuple[str, int]:
    """Check that optimized SQL gives the rows of unoptimized SQL. Returns the optimized SQL and the number of rows."""
    results = []
    for level in (SqlOptimizationLevel.O0, SqlOptimizationLevel.O5):
        request = EhatQueryRequest.create(
            metric_names=("referred_bookings",),
            group_by_names=group_by_names,
            where_constraints=(where,) if where else None,
            sql_optimization_level=level,
        )
        table = it_helpers.ehat_engine.query(request).result_df
        if table is None:
            pytest.fail("No result")
        results.append(sorted(table.rows, key=str))
    sql = it_helpers.ehat_engine.explain(request).sql_statement.sql
    if results[0] != results[1]:
        pytest.fail(f"Expected {results[0]}, got {results[1]} from:\n{sql}")
    return sql, len(results[0])


def test_count_is_folded_only_with_group_by(it_helpers: IntegrationTestHelpers) -> None:
    """`COUNT(x)` replaces the sum of a CASE, except when an empty input has to give NULL instead of 0."""
    sql, row_count = _query_and_check_rows(it_helpers, ("listing",), None)
    if "COUNT(referrer_id)" not in sql or sql.count("SELECT") != 1 or row_count == 0:
        pytest.fail(f"Expected a single SELECT with a COUNT and some rows, got {row_count} rows from:\n{sql}")

    _query_and_check_rows(it_helpers, (), f"{_COUNTRY} = 'nowhere'")


@pytest.mark.parametrize(
    "where, is_folded",
    (
        (f"{_COUNTRY} = 'us' OR {_COUNTRY} = 'O''Brien'", True),
        # The outer query doesn't have the name that was typed by hand, so the subquery has to stay.
        (f"{_COUNTRY} = 'us' AND listing__country_latest <> 'a'", False),
        # This is a comparison with the text 'It''s listing__country_latest', not with the value of the column.
        (f"{_COUNTRY} = 'us' AND LENGTH('It''s {_COUNTRY}') = 28", False),
        # The same, but the quotes in the comments make it look like the name is outside quotes.
        (f"{_COUNTRY} = 'us' AND /* ` */ LENGTH('`{_COUNTRY}`') = 25 /* ` */", False),
        # Three quotes start another kind of text in some engines.
        (f"{_COUNTRY} = 'us' AND LENGTH('''a') = 2", False),
    ),
)
def test_filter_on_joined_column(it_helpers: IntegrationTestHelpers, where: str, is_folded: bool) -> None:
    """A filter is folded only if the places of its column names are certain."""
    if "''" in where and it_helpers.sql_client.sql_engine_type is SqlEngine.BIGQUERY:
        pytest.skip("BigQuery doesn't support two quotes for a quote in text")
    sql, row_count = _query_and_check_rows(it_helpers, ("listing",), where)
    if (sql.count("SELECT") == 1) is not is_folded or row_count == 0:
        pytest.fail(f"Expected {is_folded=} and some rows, got {row_count} rows from:\n{sql}")


def test_filter_on_ratio_keeps_order_of_operations(it_helpers: IntegrationTestHelpers) -> None:
    """`1.0 / ratio` must not become `1.0 / bookings / listings`."""
    ratio = "{{ Metric('bookings_per_listing', group_by=['listing']) }}"
    sql, row_count = _query_and_check_rows(it_helpers, ("listing",), f"1.0 / {ratio} > 0.03")
    if "WHERE 1.0 / (CAST" not in sql or row_count == 0:
        pytest.fail(f"Expected brackets around the ratio and some rows, got {row_count} rows from:\n{sql}")


def test_filter_with_double_quoted_apostrophe(it_helpers: IntegrationTestHelpers) -> None:
    """Some engines use double quotes for text. The apostrophe in it doesn't start another text."""
    request = EhatQueryRequest.create(
        metric_names=("bookings",),
        group_by_names=("listing",),
        where_constraints=(f"{_COUNTRY} = \"O'Brien\" AND {_IS_INSTANT} AND LENGTH('{_COUNTRY}') = 23",),
    )
    sql = it_helpers.ehat_engine.explain(request).sql_statement.sql
    if "LENGTH('listing__country_latest') = 23" not in sql:
        pytest.fail(f"The text in quotes changed:\n{sql}")


@pytest.mark.parametrize("name", ("order", "user"))
def test_changed_reserved_word_is_quoted(name: str) -> None:
    """The name from `{{ Entity('order') | upper }}` has no known place, so the whole filter is left as text."""
    marked_name = mark_name_in_filter(name)
    for changed_name in (marked_name.upper(), f'"{marked_name.upper()}"'):
        split_sql = _split_at_columns(f"\0{marked_name}\0 = 1 OR {changed_name} = 2")
        if split_sql != ():
            pytest.fail(f"Expected no known columns, got {split_sql}")


def _column(table_alias: str, column_name: str) -> SqlColumnReferenceExpression:
    return SqlColumnReferenceExpression.create(SqlColumnReference(table_alias, column_name))


def _check_reduced_rows(it_helpers: IntegrationTestHelpers, node: SqlSelectStatementNode) -> str:
    """Check that the reducer keeps the rows of `node`, and return the reduced SQL."""
    render = it_helpers.sql_client.sql_plan_renderer.render_sql_plan
    sql = render(SqlPlan(SqlRewritingSubQueryReducer().optimize(node))).sql
    expected = it_helpers.sql_client.query(render(SqlPlan(node)).sql).rows
    actual = it_helpers.sql_client.query(sql).rows
    if not expected or sorted(actual, key=str) != sorted(expected, key=str):
        pytest.fail(f"Expected {expected}, got {actual} from:\n{sql}")
    return sql


def _source(
    it_helpers: IntegrationTestHelpers, table_name: str, table_alias: str = "t", **columns: SqlExpressionNode
) -> SqlSelectStatementNode:
    return SqlSelectStatementNode.create(
        description="Source",
        select_columns=tuple(SqlSelectColumn(expr=expr, column_alias=alias) for alias, expr in columns.items()),
        from_source=SqlTableNode.create(SqlTable(schema_name=it_helpers.source_schema, table_name=table_name)),
        from_source_alias=table_alias,
    )


def test_count_input_of_unmatched_row_stays_null(it_helpers: IntegrationTestHelpers) -> None:
    """`CASE WHEN x IS NOT NULL THEN 1 ELSE 0 END` is 0 for an unmatched row if it's moved out of the joined query."""
    count_input = SqlStringExpression.create(
        sql_expr="CASE WHEN referrer_id IS NOT NULL THEN 1 ELSE 0 END",
        text_around_columns=("CASE WHEN ", " IS NOT NULL THEN 1 ELSE 0 END"),
        columns=(SqlColumnReferenceExpression.create(SqlColumnReference("t", "referrer_id"), False),),
        is_row_level=True,
    )
    bookings = _source(it_helpers, "fct_bookings", listing=_column("t", "listing_id"), referred=count_input)
    listings = SqlSelectStatementNode.create(
        description="Listings",
        select_columns=(
            SqlSelectColumn(_column("listings", "listing_id"), "listing_id"),
            SqlSelectColumn(_column("bookings", "referred"), "referred"),
        ),
        from_source=SqlTableNode.create(SqlTable(it_helpers.source_schema, "dim_listings_latest")),
        from_source_alias="listings",
        join_descs=(
            SqlJoinDescription(
                right_source=bookings,
                right_source_alias="bookings",
                on_condition=SqlComparisonExpression.create(
                    _column("listings", "listing_id"), SqlComparison.EQUALS, _column("bookings", "listing")
                ),
                join_type=SqlJoinType.LEFT_OUTER,
            ),
        ),
    )
    _check_reduced_rows(it_helpers, listings)


@pytest.mark.parametrize(
    "join_type, is_left_filtered, select_count",
    (
        (SqlJoinType.LEFT_OUTER, True, 1),
        # A filter on the right columns would also remove the listings without a match.
        (SqlJoinType.LEFT_OUTER, False, 2),
        (SqlJoinType.INNER, True, 1),
        (SqlJoinType.INNER, False, 1),
        # A filter on either side would also remove the rows that only the other side has.
        (SqlJoinType.FULL_OUTER, True, 2),
        (SqlJoinType.FULL_OUTER, False, 2),
    ),
)
def test_filter_of_joined_source(
    it_helpers: IntegrationTestHelpers, join_type: SqlJoinType, is_left_filtered: bool, select_count: int
) -> None:
    """The filter of a source is applied after the join only if that removes the same rows."""
    listings = _source(it_helpers, "dim_listings_latest", "a", listing=_column("a", "listing_id"))
    views = _source(it_helpers, "fct_views", "b", listing=_column("b", "listing_id"), viewer=_column("b", "user_id"))
    if is_left_filtered:
        listings = listings.with_where_clause(
            SqlComparisonExpression.create(
                _column("a", "capacity"), SqlComparison.GREATER_THAN, SqlIntegerExpression.create(3)
            )
        )
    else:
        views = views.with_where_clause(
            SqlComparisonExpression.create(
                _column("b", "user_id"), SqlComparison.EQUALS, SqlStringLiteralExpression.create("u0004114")
            )
        )
    node = SqlSelectStatementNode.create(
        description="Listings and views",
        select_columns=(
            SqlSelectColumn(_column("listings", "listing"), "listing"),
            SqlSelectColumn(_column("views", "listing"), "viewed_listing"),
            SqlSelectColumn(_column("views", "viewer"), "viewer"),
        ),
        from_source=listings,
        from_source_alias="listings",
        join_descs=(
            SqlJoinDescription(
                right_source=views,
                right_source_alias="views",
                on_condition=SqlComparisonExpression.create(
                    _column("listings", "listing"), SqlComparison.EQUALS, _column("views", "listing")
                ),
                join_type=join_type,
            ),
        ),
    )
    sql = _check_reduced_rows(it_helpers, node)
    if sql.count("SELECT") != select_count:
        pytest.fail(f"Expected {select_count} SELECTs in:\n{sql}")


def _hosts_and_viewers(
    it_helpers: IntegrationTestHelpers,
    listing_filter: Optional[SqlExpressionNode] = None,
    view_filter: Optional[SqlExpressionNode] = None,
    join_type: SqlJoinType = SqlJoinType.INNER,
    comparison: SqlComparison = SqlComparison.EQUALS,
    **listing_columns: SqlExpressionNode,
) -> SqlSelectStatementNode:
    """Joins two tables that both have a `user_id`."""
    listings = _source(it_helpers, "dim_listings_latest", "a", listing=_column("a", "listing_id"), **listing_columns)
    views = _source(it_helpers, "fct_views", "b", listing=_column("b", "listing_id"), viewer=_column("b", "user_id"))
    return SqlSelectStatementNode.create(
        description="Listings and viewers",
        select_columns=(
            SqlSelectColumn(_column("listings", "listing"), "listing"),
            SqlSelectColumn(_column("views", "viewer"), "viewer"),
        ),
        from_source=listings.with_where_clause(listing_filter) if listing_filter else listings,
        from_source_alias="listings",
        join_descs=(
            SqlJoinDescription(
                right_source=views.with_where_clause(view_filter) if view_filter else views,
                right_source_alias="views",
                on_condition=SqlComparisonExpression.create(
                    _column("listings", "listing"), comparison, _column("views", "listing")
                ),
                join_type=join_type,
            ),
        ),
    )


def _is_user(user: SqlExpressionNode) -> SqlExpressionNode:
    return SqlComparisonExpression.create(user, SqlComparison.EQUALS, SqlStringLiteralExpression.create("u0004114"))


@pytest.mark.parametrize(
    "join_type, comparison, is_left_filtered, select_count",
    (
        (SqlJoinType.LEFT_OUTER, SqlComparison.EQUALS, True, 1),
        (SqlJoinType.INNER, SqlComparison.EQUALS, True, 1),
        (SqlJoinType.INNER, SqlComparison.EQUALS, False, 1),
        # An engine can choose to join a range last, and then the filter has to limit the rows first.
        (SqlJoinType.INNER, SqlComparison.LESS_THAN_OR_EQUALS, True, 2),
    ),
)
def test_moved_filter_has_table_name(
    it_helpers: IntegrationTestHelpers,
    join_type: SqlJoinType,
    comparison: SqlComparison,
    is_left_filtered: bool,
    select_count: int,
) -> None:
    """Both tables have a `user_id`, so the filter can't use the name alone after the join."""
    is_user = _is_user(
        SqlColumnReferenceExpression.create(
            SqlColumnReference("a" if is_left_filtered else "b", "user_id"), should_render_table_alias=False
        )
    )
    filters = {"listing_filter" if is_left_filtered else "view_filter": is_user}
    sql = _check_reduced_rows(
        it_helpers, _hosts_and_viewers(it_helpers, join_type=join_type, comparison=comparison, **filters)
    )
    if sql.count("SELECT") != select_count:
        pytest.fail(f"Expected {select_count} SELECTs in:\n{sql}")


def test_filter_with_alias_stays_inside(it_helpers: IntegrationTestHelpers) -> None:
    """A column alias has no table, and after the join, two tables have a column with that name."""
    is_user = _is_user(SqlColumnAliasReferenceExpression.create("user_id"))
    sql = _check_reduced_rows(it_helpers, _hosts_and_viewers(it_helpers, listing_filter=is_user))
    if sql.count("SELECT") != 2:
        pytest.fail(f"Expected 2 SELECTs in:\n{sql}")


def test_same_filter_is_written_once(it_helpers: IntegrationTestHelpers) -> None:
    """A step that reads a join has the same filter as a source of the join."""
    viewers = _hosts_and_viewers(it_helpers, view_filter=_is_user(_column("b", "user_id")))
    node = SqlSelectStatementNode.create(
        description="Viewers",
        select_columns=(SqlSelectColumn(_column("viewers", "viewer"), "viewer"),),
        from_source=viewers,
        from_source_alias="viewers",
        where=_is_user(_column("viewers", "viewer")),
    )
    sql = _check_reduced_rows(it_helpers, node)
    if sql.count("u0004114") != 1:
        pytest.fail(f"Expected one filter in:\n{sql}")


@pytest.mark.parametrize("is_in_filter", (True, False))
def test_random_value_stays_inside(it_helpers: IntegrationTestHelpers, is_in_filter: bool) -> None:
    """A listing has one ID, and not one for each view of it."""
    if is_in_filter and it_helpers.sql_client.sql_engine_type is SqlEngine.REDSHIFT:
        pytest.skip("The ID on Redshift is the row number, which `WHERE` can't have")
    random_id = SqlGenerateUuidExpression.create()
    # This filter keeps all rows, so that the result doesn't depend on the values.
    has_id = SqlComparisonExpression.create(
        random_id, SqlComparison.GREATER_THAN, SqlStringLiteralExpression.create("00000000-0000-0000-0000-000000000000")
    )
    node = (
        _hosts_and_viewers(it_helpers, listing_filter=has_id)
        if is_in_filter
        else _hosts_and_viewers(it_helpers, listing_id=random_id)
    )
    sql = _check_reduced_rows(it_helpers, node)
    if sql.count("SELECT") != 2:
        pytest.fail(f"Expected 2 SELECTs in:\n{sql}")


def test_row_ids(it_helpers: IntegrationTestHelpers) -> None:
    """Each listing has its own ID, and keeps it in each row that the listing is joined to."""
    random_id = it_helpers.sql_client.sql_plan_renderer.expr_renderer.render_sql_expr(
        SqlGenerateUuidExpression.create()
    )
    schema = it_helpers.source_schema
    result = it_helpers.sql_client.query(
        f"""
        SELECT COUNT(DISTINCT listing_id) AS listings, COUNT(DISTINCT row_id) AS ids, COUNT(*) AS pairs
        FROM (
          SELECT DISTINCT listings.listing_id, listings.row_id
          FROM (SELECT listing_id, {random_id.sql} AS row_id FROM {schema}.dim_listings_latest) listings
          JOIN {schema}.fct_views views ON listings.listing_id = views.listing_id
        ) ids_of_listings
        """
    )
    # Three listings have views.
    assert result.rows == ((3, 3, 3),)


def test_filter_with_typed_name_stays_inside(it_helpers: IntegrationTestHelpers) -> None:
    """A name that a user typed has no table, and after the join, two tables have a column with that name."""
    month = "{{ TimeDimension('metric_time', 'month') }}"
    results = []
    for level in (SqlOptimizationLevel.O0, SqlOptimizationLevel.O5):
        request = EhatQueryRequest.create(
            metric_names=("bookings_growth_2_weeks",),
            group_by_names=("metric_time__month", "listing"),
            where_constraints=(f"metric_time__month >= '2020-01-01' OR NOT {month} > '2019-12-01'",),
            sql_optimization_level=level,
        )
        table = it_helpers.ehat_engine.query(request).result_df
        if table is None or not table.rows:
            pytest.fail("No rows")
        results.append(sorted(table.rows, key=str))
    if results[0] != results[1]:
        pytest.fail(f"Expected {results[0]}, got {results[1]}")


def test_filter_on_aggregate_stays_outside(it_helpers: IntegrationTestHelpers) -> None:
    """`WHERE` can't have an aggregate."""
    total = SqlAggregateFunctionExpression.create(SqlFunction.SUM, (_column("t", "booking_value"),))
    node = SqlSelectStatementNode.create(
        description="Filter",
        select_columns=(SqlSelectColumn(_column("src", "total"), "total"),),
        from_source=_source(it_helpers, "fct_bookings", total=total),
        from_source_alias="src",
        where=SqlComparisonExpression.create(
            _column("src", "total"), SqlComparison.GREATER_THAN, SqlIntegerExpression.create(1)
        ),
    )
    _check_reduced_rows(it_helpers, node)


def test_text_used_twice_is_evaluated_once(it_helpers: IntegrationTestHelpers) -> None:
    """Text from a model can be random, so both columns have to come from the same evaluation."""
    engines_with_rand = (SqlEngine.BIGQUERY, SqlEngine.CLICKHOUSE)
    random_function = "rand()" if it_helpers.sql_client.sql_engine_type in engines_with_rand else "RANDOM()"
    random = SqlStringExpression.create(random_function, used_columns=(), is_row_level=True)
    node = SqlSelectStatementNode.create(
        description="Use twice",
        select_columns=(
            SqlSelectColumn(_column("src", "r"), "a"),
            SqlSelectColumn(_column("src", "r"), "b"),
        ),
        from_source=_source(it_helpers, "fct_bookings", r=random),
        from_source_alias="src",
    )
    sql = it_helpers.sql_client.sql_plan_renderer.render_sql_plan(
        SqlPlan(SqlRewritingSubQueryReducer().optimize(node))
    ).sql
    rows = it_helpers.sql_client.query(sql).rows
    if not rows or any(row[0] != row[1] for row in rows):
        pytest.fail(f"Got different values {rows} from:\n{sql}")


def test_text_with_aggregate_stays_inside(it_helpers: IntegrationTestHelpers) -> None:
    """`SUM(src.c)` can't become `SUM(COUNT(*))`."""
    count = SqlStringExpression.create("COUNT(*)", used_columns=())
    node = SqlSelectStatementNode.create(
        description="Sum of a count",
        select_columns=(
            SqlSelectColumn(SqlAggregateFunctionExpression.create(SqlFunction.SUM, (_column("src", "c"),)), "total"),
        ),
        from_source=_source(it_helpers, "fct_bookings", c=count),
        from_source_alias="src",
    )
    _check_reduced_rows(it_helpers, node)


def test_bind_parameters_of_moved_text_are_kept(it_helpers: IntegrationTestHelpers) -> None:
    """Text that is moved into another text brings its bind parameters."""
    inner = SqlStringExpression.create(":p1", SqlBindParameterSet.create_from_dict({"p1": 1}))
    outer = SqlStringExpression.create(
        "x = :p2",
        SqlBindParameterSet.create_from_dict({"p2": 2}),
        text_around_columns=("", " = :p2"),
        columns=(inner,),
    )
    rendered = it_helpers.sql_client.sql_plan_renderer.expr_renderer.render_sql_expr(outer)
    names = [item.key for item in rendered.bind_parameter_set.param_items]
    if sorted(names) != ["p1", "p2"]:
        pytest.fail(f"Expected p1 and p2, got {names} for {rendered.sql}")
