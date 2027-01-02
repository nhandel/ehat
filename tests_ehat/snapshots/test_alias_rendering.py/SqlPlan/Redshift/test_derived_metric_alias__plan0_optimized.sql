test_name: test_derived_metric_alias
test_filename: test_alias_rendering.py
docstring:
  Tests a plan with an aliased metric.
sql_engine: Redshift
---
SELECT
  DATE_TRUNC('day', fct_bookings.ds) AS metric_time__day
  , SUM(fct_bookings.booking_value) * 0.05 AS bookings_alias
FROM ***************************.fct_bookings
INNER JOIN (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    listing_id AS listing
    , SUM(booking_value) * 0.05 AS listing__booking_fees
  FROM ***************************.fct_bookings
  GROUP BY listing_id
) booking_fees_by_listing
  ON fct_bookings.listing_id = booking_fees_by_listing.listing
WHERE booking_fees_by_listing.listing__booking_fees > 2
GROUP BY DATE_TRUNC('day', fct_bookings.ds)
ORDER BY bookings_alias
