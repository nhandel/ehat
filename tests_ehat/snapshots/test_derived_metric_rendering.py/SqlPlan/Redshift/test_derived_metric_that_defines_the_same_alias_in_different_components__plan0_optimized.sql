test_name: test_derived_metric_that_defines_the_same_alias_in_different_components
test_filename: test_derived_metric_rendering.py
docstring:
  Tests querying a derived metric which give the same alias to its components.
sql_engine: Redshift
---
WITH fct_bookings_by_is_instant AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    is_instant AS booking__is_instant
    , SUM(1) - 10 AS derived_shared_alias_1a
    , SUM(CASE WHEN is_instant THEN 1 ELSE 0 END) + 10 AS derived_shared_alias_2
  FROM ***************************.fct_bookings
  GROUP BY is_instant
)

SELECT
  booking__is_instant
  , MAX(fct_bookings_by_is_instant.derived_shared_alias_1a) AS derived_shared_alias_1a
  , MAX(fct_bookings_by_is_instant_2.derived_shared_alias_2) AS derived_shared_alias_2
FROM fct_bookings_by_is_instant
FULL OUTER JOIN fct_bookings_by_is_instant fct_bookings_by_is_instant_2
  USING (booking__is_instant)
GROUP BY booking__is_instant
LIMIT 1
