test_name: test_compute_metrics_node_ratio_from_multiple_semantic_models
test_filename: test_dataflow_to_sql_plan.py
docstring:
  Tests the combine metrics node for ratio type metrics.
sql_engine: Redshift
---
WITH fct_bookings_rows AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS ds__day
    , listing_id AS listing
    , 1 AS __bookings
  FROM ***************************.fct_bookings
)

, bookings_by_day_and_country_latest AS (
  SELECT
    fct_bookings_rows.ds__day
    , dim_listings_latest.country AS listing__country_latest
    , SUM(fct_bookings_rows.__bookings) AS bookings
  FROM fct_bookings_rows
  LEFT OUTER JOIN ***************************.dim_listings_latest
    ON fct_bookings_rows.listing = dim_listings_latest.listing_id
  GROUP BY fct_bookings_rows.ds__day, dim_listings_latest.country
)

, fct_views_rows AS (
  -- Read Elements From Semantic Model 'views_source'
  SELECT
    DATE_TRUNC('day', ds) AS ds__day
    , listing_id AS listing
    , 1 AS __views
  FROM ***************************.fct_views
)

, views_by_day_and_country_latest AS (
  SELECT
    fct_views_rows.ds__day
    , dim_listings_latest.country AS listing__country_latest
    , SUM(fct_views_rows.__views) AS views
  FROM fct_views_rows
  LEFT OUTER JOIN ***************************.dim_listings_latest
    ON fct_views_rows.listing = dim_listings_latest.listing_id
  GROUP BY fct_views_rows.ds__day, dim_listings_latest.country
)

, bookings_and_views_by_day_and_country_latest AS (
  SELECT
    ds__day
    , listing__country_latest
    , MAX(bookings_by_day_and_country_latest.bookings) AS bookings
    , MAX(views_by_day_and_country_latest.views) AS views
  FROM bookings_by_day_and_country_latest
  FULL OUTER JOIN views_by_day_and_country_latest
    USING (listing__country_latest, ds__day)
  GROUP BY ds__day, listing__country_latest
)

SELECT
  ds__day
  , listing__country_latest
  , CAST(bookings AS DOUBLE PRECISION) / CAST(NULLIF(views, 0) AS DOUBLE PRECISION) AS bookings_per_view
FROM bookings_and_views_by_day_and_country_latest
