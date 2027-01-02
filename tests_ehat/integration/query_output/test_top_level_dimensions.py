"""Tests dimensions of an order that are calculated from its other dimensions, such as `order_kind`.

    order  status  tags               amount  ordered_at  order_kind  tag_count_group
    1      open    gift, gift, blue   10      January 1   gift        3+
    2      open    gift               20      January 2   gift        1-2
    3      closed  sale, red          40      January 2   closed      1-2
    4      NULL    none               80      January 3   NULL        0
    5      closed  a tag without name 160     January 3   closed      1-2

Items 1 and 2 are from order 1, and item 3 is from order 4. Item 4 has no order, and item 5 has one that isn't in the orders.
"""

from __future__ import annotations

import logging
import textwrap
from collections.abc import Iterator, Sequence

import pytest

from ehat.engine.ehat_engine import EhatEngine
from tests_ehat.integration.conftest import IntegrationTestHelpers
from tests_ehat.integration.query_output.test_exists_filters import _check_rows, _create_engine, _Row

logger = logging.getLogger(__name__)

pytestmark = pytest.mark.duckdb_only

_TABLES = {
    "tl_orders": """(VALUES
        (1, 'c1', 'open', 10, TIMESTAMP '2020-01-01'),
        (2, 'c1', 'open', 20, TIMESTAMP '2020-01-02'),
        (3, 'c2', 'closed', 40, TIMESTAMP '2020-01-02'),
        (4, 'c2', NULL, 80, TIMESTAMP '2020-01-03'),
        (5, 'c3', 'closed', 160, TIMESTAMP '2020-01-03')
    ) AS t (order_id, customer_id, status, amount, ordered_at)""",
    "tl_order_tags": """(VALUES
        (1, 1, 'gift'), (2, 1, 'gift'), (3, 1, 'blue'), (4, 2, 'gift'), (5, 3, 'sale'), (6, 3, 'red'), (7, 5, NULL),
        (8, NULL, 'gift')
    ) AS t (tag_id, order_id, tag_name)""",
    "tl_order_details": """(VALUES
        (11, 1, 'low'), (12, 2, 'high'), (13, 3, 'low'), (14, 4, 'high')
    ) AS t (detail_id, order_id, priority)""",
    "tl_items": """(VALUES
        (1, 1, 'packed', 5, TIMESTAMP '2020-01-01'),
        (2, 1, 'sent', 7, TIMESTAMP '2020-01-02'),
        (3, 4, 'sent', 11, TIMESTAMP '2020-01-02'),
        (4, NULL, 'packed', 13, TIMESTAMP '2020-01-03'),
        (5, 99, 'packed', 17, TIMESTAMP '2020-01-03')
    ) AS t (item_id, order_id, status, quantity, sold_at)""",
    "tl_returns": """(VALUES (1, 1), (2, 2), (3, 3), (4, 4), (5, NULL)) AS t (return_id, item_id)""",
    "tl_customers": """(VALUES
        ('c1', 'east', 1), ('c2', 'west', 3), ('c3', 'west', 5), ('c4', 'west', NULL)
    ) AS t (customer_id, region, first_order_id)""",
}

_MANIFEST_YAML = """
project_configuration:
  time_spines:
    - node_relation: {alias: mf_time_spine, schema_name: $schema}
      primary_column: {name: ds, time_granularity: day}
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
  dimensions:
    - {name: ordered_at, type: time, type_params: {time_granularity: day}}
    - {name: status, type: categorical}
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
  name: items
  node_relation: {schema_name: $schema, alias: tl_items}
  defaults: {agg_time_dimension: sold_at}
  entities:
    - {name: item, type: primary, expr: item_id}
    - {name: order, type: foreign, expr: order_id}
  measures:
    - {name: quantity, agg: sum, create_metric: true}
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
    - {name: item, type: foreign, expr: item_id}
  measures:
    - {name: returns, expr: "1", agg: sum, create_metric: true}
  dimensions:
    - {name: returned_at, type: time, expr: "TIMESTAMP '2020-01-04'", type_params: {time_granularity: day}}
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
"""


@pytest.fixture
def engine(it_helpers: IntegrationTestHelpers) -> Iterator[EhatEngine]:
    """An engine for the tables in the description of this file."""
    schema = it_helpers.source_schema
    for name, rows in _TABLES.items():
        it_helpers.sql_client.execute(f"DROP TABLE IF EXISTS {schema}.{name}")
        it_helpers.sql_client.execute(f"CREATE TABLE {schema}.{name} AS SELECT * FROM {textwrap.dedent(rows)}")
    yield _create_engine(it_helpers, _MANIFEST_YAML)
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
        (
            ("revenue", "quantity"),
            ("order__order_kind",),
            (),
            (("gift", 30, 12), ("closed", 200, None), (None, 80, 41)),
        ),
        (("revenue",), (), ("{{ Dimension('order__order_kind') }} = 'gift'",), ((30,),)),
        (("quantity",), (), ("{{ Dimension('order__tag_count_group') }} = '0'",), ((28,),)),
        (("revenue",), (), ("{{ Dimension('order__is_open') }}",), ((110,),)),
        # Without a metric.
        ((), ("order__order_kind",), (), (("gift",), ("closed",), (None,))),
        ((), ("order__is_open",), (), ((True,), (False,))),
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
