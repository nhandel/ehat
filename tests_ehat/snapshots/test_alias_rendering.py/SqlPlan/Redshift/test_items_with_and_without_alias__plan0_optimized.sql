test_name: test_items_with_and_without_alias
test_filename: test_alias_rendering.py
docstring:
  Tests querying the same query item with and without an alias.
sql_engine: Redshift
---
-- Read Elements From Semantic Model 'bookings_source'
SELECT
  is_instant AS aliased_is_instant
  , is_instant AS booking__is_instant
  , SUM(1) AS bookings
FROM ***************************.fct_bookings
GROUP BY is_instant
ORDER BY bookings, aliased_is_instant
