test_name: test_compute_metrics_node_with_passthrough
test_filename: test_dataflow_to_sql_plan.py
docstring:
  Tests SQL for a `ComputeMetricsNode` that passes a previously computed metric from input to the output.
sql_engine: Redshift
---
SELECT
  booking_value
  , booking_value * 0.05 AS booking_fees
FROM (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    SUM(booking_value) AS booking_value
  FROM ***************************.fct_bookings
) overall_booking_value
