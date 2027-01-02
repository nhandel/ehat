test_name: test_filter_by_metric_name_with_2_measures_from_same_source_node
test_filename: test_name_edge_cases.py
docstring:
  Check a soon-to-be-deprecated use case of filtering by a metric name with 2 metrics from the same source node.
sql_engine: Redshift
---
SELECT
  metric_time__day
  , SUM(homonymous_metric_and_entity) AS homonymous_metric_and_entity
  , SUM(homonymous_metric_and_dimension) AS homonymous_metric_and_dimension
FROM (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , booking_value AS homonymous_metric_and_dimension
    , booking_value AS homonymous_metric_and_entity
  FROM ***************************.fct_bookings
) fct_bookings_rows
WHERE homonymous_metric_and_entity IS NOT NULL
GROUP BY metric_time__day
