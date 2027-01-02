test_name: test_saved_query_with_metric_joins_and_filter
test_filename: test_predicate_pushdown_rendering.py
docstring:
  Tests rendering a query where we join to a time spine and query the filter input.

  This should produce a SQL query that applies the filter outside of the time spine join.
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

, bookings_by_capacity_latest AS (
  SELECT
    dim_listings_latest.capacity AS listing__capacity_latest
    , SUM(fct_bookings_rows.__bookings) AS bookings
  FROM fct_bookings_rows
  INNER JOIN ***************************.dim_listings_latest
    ON fct_bookings_rows.listing = dim_listings_latest.listing_id
  WHERE dim_listings_latest.is_lux
    AND fct_bookings_rows.metric_time__day >= '2020-01-02'
  GROUP BY dim_listings_latest.capacity
)

, fct_views_rows AS (
  -- Read Elements From Semantic Model 'views_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , listing_id AS listing
    , 1 AS __views
  FROM ***************************.fct_views
)

, views_by_capacity_latest AS (
  SELECT
    dim_listings_latest.capacity AS listing__capacity_latest
    , SUM(fct_views_rows.__views) AS views
  FROM fct_views_rows
  INNER JOIN ***************************.dim_listings_latest
    ON fct_views_rows.listing = dim_listings_latest.listing_id
  WHERE dim_listings_latest.is_lux AND fct_views_rows.metric_time__day >= '2020-01-02'
  GROUP BY dim_listings_latest.capacity
)

, bookings_and_views_by_capacity_latest AS (
  SELECT
    listing__capacity_latest
    , MAX(bookings_by_capacity_latest.bookings) AS bookings
    , MAX(views_by_capacity_latest.views) AS views
  FROM bookings_by_capacity_latest
  FULL OUTER JOIN views_by_capacity_latest
    USING (listing__capacity_latest)
  GROUP BY listing__capacity_latest
)

SELECT
  listing__capacity_latest
  , bookings
  , views
  , CAST(bookings AS DOUBLE PRECISION) / CAST(NULLIF(views, 0) AS DOUBLE PRECISION) AS bookings_per_view
FROM bookings_and_views_by_capacity_latest
