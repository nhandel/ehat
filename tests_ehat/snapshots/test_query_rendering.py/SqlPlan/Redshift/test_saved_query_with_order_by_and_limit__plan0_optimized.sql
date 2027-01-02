test_name: test_saved_query_with_order_by_and_limit
test_filename: test_query_rendering.py
sql_engine: Redshift
---
WITH fct_bookings_rows AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , listing_id AS listing
    , 1 AS __bookings
  FROM ***************************.fct_bookings
)

, bookings_by_day_and_capacity_latest AS (
  SELECT
    fct_bookings_rows.metric_time__day
    , dim_listings_latest.capacity AS listing__capacity_latest
    , SUM(fct_bookings_rows.__bookings) AS bookings
  FROM fct_bookings_rows
  LEFT OUTER JOIN ***************************.dim_listings_latest
    ON fct_bookings_rows.listing = dim_listings_latest.listing_id
  GROUP BY fct_bookings_rows.metric_time__day, dim_listings_latest.capacity
)

, fct_views_rows AS (
  -- Read Elements From Semantic Model 'views_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , listing_id AS listing
    , 1 AS __views
  FROM ***************************.fct_views
)

, views_by_day_and_capacity_latest AS (
  SELECT
    fct_views_rows.metric_time__day
    , dim_listings_latest.capacity AS listing__capacity_latest
    , SUM(fct_views_rows.__views) AS views
  FROM fct_views_rows
  LEFT OUTER JOIN ***************************.dim_listings_latest
    ON fct_views_rows.listing = dim_listings_latest.listing_id
  GROUP BY fct_views_rows.metric_time__day, dim_listings_latest.capacity
)

SELECT
  metric_time__day
  , listing__capacity_latest
  , MAX(bookings_by_day_and_capacity_latest.bookings) AS bookings
  , MAX(views_by_day_and_capacity_latest.views) AS views
FROM bookings_by_day_and_capacity_latest
FULL OUTER JOIN views_by_day_and_capacity_latest
  USING (listing__capacity_latest, metric_time__day)
GROUP BY metric_time__day, listing__capacity_latest
ORDER BY metric_time__day DESC, listing__capacity_latest, bookings DESC, views
LIMIT 10
