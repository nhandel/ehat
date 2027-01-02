test_name: test_simple_metric_constraint_with_single_expr_and_alias
test_filename: test_alias_rendering.py
sql_engine: Redshift
---
-- Read Elements From Semantic Model 'bookings_source'
SELECT
  DATE_TRUNC('day', ds) AS metric_time__day
  , SUM(1) * 2 AS double_counted_delayed_bookings
FROM ***************************.fct_bookings
WHERE NOT is_instant
GROUP BY DATE_TRUNC('day', ds)
