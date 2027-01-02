test_name: test_offset_metric_with_dimension_filter
test_filename: test_offset_metrics_with_filters.py
sql_engine: Redshift
expectation_description:
  The dimension filter should stay on the metric input before the offset join so
  it constrains the source rows that are being shifted.
---
WITH fct_bookings_rows AS (
  -- Read Elements From Semantic Model 'bookings_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , listing_id AS listing
    , 1 AS __bookings
  FROM ***************************.fct_bookings
)

, bookings_by_day AS (
  SELECT
    fct_bookings_rows.metric_time__day
    , SUM(fct_bookings_rows.__bookings) AS __bookings
  FROM fct_bookings_rows
  INNER JOIN ***************************.dim_listings_latest
    ON fct_bookings_rows.listing = dim_listings_latest.listing_id
  WHERE dim_listings_latest.country == 'us'
  GROUP BY fct_bookings_rows.metric_time__day
)

SELECT
  mf_time_spine.ds AS metric_time__day
  , 2 * bookings_by_day.__bookings AS bookings_offset_once
FROM ***************************.mf_time_spine
INNER JOIN bookings_by_day
  ON DATEADD(day, -5, mf_time_spine.ds) = bookings_by_day.metric_time__day
