test_name: test_query_with_derived_metric_in_where_filter
test_filename: test_metric_filter_rendering.py
docstring:
  Tests a query with a derived metric in the query-level where filter.
sql_engine: Redshift
---
WITH dim_listings_latest_rows AS (
  -- Read Elements From Semantic Model 'listings_latest'
  SELECT
    listing_id AS listing
    , 1 AS __listings
  FROM ***************************.dim_listings_latest
)

, booking_value_by_listing AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    listing_id AS listing
    , SUM(booking_value) AS booking_value
  FROM ***************************.fct_bookings
  GROUP BY listing_id
)

, views_by_listing AS (
  -- Read Elements From Semantic Model 'views_source'
  SELECT
    listing_id AS listing
    , SUM(1) AS views
  FROM ***************************.fct_views
  GROUP BY listing_id
)

, views_times_booking_value_by_listing AS (
  SELECT
    listing
    , MAX(booking_value_by_listing.booking_value) * MAX(views_by_listing.views) AS listing__views_times_booking_value
  FROM booking_value_by_listing
  FULL OUTER JOIN views_by_listing
    USING (listing)
  GROUP BY listing
)

SELECT
  SUM(dim_listings_latest_rows.__listings) AS listings
FROM dim_listings_latest_rows
INNER JOIN views_times_booking_value_by_listing
  ON dim_listings_latest_rows.listing = views_times_booking_value_by_listing.listing
WHERE views_times_booking_value_by_listing.listing__views_times_booking_value > 1
