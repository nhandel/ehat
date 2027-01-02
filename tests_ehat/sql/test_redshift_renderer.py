from __future__ import annotations

import logging

import pytest
from ehat_semantics.sql.sql_exprs import (
    SqlAddTimeExpression,
    SqlAggregateFunctionExpression,
    SqlColumnReference,
    SqlColumnReferenceExpression,
    SqlExpressionNode,
    SqlFunction,
    SqlGenerateUuidExpression,
    SqlIntegerExpression,
    SqlSubtractTimeIntervalExpression,
    SqlWindowFunction,
    SqlWindowFunctionExpression,
)

from ehat.sql.render.redshift import RedshiftSqlExpressionRenderer
from ehat_semantic_interfaces.type_enums import TimeGranularity

logger = logging.getLogger(__name__)

_DS = SqlColumnReferenceExpression.create(SqlColumnReference(table_alias="a", column_name="ds"))
_TRIPS = SqlColumnReferenceExpression.create(SqlColumnReference(table_alias="a", column_name="trips"))


@pytest.mark.parametrize(
    "expr, expected_sql",
    [
        # `DATEADD(year, -1, '2020-02-29')` is March 1 in Redshift. With months, it's February 28, as in other engines.
        pytest.param(
            SqlSubtractTimeIntervalExpression.create(arg=_DS, count=2, granularity=TimeGranularity.YEAR),
            "DATEADD(month, -24, a.ds)",
            id="subtract_years",
        ),
        pytest.param(
            SqlAddTimeExpression.create(
                arg=_DS, count_expr=SqlIntegerExpression.create(1), granularity=TimeGranularity.YEAR
            ),
            "DATEADD(month, (1 * 12), a.ds)",
            id="add_year",
        ),
        pytest.param(
            SqlSubtractTimeIntervalExpression.create(arg=_DS, count=2, granularity=TimeGranularity.DAY),
            "DATEADD(day, -2, a.ds)",
            id="subtract_days",
        ),
        # A copy of a table on another node would have other values for `RANDOM()`.
        pytest.param(SqlGenerateUuidExpression.create(), "ROW_NUMBER() OVER ()", id="row_id"),
        # `AVG()` of the whole numbers 1 and 2 is 1.
        pytest.param(
            SqlAggregateFunctionExpression.create(SqlFunction.AVERAGE, [_TRIPS]),
            "AVG(CAST(a.trips AS DOUBLE PRECISION))",
            id="average",
        ),
        pytest.param(
            SqlWindowFunctionExpression.create(SqlWindowFunction.AVERAGE, [_TRIPS], partition_by_args=[_DS]),
            "AVG(CAST(a.trips AS DOUBLE PRECISION)) OVER (PARTITION BY a.ds)",
            id="average_over_window",
        ),
        pytest.param(SqlAggregateFunctionExpression.create(SqlFunction.SUM, [_TRIPS]), "SUM(a.trips)", id="sum"),
    ],
)
def test_expressions(expr: SqlExpressionNode, expected_sql: str) -> None:
    """These functions act differently in Redshift than in other engines."""
    sql = RedshiftSqlExpressionRenderer().render_sql_expr(expr).sql
    if sql != expected_sql:
        pytest.fail(f"Expected {expected_sql}, got {sql}")
