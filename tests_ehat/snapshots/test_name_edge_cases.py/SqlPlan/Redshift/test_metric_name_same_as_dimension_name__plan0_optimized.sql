test_name: test_metric_name_same_as_dimension_name
test_filename: test_name_edge_cases.py
docstring:
  Check a soon-to-be-deprecated use case where a manifest contains a metric with the same name as a dimension.
sql_engine: Redshift
---
SELECT
  booking__homonymous_metric_and_dimension
  , SUM(__homonymous_metric_and_dimension) AS homonymous_metric_and_dimension
FROM (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    'dummy_dimension_value' AS booking__homonymous_metric_and_dimension
    , booking_value AS __homonymous_metric_and_dimension
  FROM ***************************.fct_bookings
) fct_bookings_rows
GROUP BY booking__homonymous_metric_and_dimension
