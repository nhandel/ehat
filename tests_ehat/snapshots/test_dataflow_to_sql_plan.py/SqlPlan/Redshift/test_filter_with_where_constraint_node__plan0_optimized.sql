test_name: test_filter_with_where_constraint_node
test_filename: test_dataflow_to_sql_plan.py
docstring:
  Tests converting a dataflow plan to a SQL query plan where there is a leaf pass filter node.
sql_engine: Redshift
---
SELECT
  bookings AS __bookings
  , is_instant
  , ds__day
FROM (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS ds__day
    , is_instant
    , 1 AS bookings
  FROM ***************************.fct_bookings
) fct_bookings_rows
WHERE (booking__ds__day = '2020-01-01' OR booking__ds__day = '2020-01-02')
  AND booking__is_instant
