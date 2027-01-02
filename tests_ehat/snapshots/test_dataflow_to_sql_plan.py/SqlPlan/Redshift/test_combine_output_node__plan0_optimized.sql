test_name: test_combine_output_node
test_filename: test_dataflow_to_sql_plan.py
docstring:
  Tests combining AggregateSimpleMetricInputsNode.
sql_engine: Redshift
---
WITH bookings_by_is_instant AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    is_instant
    , SUM(1) AS __bookings
  FROM ***************************.fct_bookings
  GROUP BY is_instant
)

, fct_bookings_by_is_instant AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    is_instant
    , SUM(CASE WHEN is_instant THEN 1 ELSE 0 END) AS __instant_bookings
    , COUNT(DISTINCT guest_id) AS __bookers
  FROM ***************************.fct_bookings
  GROUP BY is_instant
)

SELECT
  is_instant
  , MAX(bookings_by_is_instant.__bookings) AS __bookings
  , COALESCE(MAX(fct_bookings_by_is_instant.__instant_bookings), 1) AS __instant_bookings
  , COALESCE(MAX(fct_bookings_by_is_instant.__bookers), 1) AS __bookers
FROM bookings_by_is_instant
FULL OUTER JOIN fct_bookings_by_is_instant
  USING (is_instant)
GROUP BY is_instant
