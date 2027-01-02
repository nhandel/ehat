test_name: test_order_by_node
test_filename: test_dataflow_to_sql_plan.py
docstring:
  Tests converting a dataflow plan to a SQL query plan where there is a leaf compute metrics node.
sql_engine: Redshift
---
-- Read Elements From Semantic Model 'bookings_source'
SELECT
  DATE_TRUNC('day', ds) AS ds__day
  , is_instant
  , SUM(1) AS bookings
FROM ***************************.fct_bookings
GROUP BY DATE_TRUNC('day', ds), is_instant
ORDER BY ds__day, bookings DESC
