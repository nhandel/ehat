test_name: test_simple_metric_aggregation_node
test_filename: test_dataflow_to_sql_plan.py
docstring:
  Tests converting a dataflow plan to a SQL query plan where there is a leaf simple-metric input aggregation node.

  Covers SUM, AVERAGE, SUM_BOOLEAN (transformed to SUM upstream), and COUNT_DISTINCT agg types
sql_engine: Redshift
---
-- Read Elements From Semantic Model 'bookings_source'
SELECT
  SUM(1) AS __bookings
  , AVG(CAST(booking_value AS DOUBLE PRECISION)) AS __average_booking_value
  , SUM(CASE WHEN is_instant THEN 1 ELSE 0 END) AS __instant_bookings
  , COUNT(DISTINCT guest_id) AS __bookers
FROM ***************************.fct_bookings
