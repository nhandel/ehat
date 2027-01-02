test_name: test_query_with_ratio_metric_in_where_filter
test_filename: test_metric_filter_rendering.py
docstring:
  Tests a query with a ratio metric in the query-level where filter.
sql_engine: Redshift
---
WITH dim_listings_latest_rows AS (
  -- Read Elements From Semantic Model 'listings_latest'
  SELECT
    listing_id AS listing
    , 1 AS __listings
  FROM ***************************.dim_listings_latest
)

, bookings_per_booker_by_listing AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    listing_id AS listing
    , CAST(SUM(1) AS DOUBLE PRECISION) / CAST(NULLIF(COUNT(DISTINCT guest_id), 0) AS DOUBLE PRECISION) AS listing__bookings_per_booker
  FROM ***************************.fct_bookings
  GROUP BY listing_id
)

SELECT
  SUM(dim_listings_latest_rows.__listings) AS listings
FROM dim_listings_latest_rows
INNER JOIN bookings_per_booker_by_listing
  ON dim_listings_latest_rows.listing = bookings_per_booker_by_listing.listing
WHERE bookings_per_booker_by_listing.listing__bookings_per_booker > 1
