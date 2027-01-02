test_name: test_nested_derived_metric_with_offset_multiple_input_metrics
test_filename: test_derived_metric_rendering.py
sql_engine: Redshift
---
WITH booking_value_by_day AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , SUM(booking_value) AS __booking_value
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', ds)
)

, booking_fees_by_day AS (
  SELECT
    metric_time__day
    , __booking_value * 0.05 AS booking_fees
  FROM booking_value_by_day
)

, booking_fees_start_of_month_by_day AS (
  SELECT
    mf_time_spine.ds AS metric_time__day
    , booking_value_by_day.__booking_value * 0.05 AS booking_fees_start_of_month
  FROM ***************************.mf_time_spine
  INNER JOIN booking_value_by_day
    ON DATE_TRUNC('month', mf_time_spine.ds) = booking_value_by_day.metric_time__day
)

SELECT
  metric_time__day
  , MAX(booking_fees_by_day.booking_fees) - MAX(booking_fees_start_of_month_by_day.booking_fees_start_of_month) AS booking_fees_since_start_of_month
FROM booking_fees_by_day
FULL OUTER JOIN booking_fees_start_of_month_by_day
  USING (metric_time__day)
GROUP BY metric_time__day
