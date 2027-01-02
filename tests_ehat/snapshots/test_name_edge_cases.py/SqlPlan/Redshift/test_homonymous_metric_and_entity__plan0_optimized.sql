test_name: test_homonymous_metric_and_entity
test_filename: test_name_edge_cases.py
docstring:
  Check a soon-to-be-deprecated use case where a manifest contains a metric with the same name as an entity.
sql_engine: Redshift
---
SELECT
  metric_time__day
  , SUM(homonymous_metric_and_entity) AS homonymous_metric_and_entity
FROM (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , booking_value AS homonymous_metric_and_entity
  FROM ***************************.fct_bookings
) fct_bookings_rows
WHERE homonymous_metric_and_entity IS NOT NULL
GROUP BY metric_time__day
