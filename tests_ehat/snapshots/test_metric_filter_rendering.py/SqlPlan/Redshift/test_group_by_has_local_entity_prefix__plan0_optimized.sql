test_name: test_group_by_has_local_entity_prefix
test_filename: test_metric_filter_rendering.py
sql_engine: Redshift
---
WITH dim_listings_latest_rows AS (
  -- Read Elements From Semantic Model 'listings_latest'
  SELECT
    user_id AS "user"
    , 1 AS __listings
  FROM ***************************.dim_listings_latest
)

, average_booking_value_by_user AS (
  SELECT
    dim_listings_latest.user_id AS listing__user
    , AVG(CAST(fct_bookings.booking_value AS DOUBLE PRECISION)) AS listing__user__average_booking_value
  FROM ***************************.fct_bookings
  LEFT OUTER JOIN ***************************.dim_listings_latest
    ON fct_bookings.listing_id = dim_listings_latest.listing_id
  GROUP BY dim_listings_latest.user_id
)

SELECT
  SUM(dim_listings_latest_rows.__listings) AS listings
FROM dim_listings_latest_rows
INNER JOIN average_booking_value_by_user
  ON dim_listings_latest_rows."user" = average_booking_value_by_user.listing__user
WHERE average_booking_value_by_user.listing__user__average_booking_value > 1
