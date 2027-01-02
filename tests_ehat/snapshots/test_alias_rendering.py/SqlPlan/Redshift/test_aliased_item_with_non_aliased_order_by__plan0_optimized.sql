test_name: test_aliased_item_with_non_aliased_order_by
test_filename: test_alias_rendering.py
docstring:
  Tests querying an item with an alias, but not specifying the alias in the order-by.
sql_engine: Redshift
---
-- Read Elements From Semantic Model 'bookings_source'
SELECT
  is_instant AS aliased_is_instant
  , SUM(1) AS bookings
FROM ***************************.fct_bookings
GROUP BY is_instant
ORDER BY aliased_is_instant
