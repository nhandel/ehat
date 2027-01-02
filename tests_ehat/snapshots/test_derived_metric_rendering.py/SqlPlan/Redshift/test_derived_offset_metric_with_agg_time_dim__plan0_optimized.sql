test_name: test_derived_offset_metric_with_agg_time_dim
test_filename: test_derived_metric_rendering.py
sql_engine: Redshift
---
WITH booking_value_by_day AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS booking__ds__day
    , SUM(booking_value) AS __booking_value
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', ds)
)

, booking_value_by_day_2 AS (
  SELECT
    mf_time_spine.ds AS booking__ds__day
    , booking_value_by_day.__booking_value AS booking_value
  FROM ***************************.mf_time_spine
  INNER JOIN booking_value_by_day
    ON DATEADD(week, -1, mf_time_spine.ds) = booking_value_by_day.booking__ds__day
)

, bookers_by_day AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS booking__ds__day
    , COUNT(DISTINCT guest_id) AS bookers
  FROM ***************************.fct_bookings
  GROUP BY DATE_TRUNC('day', ds)
)

SELECT
  booking__ds__day
  , MAX(booking_value_by_day_2.booking_value) * 0.05 / MAX(bookers_by_day.bookers) AS booking_fees_last_week_per_booker_this_week
FROM booking_value_by_day_2
FULL OUTER JOIN bookers_by_day
  USING (booking__ds__day)
GROUP BY booking__ds__day
