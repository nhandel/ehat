test_name: test_cumulative_metric_with_non_adjustable_time_filter
test_filename: test_cumulative_metric_rendering.py
docstring:
  Tests rendering a cumulative metric query with a time filter that cannot be automatically adjusted.

  Not all query inputs with time constraint filters allow us to adjust the time constraint to include the full
  span of input data for a cumulative metric. When we do not have an adjustable time filter we must include all
  input data in order to ensure the cumulative metric is correct.
sql_engine: Redshift
---
-- Join Self Over Time Range
SELECT
  mf_time_spine.ds AS metric_time__day
  , COUNT(DISTINCT fct_bookings.guest_id) AS every_two_days_bookers
FROM ***************************.mf_time_spine
INNER JOIN (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', ds)
) distinct_day
  ON distinct_day.metric_time__day <= mf_time_spine.ds
    AND distinct_day.metric_time__day > DATEADD(day, -2, mf_time_spine.ds)
INNER JOIN ***************************.fct_bookings
  ON distinct_day.metric_time__day = DATE_TRUNC('day', fct_bookings.ds)
WHERE mf_time_spine.ds = '2020-01-03' or mf_time_spine.ds = '2020-01-07'
GROUP BY mf_time_spine.ds
