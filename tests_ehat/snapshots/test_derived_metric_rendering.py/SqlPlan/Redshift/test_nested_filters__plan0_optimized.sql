test_name: test_nested_filters
test_filename: test_derived_metric_rendering.py
docstring:
  Tests derived metric rendering for a nested derived metric with filters on the outer metric spec.
sql_engine: Redshift
---
WITH fct_bookings_rows AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    listing_id AS listing
    , is_instant AS booking__is_instant
    , 1 AS __bookings
    , booking_value AS __average_booking_value
  FROM ***************************.fct_bookings
)

, overall_fct_bookings AS (
  SELECT
    AVG(CAST(fct_bookings_rows.__average_booking_value AS DOUBLE PRECISION)) AS average_booking_value
    , SUM(fct_bookings_rows.__bookings) AS bookings
  FROM fct_bookings_rows
  INNER JOIN ***************************.dim_listings_latest
    ON fct_bookings_rows.listing = dim_listings_latest.listing_id
  WHERE dim_listings_latest.is_lux AND fct_bookings_rows.booking__is_instant
)

, overall_booking_value AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    SUM(booking_value) AS booking_value
  FROM ***************************.fct_bookings
  WHERE is_instant
)

SELECT
  (MAX(overall_fct_bookings.average_booking_value) * MAX(overall_fct_bookings.bookings) / NULLIF(MAX(overall_booking_value.booking_value), 0)) AS instant_lux_booking_value_rate
FROM overall_fct_bookings
CROSS JOIN overall_booking_value
