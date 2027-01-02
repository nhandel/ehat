test_name: test_offset_window_metric_multiple_granularities
test_filename: test_derived_metric_rendering.py
docstring:
  Test a query where an offset window metric is queried with multiple granularities.
sql_engine: Redshift
---
WITH booking_value_by_day_month_and_year AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , DATE_TRUNC('month', ds) AS metric_time__month
    , DATE_TRUNC('year', ds) AS metric_time__year
    , SUM(booking_value) AS __booking_value
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', ds), DATE_TRUNC('month', ds), DATE_TRUNC('year', ds)
)

, booking_value_by_day_month_and_year_2 AS (
  SELECT
    mf_time_spine.ds AS metric_time__day
    , DATE_TRUNC('month', mf_time_spine.ds) AS metric_time__month
    , DATE_TRUNC('year', mf_time_spine.ds) AS metric_time__year
    , booking_value_by_day_month_and_year.__booking_value AS booking_value
  FROM ***************************.mf_time_spine
  INNER JOIN booking_value_by_day_month_and_year
    ON DATEADD(week, -1, mf_time_spine.ds) = booking_value_by_day_month_and_year.metric_time__day
)

, bookers_by_day_month_and_year AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , DATE_TRUNC('month', ds) AS metric_time__month
    , DATE_TRUNC('year', ds) AS metric_time__year
    , COUNT(DISTINCT guest_id) AS bookers
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', ds), DATE_TRUNC('month', ds), DATE_TRUNC('year', ds)
)

SELECT
  metric_time__day
  , metric_time__month
  , metric_time__year
  , MAX(booking_value_by_day_month_and_year_2.booking_value) * 0.05 / MAX(bookers_by_day_month_and_year.bookers) AS booking_fees_last_week_per_booker_this_week
FROM booking_value_by_day_month_and_year_2
FULL OUTER JOIN bookers_by_day_month_and_year
  USING (metric_time__day, metric_time__month, metric_time__year)
GROUP BY metric_time__day, metric_time__month, metric_time__year
