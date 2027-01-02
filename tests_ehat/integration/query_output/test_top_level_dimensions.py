"""Tests dimensions of an order that are calculated from its other dimensions, such as `order_kind`.

    order  status  tags               amount  ordered_at  order_kind  tag_count_group
    1      open    gift, gift, blue   10      January 1   gift        3+
    2      open    gift               20      January 2   gift        1-2
    3      closed  sale, red          40      January 2   closed      1-2
    4      NULL    none               80      January 3   NULL        0
    5      closed  a tag without name 160     January 3   closed      1-2

The orders also have `written_kind`, a normal dimension with the values of `order_kind` in this table. A query has to return the
same rows with either of them. It's the same for `written_is_open` and `is_open`, which needs no joins for an order.

Items 1 and 2 are from order 1, and item 3 is from order 4. Item 4 has no order, and item 5 has one that isn't in the orders.
"""

from __future__ import annotations

import logging
import textwrap
from collections.abc import Iterator, Sequence

import pytest
from ehat_semantics.errors.error_classes import InvalidQueryException, UnableToSatisfyQueryError
from ehat_semantics.specs.query_param_implementations import DimensionOrEntityParameter

from ehat.engine.ehat_engine import EhatEngine, EhatQueryRequest
from ehat.sql.optimizer.optimization_levels import SqlOptimizationLevel
from tests_ehat.integration.conftest import IntegrationTestHelpers
from tests_ehat.integration.query_output.test_exists_filters import _DAY_1, _DAY_2, _check_rows, _create_engine, _Row

logger = logging.getLogger(__name__)

pytestmark = pytest.mark.duckdb_only

_TABLES = {
    "tl_orders": """(VALUES
        (1, 'c1', 'open', 10, TIMESTAMP '2020-01-01', 'gift', true),
        (2, 'c1', 'open', 20, TIMESTAMP '2020-01-02', 'gift', true),
        (3, 'c2', 'closed', 40, TIMESTAMP '2020-01-02', 'closed', false),
        (4, 'c2', NULL, 80, TIMESTAMP '2020-01-03', NULL, true),
        (5, 'c3', 'closed', 160, TIMESTAMP '2020-01-03', 'closed', false)
    ) AS t (order_id, customer_id, status, amount, ordered_at, written_kind, written_is_open)""",
    "tl_order_tags": """(VALUES
        (1, 1, 'gift'), (2, 1, 'gift'), (3, 1, 'blue'), (4, 2, 'gift'), (5, 3, 'sale'), (6, 3, 'red'), (7, 5, NULL),
        (8, NULL, 'gift')
    ) AS t (tag_id, order_id, tag_name)""",
    "tl_order_details": """(VALUES
        (11, 1, 'low'), (12, 2, 'high'), (13, 3, 'low'), (14, 4, 'high')
    ) AS t (detail_id, order_id, priority)""",
    # The level of order 1 changes on January 2.
    "tl_order_levels": """(VALUES
        (1, 'basic', TIMESTAMP '2020-01-01', TIMESTAMP '2020-01-02'),
        (1, 'plus', TIMESTAMP '2020-01-02', NULL),
        (4, 'basic', TIMESTAMP '2020-01-01', NULL)
    ) AS t (order_id, level, valid_from, valid_to)""",
    "tl_items": """(VALUES
        (1, 1, 'packed', 5, TIMESTAMP '2020-01-01'),
        (2, 1, 'sent', 7, TIMESTAMP '2020-01-02'),
        (3, 4, 'sent', 11, TIMESTAMP '2020-01-02'),
        (4, NULL, 'packed', 13, TIMESTAMP '2020-01-03'),
        (5, 99, 'packed', 17, TIMESTAMP '2020-01-03')
    ) AS t (item_id, order_id, status, quantity, sold_at)""",
    # Each item was exchanged for one from order 2, which isn't the order that the item is from.
    "tl_returns": """(VALUES
        (1, 1, 2), (2, 2, 2), (3, 3, 2), (4, 4, 2), (5, NULL, 2)
    ) AS t (return_id, item_id, new_order_id)""",
    "tl_refunds": """(VALUES (1, 1), (2, 3)) AS t (refund_id, return_id)""",
    # The account of a shipment can be from another customer than the order.
    "tl_shipments": """(VALUES (1, 1, 'a2'), (2, 3, 'a1'), (3, 1, 'a2')) AS t (shipment_id, order_id, account_id)""",
    "tl_accounts": """(VALUES ('a1', 'c1'), ('a2', 'c2')) AS t (account_id, customer_id)""",
    "tl_customers": """(VALUES
        ('c1', 'east', 1), ('c2', 'west', 3), ('c3', 'west', 5), ('c4', 'west', NULL)
    ) AS t (customer_id, region, first_order_id)""",
}

_MANIFEST_YAML = """
project_configuration:
  time_spines:
    - node_relation: {alias: mf_time_spine, schema_name: $schema}
      primary_column: {name: ds, time_granularity: day}
      custom_granularities: [{name: alien_day}]
---
semantic_model:
  name: orders
  node_relation: {schema_name: $schema, alias: tl_orders}
  defaults: {agg_time_dimension: ordered_at}
  entities:
    - {name: order, type: primary, expr: order_id}
    - {name: customer, type: foreign, expr: customer_id}
  measures:
    - {name: orders, expr: "1", agg: sum, create_metric: true}
    - {name: revenue, expr: amount, agg: sum, create_metric: true}
    - {name: buyers, expr: customer_id, agg: count_distinct, create_metric: true}
    - {name: last_revenue, expr: amount, agg: sum, non_additive_dimension: {name: ordered_at, window_choice: max}, create_metric: true}
  dimensions:
    - {name: ordered_at, type: time, type_params: {time_granularity: day}}
    - {name: status, type: categorical}
    - {name: written_kind, type: categorical}
    - {name: written_is_open, type: categorical}
    - {name: number_of_orders, type: categorical, aggregation: {per: customer, agg: count}}
---
semantic_model:
  name: order_tags
  node_relation: {schema_name: $schema, alias: tl_order_tags}
  entities:
    - {name: tag, type: primary, expr: tag_id}
    - {name: order, type: foreign, expr: order_id}
  dimensions:
    - {name: is_gift, type: categorical, expr: "tag_name = 'gift'", aggregation: {per: order, agg: any}}
    - {name: number_of_tags, type: categorical, aggregation: {per: order, agg: count}}
---
semantic_model:
  name: order_details
  node_relation: {schema_name: $schema, alias: tl_order_details}
  primary_entity: detail
  entities:
    - {name: order, type: unique, expr: order_id}
  dimensions:
    - {name: priority, type: categorical}
---
semantic_model:
  name: order_levels
  node_relation: {schema_name: $schema, alias: tl_order_levels}
  primary_entity: order_level
  entities:
    - {name: order, type: natural, expr: order_id}
  dimensions:
    - {name: level, type: categorical}
    - {name: valid_from, type: time, type_params: {time_granularity: day, validity_params: {is_start: true}}}
    - {name: valid_to, type: time, type_params: {time_granularity: day, validity_params: {is_end: true}}}
---
semantic_model:
  name: items
  node_relation: {schema_name: $schema, alias: tl_items}
  defaults: {agg_time_dimension: sold_at}
  entities:
    - {name: item, type: primary, expr: item_id}
    - {name: order, type: foreign, expr: order_id}
  measures:
    - {name: quantity, agg: sum, create_metric: true}
    - {name: sales, expr: "1", agg: sum, create_metric: true}
  dimensions:
    - {name: sold_at, type: time, type_params: {time_granularity: day}}
    - {name: status, type: categorical}
---
semantic_model:
  name: returns
  node_relation: {schema_name: $schema, alias: tl_returns}
  defaults: {agg_time_dimension: returned_at}
  entities:
    - {name: return, type: primary, expr: return_id}
    - {name: item, type: foreign, expr: item_id, default_path_to: [customer]}
    - {name: order, type: foreign, expr: new_order_id}
  measures:
    - {name: returns, expr: "1", agg: sum, create_metric: true}
  dimensions:
    - {name: returned_at, type: time, expr: "TIMESTAMP '2020-01-04'", type_params: {time_granularity: day}}
---
semantic_model:
  name: refunds
  node_relation: {schema_name: $schema, alias: tl_refunds}
  defaults: {agg_time_dimension: refunded_at}
  entities:
    - {name: refund, type: primary, expr: refund_id}
    - {name: return, type: foreign, expr: return_id}
  measures:
    - {name: refunds, expr: "1", agg: sum, create_metric: true}
  dimensions:
    - {name: refunded_at, type: time, expr: "TIMESTAMP '2020-01-05'", type_params: {time_granularity: day}}
---
semantic_model:
  name: shipments
  node_relation: {schema_name: $schema, alias: tl_shipments}
  defaults: {agg_time_dimension: shipped_at}
  entities:
    - {name: shipment, type: primary, expr: shipment_id}
    - {name: order, type: foreign, expr: order_id, default_path_to: [customer, first_order]}
    - {name: account, type: foreign, expr: account_id}
  measures:
    - {name: shipments, expr: "1", agg: sum, create_metric: true}
  dimensions:
    - {name: shipped_at, type: time, expr: "TIMESTAMP '2020-01-05'", type_params: {time_granularity: day}}
---
semantic_model:
  name: accounts
  node_relation: {schema_name: $schema, alias: tl_accounts}
  entities:
    - {name: account, type: primary, expr: account_id}
    - {name: customer, type: foreign, expr: customer_id}
---
semantic_model:
  name: customers
  node_relation: {schema_name: $schema, alias: tl_customers}
  defaults: {agg_time_dimension: joined_at}
  entities:
    - {name: customer, type: primary, expr: customer_id}
    - {name: order, role: first_order, type: foreign, expr: first_order_id}
  measures:
    - {name: customers, expr: "1", agg: sum, create_metric: true}
  dimensions:
    - {name: joined_at, type: time, expr: "TIMESTAMP '2020-01-01'", type_params: {time_granularity: day}}
    - {name: region, type: categorical}
---
dimension:
  name: order_kind
  entity: order
  type: categorical
  dimensions: [is_gift, status]
  expr: "CASE WHEN is_gift THEN 'gift' ELSE status END"
---
dimension:
  name: tag_count_group
  entity: order
  type: categorical
  dimensions: [number_of_tags]
  expr: "CASE WHEN number_of_tags = 0 THEN '0' WHEN number_of_tags <= 2 THEN '1-2' ELSE '3+' END"
---
# The inputs are from two semantic models that have a row for each order.
dimension:
  name: urgency
  entity: order
  type: categorical
  dimensions: [priority, status]
  expr: "COALESCE(priority, 'none') || ' ' || COALESCE(status, 'none')"
---
# All inputs are in the orders, so that there is nothing to join.
dimension:
  name: is_open
  entity: order
  type: categorical
  dimensions: [status]
  expr: "COALESCE(status, 'unknown') <> 'closed'"
---
dimension:
  name: level_copy
  entity: order
  type: categorical
  dimensions: [level]
  expr: level
---
dimension:
  name: customer_group
  entity: customer
  type: categorical
  dimensions: [region, number_of_orders]
  expr: "region || CASE WHEN number_of_orders > 1 THEN ' many' ELSE ' one' END"
---
# An item has a dimension with the same name, and its `status` is a different one.
dimension:
  name: order_kind
  entity: item
  type: categorical
  dimensions: [status]
  expr: "'item ' || status"
---
metric:
  name: status
  type: simple
  type_params: {measure: quantity}
---
metric:
  name: quantity_last_2_days
  type: cumulative
  type_params: {measure: quantity, cumulative_type_params: {window: 2 days}}
---
metric:
  name: revenue_last_2_days
  type: cumulative
  type_params: {measure: revenue, cumulative_type_params: {window: 2 days}}
---
metric:
  name: revenue_to_date
  type: cumulative
  type_params: {measure: revenue, cumulative_type_params: {grain_to_date: month}}
---
metric:
  name: revenue_day_before
  type: derived
  type_params: {expr: before, metrics: [{name: revenue, offset_window: 1 day, alias: before}]}
---
metric:
  name: revenue_alien_day_before
  type: derived
  type_params:
    expr: before
    metrics: [{name: revenue_on_every_day, offset_window: 1 alien_day, alias: before}]
---
metric:
  name: revenue_growth
  type: derived
  type_params:
    expr: revenue - COALESCE(before, 0)
    metrics: [{name: revenue}, {name: revenue, offset_window: 1 day, alias: before}]
---
metric:
  name: revenue_on_every_day
  type: simple
  type_params: {measure: {name: revenue, join_to_timespine: true, fill_nulls_with: 0}}
---
metric:
  name: open_revenue
  type: simple
  type_params: {measure: revenue}
  filter: "{{ Dimension('order__is_open') }}"
---
metric:
  name: orders_with_a_sale
  type: conversion
  type_params:
    conversion_type_params: {base_measure: orders, conversion_measure: sales, entity: order, calculation: conversions}
"""

# The same metrics, once for each of the names of the kind of an order.
_METRICS_WITH_FILTER_YAML = """
---
metric:
  name: gift_revenue_$name
  type: simple
  type_params: {measure: revenue}
  filter: "{{ Dimension('order__$name') }} = 'gift'"
---
metric:
  name: gift_revenue_last_2_days_$name
  type: cumulative
  type_params: {measure: revenue, cumulative_type_params: {window: 2 days}}
  filter: "{{ Dimension('order__$name') }} = 'gift'"
---
metric:
  name: gift_revenue_day_before_$name
  type: derived
  type_params:
    expr: before
    metrics: [{name: revenue, offset_window: 1 day, alias: before, filter: "{{ Dimension('order__$name') }} = 'gift'"}]
---
metric:
  name: gift_share_$name
  type: ratio
  type_params:
    numerator: {name: quantity, alias: gifts, filter: "{{ Dimension('order__$name') }} = 'gift'"}
    denominator: {name: quantity}
---
metric:
  name: gift_orders_with_a_sale_$name
  type: conversion
  type_params:
    conversion_type_params: {base_measure: orders, conversion_measure: sales, entity: order, calculation: conversions}
  filter: "{{ Dimension('order__$name') }} = 'gift'"
---
metric:
  name: gift_sales_of_orders_$name
  type: conversion
  type_params:
    conversion_type_params:
      base_measure: orders
      conversion_measure: {name: sales, filter: "{{ Dimension('order__$name') }} = 'gift'"}
      entity: order
      calculation: conversions
---
metric:
  name: gift_revenue_on_every_day_$name
  type: simple
  type_params: {measure: {name: revenue, join_to_timespine: true}}
  filter: "{{ Dimension('order__$name') }} = 'gift'"
"""


@pytest.fixture
def engine(it_helpers: IntegrationTestHelpers) -> Iterator[EhatEngine]:
    """An engine for the tables in the description of this file."""
    schema = it_helpers.source_schema
    for name, rows in _TABLES.items():
        it_helpers.sql_client.execute(f"DROP TABLE IF EXISTS {schema}.{name}")
        it_helpers.sql_client.execute(f"CREATE TABLE {schema}.{name} AS SELECT * FROM {textwrap.dedent(rows)}")
    # The SQL for PostgreSQL uses this function, and DuckDB doesn't have it.
    it_helpers.sql_client.execute("CREATE OR REPLACE MACRO make_interval(days := 0) AS to_days(CAST(days AS INTEGER))")
    yield _create_engine(
        it_helpers,
        _MANIFEST_YAML
        + "".join(_METRICS_WITH_FILTER_YAML.replace("$name", name) for name in ("order_kind", "written_kind")),
    )
    it_helpers.sql_client.execute("DROP MACRO make_interval")
    for name in _TABLES:
        it_helpers.sql_client.execute(f"DROP TABLE {schema}.{name}")


@pytest.mark.parametrize(
    "metric_names, group_by_names, where, expected_rows",
    (
        (("revenue",), ("order__order_kind",), (), (("gift", 30), ("closed", 200), (None, 80))),
        (("revenue",), ("order__tag_count_group",), (), (("3+", 10), ("1-2", 220), ("0", 80))),
        (("revenue",), ("order__is_open",), (), ((True, 110), (False, 200))),
        # The order of item 5 has no tags that we know of, so that's 0. Item 4 has no order.
        (("quantity",), ("order__order_kind",), (), (("gift", 12), (None, 41))),
        (("quantity",), ("order__tag_count_group",), (), (("3+", 12), ("0", 28), (None, 13))),
        (("returns",), ("item__order__order_kind",), (), (("gift", 2), (None, 3))),
        (("returns",), ("item__order__tag_count_group",), (), (("3+", 2), ("0", 1), (None, 2))),
        (("customers",), ("first_order__order_kind",), (), (("gift", 1), ("closed", 2), (None, 1))),
        (
            ("revenue",),
            ("order__urgency",),
            (),
            (("low open", 10), ("high open", 20), ("low closed", 40), ("high none", 80), ("none closed", 160)),
        ),
        # The dates of the orders change after the dimension is calculated, and before the orders are added up.
        (
            ("revenue_day_before",),
            ("metric_time__month", "order__urgency"),
            (),
            (
                (_DAY_1, "low open", 10),
                (_DAY_1, "high open", 20),
                (_DAY_1, "low closed", 40),
                (_DAY_1, "high none", 80),
                (_DAY_1, "none closed", 160),
            ),
        ),
        (
            ("revenue", "quantity"),
            ("order__order_kind",),
            (),
            (("gift", 30, 12), ("closed", 200, None), (None, 80, 41)),
        ),
        (("revenue",), (), ("{{ Dimension('order__order_kind') }} = 'gift'",), ((30,),)),
        (("quantity",), (), ("{{ Dimension('order__tag_count_group') }} = '0'",), ((28,),)),
        (("revenue",), (), ("{{ Dimension('order__is_open') }}",), ((110,),)),
        # Every name in the `expr` is also the name of something else in the same rows.
        (
            ("status", "quantity"),
            ("order__order_kind", "item__order_kind", "item__status", "order__status"),
            (),
            (
                ("gift", "item packed", "packed", "open", 5, 5),
                ("gift", "item sent", "sent", "open", 7, 7),
                (None, "item sent", "sent", None, 11, 11),
                (None, "item packed", "packed", None, 30, 30),
            ),
        ),
        # The order itself and the first order of its customer. Customer c3's first order is their only one.
        (
            ("revenue",),
            ("order", "order__order_kind", "customer__first_order__order_kind"),
            (),
            (
                (1, "gift", "gift", 10),
                (2, "gift", "gift", 20),
                (3, "closed", "closed", 40),
                (4, None, "closed", 80),
                (5, "closed", "closed", 160),
            ),
        ),
        # Each metric has its own path to the customer. For shipments, the default is the one through the order.
        (
            ("revenue", "shipments"),
            ("customer__customer_group",),
            (),
            (("east many", 30, 2), ("west many", 120, 1), ("west one", 160, None)),
        ),
        (("shipments",), ("account__customer__customer_group",), (), (("west many", 2), ("east many", 1))),
        (
            ("shipments",),
            ("customer__customer_group", "account__customer__customer_group"),
            ("{{ Dimension('customer__customer_group') }} <> {{ Dimension('account__customer__customer_group') }}",),
            (("east many", "west many", 2), ("west many", "east many", 1)),
        ),
        # Two dimensions with the same input, and that input as well.
        (
            ("revenue",),
            ("order__order_kind", "order__is_open", "order__status"),
            (),
            (("gift", True, "open", 30), ("closed", False, "closed", 200), (None, True, None, 80)),
        ),
        # One of them only in the filter.
        (
            ("revenue",),
            ("order__order_kind",),
            ("{{ Dimension('order__tag_count_group') }} = '1-2' OR {{ Dimension('order__status') }} IS NULL",),
            (("gift", 20), ("closed", 200), (None, 80)),
        ),
        # Without a metric.
        ((), ("order__order_kind",), (), (("gift",), ("closed",), (None,))),
        ((), ("order__is_open",), (), ((True,), (False,))),
        # The orders are also the ones to list for a role.
        ((), ("first_order__tag_count_group",), (), (("3+",), ("1-2",), ("0",))),
        ((), ("order", "order__tag_count_group"), (), ((1, "3+"), (2, "1-2"), (3, "1-2"), (4, "0"), (5, "1-2"))),
    ),
)
def test_results(  # noqa: D103
    engine: EhatEngine,
    it_helpers: IntegrationTestHelpers,
    metric_names: Sequence[str],
    group_by_names: Sequence[str],
    where: Sequence[str],
    expected_rows: Sequence[_Row],
) -> None:
    _check_rows(engine, it_helpers.sql_client, metric_names, where, expected_rows, group_by_names=group_by_names)


def test_listed_names(engine: EhatEngine) -> None:
    """The dimension is listed where a query accepts it, which needs all of its inputs."""
    for metric_names, prefix in (
        (["revenue"], "order__"),
        (["quantity"], "order__"),
        (["revenue", "quantity"], "order__"),
        (["returns"], "item__order__"),
        (["customers"], "first_order__"),
        (["refunds"], "return__item__order__"),
    ):
        names = {dimension.dunder_name: dimension for dimension in engine.list_dimensions(metric_names)}
        for dimension_name, input_names in (
            ("order_kind", ("is_gift", "status")),
            ("tag_count_group", ("number_of_tags",)),
            ("level_copy", ("level",)),
        ):
            name = prefix + dimension_name
            has_inputs = all(prefix + input_name in names for input_name in input_names)
            # There can't be as many joins as from a refund to an order.
            if has_inputs is (metric_names == ["refunds"]):
                pytest.fail(f"The inputs of {name} are in {sorted(names)}")
            if (name in names) is not has_inputs:
                pytest.fail(f"Expected {name} to be listed: {has_inputs}. These are listed: {sorted(names)}")
            try:
                engine.explain(EhatQueryRequest.create(metric_names=metric_names, group_by_names=(name,)))
                is_accepted = True
            except InvalidQueryException:
                is_accepted = False
            if is_accepted is not has_inputs:
                pytest.fail(f"The list and the query don't agree about {name}.")

    names_without_metrics = {dimension.dunder_name for dimension in engine.list_dimensions()}
    for name in ("order__order_kind", "first_order__order_kind", "item__order_kind"):
        if name not in names_without_metrics:
            pytest.fail(f"Expected {name} in {sorted(names_without_metrics)}")


def test_name_with_several_paths(it_helpers: IntegrationTestHelpers, engine: EhatEngine) -> None:
    """Without a default, a query needs the full name, as for the inputs."""
    other_engine = _create_engine(it_helpers, _MANIFEST_YAML.replace(", default_path_to: [customer, first_order]", ""))
    query = EhatQueryRequest.create(metric_names=("shipments",), group_by_names=("customer__customer_group",))
    engine.explain(query)
    with pytest.raises(InvalidQueryException) as exception_info:
        other_engine.explain(query)
    for name in ("order__customer__customer_group", "account__customer__customer_group"):
        if name not in str(exception_info.value):
            pytest.fail(f"Expected {name} in: {exception_info.value}")


def test_name_that_two_models_have(it_helpers: IntegrationTestHelpers, engine: EhatEngine) -> None:
    """The dimension isn't available if the joins to its inputs aren't clear, e.g. if two models have the customer of an order."""
    key = "- {name: order, type: unique, expr: order_id}"
    other_engine = _create_engine(
        it_helpers, _MANIFEST_YAML.replace(key, f"{key}\n    - {{name: customer, type: foreign, expr: detail_id}}")
    )
    for name in ("order__customer__region", "order__customer__customer_group"):
        query = EhatQueryRequest.create(metric_names=("quantity",), group_by_names=(name,))
        for tested_engine, is_available in ((engine, True), (other_engine, False)):
            names = {dimension.dunder_name for dimension in tested_engine.list_dimensions(["quantity"])}
            if (name in names) is not is_available:
                pytest.fail(f"Expected {name} to be listed: {is_available}. These are listed: {sorted(names)}")
        engine.explain(query)
        with pytest.raises(InvalidQueryException):
            other_engine.explain(query)


def test_input_that_is_not_available(engine: EhatEngine) -> None:
    """Without a metric, a role only has the dimensions with an `aggregation`, and not the status."""
    for name, is_available in (("is_gift", True), ("status", False), ("order_kind", False), ("tag_count_group", True)):
        query = EhatQueryRequest.create(metric_names=(), group_by_names=(f"first_order__{name}",))
        if is_available:
            engine.explain(query)
        else:
            with pytest.raises(InvalidQueryException):
                engine.explain(query)


def test_order_by(engine: EhatEngine, it_helpers: IntegrationTestHelpers) -> None:
    """The result can be sorted by the dimension, and limited."""
    for is_descending, expected_kinds in ((False, ["closed", "gift"]), (True, ["gift", "closed"])):
        sql = engine.explain(
            EhatQueryRequest.create(
                metric_names=("revenue",),
                group_by_names=("order__order_kind",),
                where_constraints=("{{ Dimension('order__order_kind') }} IS NOT NULL",),
                order_by_names=(f"{'-' if is_descending else ''}order__order_kind",),
                limit=2,
            )
        ).sql_statement.sql
        kinds = [row[0] for row in it_helpers.sql_client.query(sql).rows]
        if kinds != expected_kinds:
            pytest.fail(f"Expected {expected_kinds}, got {kinds} from\n{sql}")


def test_output_with_the_name_of_an_input(engine: EhatEngine, it_helpers: IntegrationTestHelpers) -> None:
    """The query can give the dimension a name that the `expr` also uses."""
    for level in (SqlOptimizationLevel.O0, SqlOptimizationLevel.O5):
        sql = engine.explain(
            EhatQueryRequest.create(
                metric_names=("revenue",),
                group_by=(
                    DimensionOrEntityParameter("order__order_kind", alias="status"),
                    DimensionOrEntityParameter("order__status", alias="is_gift"),
                ),
                where_constraints=("{{ Dimension('order__order_kind') }} = 'gift'",),
                sql_optimization_level=level,
            )
        ).sql_statement.sql
        rows = [tuple(row) for row in it_helpers.sql_client.query(sql).rows]
        if rows != [("gift", "open", 30)]:
            pytest.fail(f"Got {rows} from\n{sql}")


@pytest.mark.parametrize(
    "old_entity, new_entity, message",
    (
        # Orders are only known from other tables, such as the items.
        ("type: primary, expr: order_id", "type: foreign, expr: order_id", "there is none"),
        ("type: unique, expr: order_id", "type: primary, expr: order_id", "`order_details`"),
    ),
)
def test_without_one_list_of_orders(
    it_helpers: IntegrationTestHelpers, engine: EhatEngine, old_entity: str, new_entity: str, message: str
) -> None:
    """A query without a metric can't say which orders it means, and a query with a metric still works."""
    other_engine = _create_engine(
        it_helpers,
        _MANIFEST_YAML.replace(f"{{name: order, {old_entity}}}", f"{{name: order, {new_entity}}}")
        .replace(
            "name: orders\n",
            "name: orders\n  primary_entity: sale\n" if "foreign" in new_entity else "name: orders\n",
            1,
        )
        .replace("  primary_entity: detail\n", "" if "order_details" in message else "  primary_entity: detail\n"),
    )
    with pytest.raises(UnableToSatisfyQueryError) as exception_info:
        other_engine.explain(EhatQueryRequest.create(metric_names=(), group_by_names=("order__tag_count_group",)))
    error_text = str(exception_info.value)
    for text in ("order__tag_count_group", "Add a metric", message):
        if text not in error_text:
            pytest.fail(f"Expected {text} in: {error_text}")
    _check_rows(
        other_engine,
        it_helpers.sql_client,
        ("quantity",),
        (),
        (("3+", 12), ("0", 28), (None, 13)),
        group_by_names=("order__tag_count_group",),
    )


@pytest.mark.parametrize(
    "metric_names, group_by_names, where, message",
    (
        (
            ("revenue",),
            ("customer",),
            ("EXISTS(customer__orders WHERE order_kind = 'gift')",),
            "order_kind can't be used here",
        ),
        (("revenue",), ("customer",), ("EXISTS(order__items WHERE order__order_kind = 'gift')",), "order__order_kind"),
        (("customers",), ("EACH(customer__orders.order_kind)",), (), "has no `order_kind`. The fields for"),
        (("revenue",), ("order__order_kind__day",), (), "order__order_kind"),
    ),
)
def test_unsupported_use(
    engine: EhatEngine,
    metric_names: Sequence[str],
    group_by_names: Sequence[str],
    where: Sequence[str],
    message: str,
) -> None:
    """The error names what isn't possible yet."""
    with pytest.raises(InvalidQueryException) as exception_info:
        engine.explain(
            EhatQueryRequest.create(metric_names=metric_names, group_by_names=group_by_names, where_constraints=where)
        )
    if message not in str(exception_info.value):
        pytest.fail(f"Expected {message} in: {exception_info.value}")


def _get_rows(
    engine: EhatEngine,
    it_helpers: IntegrationTestHelpers,
    metric_names: Sequence[str],
    group_by_names: Sequence[str],
    where: Sequence[str],
) -> Sequence[_Row]:
    sql = engine.explain(
        EhatQueryRequest.create(
            metric_names=metric_names,
            group_by_names=group_by_names,
            where_constraints=where,
            sql_optimization_level=SqlOptimizationLevel.O0,
        )
    ).sql_statement.sql
    return it_helpers.sql_client.query(sql).rows


@pytest.mark.parametrize(
    "metric_name",
    (
        "revenue",
        "buyers",
        "quantity",
        "last_revenue",
        "quantity_last_2_days",
        "revenue_last_2_days",
        "revenue_to_date",
        "revenue_day_before",
        "revenue_alien_day_before",
        "revenue_growth",
        "revenue_on_every_day",
        "orders_with_a_sale",
    ),
)
@pytest.mark.parametrize(
    "names, value, other_values",
    (
        (("order_kind", "written_kind"), "'gift'", "IS NULL"),
        (("is_open", "written_is_open"), "TRUE", "= FALSE"),
    ),
)
@pytest.mark.parametrize(
    "group_by_names, where",
    (
        (("metric_time__day", "order__$kind"), ()),
        (("metric_time__day",), ("{{ Dimension('order__$kind') }} = $value",)),
        (("metric_time__day",), ("{{ Dimension('order__$kind') }} $other_values",)),
        (
            ("metric_time__month", "order__$kind"),
            ("{{ Dimension('order__$kind') }} = $value", "{{ TimeDimension('metric_time', 'day') }} <> '2020-01-03'"),
        ),
        (
            ("metric_time__day",),
            ("{{ Dimension('order__$kind') }} = $value", "{{ TimeDimension('metric_time', 'day') }} > '2020-01-01'"),
        ),
    ),
)
def test_same_as_written_values(
    engine: EhatEngine,
    it_helpers: IntegrationTestHelpers,
    metric_name: str,
    names: Sequence[str],
    value: str,
    other_values: str,
    group_by_names: Sequence[str],
    where: Sequence[str],
) -> None:
    """Every kind of metric gives the same rows as with a normal dimension that has the values in a column."""
    if "is_open" in names and metric_name.startswith("quantity"):
        pytest.skip("Item 5 has an order that isn't in the orders. It's open, as its status isn't known.")
    (calculated_names, filters), (written_names, written_filters) = (
        (
            tuple(group_by_name.replace("$kind", name) for group_by_name in group_by_names),
            tuple(
                filter_sql.replace("$kind", name).replace("$value", value).replace("$other_values", other_values)
                for filter_sql in where
            ),
        )
        for name in names
    )
    expected_rows = _get_rows(engine, it_helpers, (metric_name,), written_names, written_filters)
    if len(expected_rows) == 0:
        pytest.fail("There is nothing to compare.")
    _check_rows(engine, it_helpers.sql_client, (metric_name,), filters, expected_rows, group_by_names=calculated_names)


@pytest.mark.parametrize(
    "metric_name",
    (
        "gift_revenue",
        "gift_revenue_last_2_days",
        "gift_revenue_day_before",
        "gift_share",
        "gift_orders_with_a_sale",
        "gift_sales_of_orders",
        "gift_revenue_on_every_day",
    ),
)
@pytest.mark.parametrize("group_by_names", ((), ("metric_time__day",), ("metric_time__day", "order__order_kind")))
def test_filter_of_metric(
    engine: EhatEngine, it_helpers: IntegrationTestHelpers, metric_name: str, group_by_names: Sequence[str]
) -> None:
    """The dimension can be in the filter of a metric, which then only applies to that one."""
    metric_names = (f"{metric_name}_order_kind", "revenue")
    written_metric_names = (f"{metric_name}_written_kind", "revenue")
    if ("day_before" in metric_name or "last_2_days" in metric_name) and len(group_by_names) == 0:
        group_by_names = ("metric_time__month",)
    expected_rows = _get_rows(engine, it_helpers, written_metric_names, group_by_names, ())
    if all(row[-2] is None for row in expected_rows) or all(row[-2] == row[-1] for row in expected_rows):
        pytest.fail(f"The filter has no effect that could be compared: {expected_rows}")
    _check_rows(engine, it_helpers.sql_client, metric_names, (), expected_rows, group_by_names=group_by_names)


def test_metrics_with_different_filters(engine: EhatEngine, it_helpers: IntegrationTestHelpers) -> None:
    """Each metric only uses the dimension in its own filter."""
    metric_names = ("gift_revenue_order_kind", "open_revenue", "revenue")
    _check_rows(engine, it_helpers.sql_client, metric_names, (), ((30, 110, 310),))


@pytest.mark.parametrize("metric_name", ("quantity", "quantity_last_2_days"))
def test_input_that_is_valid_for_a_period(
    engine: EhatEngine, it_helpers: IntegrationTestHelpers, metric_name: str
) -> None:
    """Each sale uses the level at the time of the sale, also if the metric adds up several days."""
    group_by_names = ("metric_time__day", "order__level")
    expected_rows = _get_rows(engine, it_helpers, (metric_name,), group_by_names, ())
    if metric_name == "quantity" and (_DAY_2, "plus", 7) not in [tuple(row) for row in expected_rows]:
        pytest.fail(f"The level should have changed: {expected_rows}")
    _check_rows(
        engine,
        it_helpers.sql_client,
        (metric_name,),
        (),
        expected_rows,
        group_by_names=("metric_time__day", "order__level_copy"),
    )
