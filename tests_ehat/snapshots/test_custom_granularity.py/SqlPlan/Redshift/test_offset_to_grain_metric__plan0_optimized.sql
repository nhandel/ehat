test_name: test_offset_to_grain_metric
test_filename: test_custom_granularity.py
docstring:
  Test a nested offset-to-grain metric with metric time at a custom grain.
sql_engine: Redshift
---
WITH fct_bookings_with_mf_time_spine AS (
  SELECT
    DATE_TRUNC('day', fct_bookings.ds) AS metric_time__day
    , fct_bookings.booking_value AS __booking_value
    , mf_time_spine.alien_day AS metric_time__alien_day
  FROM ***************************.fct_bookings
  LEFT OUTER JOIN ***************************.mf_time_spine
    ON DATE_TRUNC('day', fct_bookings.ds) = mf_time_spine.ds
)

, booking_fees_by_alien_day AS (
  SELECT
    metric_time__alien_day
    , SUM(__booking_value) * 0.05 AS booking_fees
  FROM fct_bookings_with_mf_time_spine
  GROUP BY metric_time__alien_day
)

, distinct_alien_day AS (
  SELECT
    alien_day AS metric_time__alien_day
  FROM ***************************.mf_time_spine
  GROUP BY alien_day
)

, booking_value_by_alien_day_and_day AS (
  SELECT
    metric_time__alien_day
    , metric_time__day
    , SUM(__booking_value) AS __booking_value
  FROM fct_bookings_with_mf_time_spine
  GROUP BY metric_time__alien_day, metric_time__day
)

, booking_fees_start_of_month_by_alien_day AS (
  SELECT
    distinct_alien_day.metric_time__alien_day
    , booking_value_by_alien_day_and_day.__booking_value * 0.05 AS booking_fees_start_of_month
  FROM distinct_alien_day
  INNER JOIN booking_value_by_alien_day_and_day
    ON DATE_TRUNC('month', distinct_alien_day.metric_time__alien_day) = booking_value_by_alien_day_and_day.metric_time__alien_day
)

SELECT
  metric_time__alien_day
  , MAX(booking_fees_by_alien_day.booking_fees) - MAX(booking_fees_start_of_month_by_alien_day.booking_fees_start_of_month) AS booking_fees_since_start_of_month
FROM booking_fees_by_alien_day
FULL OUTER JOIN booking_fees_start_of_month_by_alien_day
  USING (metric_time__alien_day)
GROUP BY metric_time__alien_day
