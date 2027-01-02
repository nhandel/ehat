test_name: test_fill_nulls_time_spine_metric_predicate_pushdown
test_filename: test_predicate_pushdown_rendering.py
docstring:
  Tests pushdown optimizer behavior for a metric with a time spine and fill_nulls_with enabled.

  TODO: support metric time filters
sql_engine: Redshift
---
WITH fct_bookings_rows AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , listing_id AS listing
    , is_instant AS booking__is_instant
    , 1 AS __bookings_fill_nulls_with_0
  FROM ***************************.fct_bookings
)

, bookings_fill_nulls_with_0_by_day_and_more AS (
  SELECT
    fct_bookings_rows.metric_time__day
    , dim_listings_latest.country AS listing__country_latest
    , SUM(fct_bookings_rows.__bookings_fill_nulls_with_0) AS __bookings_fill_nulls_with_0
  FROM fct_bookings_rows
  LEFT OUTER JOIN ***************************.dim_listings_latest
    ON fct_bookings_rows.listing = dim_listings_latest.listing_id
  WHERE fct_bookings_rows.booking__is_instant
  GROUP BY fct_bookings_rows.metric_time__day, dim_listings_latest.country
)

, bookings_fill_nulls_with_0_by_day_and_more_2 AS (
  SELECT
    mf_time_spine.ds AS metric_time__day
    , bookings_fill_nulls_with_0_by_day_and_more.listing__country_latest
    , COALESCE(bookings_fill_nulls_with_0_by_day_and_more.__bookings_fill_nulls_with_0, 0) AS bookings_fill_nulls_with_0
  FROM ***************************.mf_time_spine
  LEFT OUTER JOIN bookings_fill_nulls_with_0_by_day_and_more
    ON mf_time_spine.ds = bookings_fill_nulls_with_0_by_day_and_more.metric_time__day
)

, bookings_2_weeks_ago_by_day_and_more AS (
  SELECT
    mf_time_spine.ds AS metric_time__day
    , bookings_fill_nulls_with_0_by_day_and_more.listing__country_latest
    , COALESCE(bookings_fill_nulls_with_0_by_day_and_more.__bookings_fill_nulls_with_0, 0) AS bookings_2_weeks_ago
  FROM ***************************.mf_time_spine
  LEFT OUTER JOIN bookings_fill_nulls_with_0_by_day_and_more
    ON DATEADD(day, -14, mf_time_spine.ds) = bookings_fill_nulls_with_0_by_day_and_more.metric_time__day
)

SELECT
  metric_time__day
  , listing__country_latest
  , COALESCE(MAX(bookings_fill_nulls_with_0_by_day_and_more_2.bookings_fill_nulls_with_0), 0) - COALESCE(MAX(bookings_2_weeks_ago_by_day_and_more.bookings_2_weeks_ago), 0) AS bookings_growth_2_weeks_fill_nulls_with_0
FROM bookings_fill_nulls_with_0_by_day_and_more_2
FULL OUTER JOIN bookings_2_weeks_ago_by_day_and_more
  USING (listing__country_latest, metric_time__day)
GROUP BY metric_time__day, listing__country_latest
