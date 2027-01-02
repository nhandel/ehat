test_name: test_offset_metric_with_separate_metric_time_and_dimension_filters
test_filename: test_offset_metrics_with_filters.py
docstring:
  Test querying a time-offset metric with separate filters that allow for different filter placement.
sql_engine: Redshift
expectation_description:
  The metric_time portion of the filter (`{{ TimeDimension('metric_time', 'day')
  }} = '2020-01-01'`) should be applied on the time spine / output side of the
  offset join, ideally by pushing it to the time spine before the join, while the
  dimension portion (`{{ Dimension('listing__country_latest') }} == 'us'`) should
  stay on the pre-offset metric input.
---
WITH filtered_mf_time_spine AS (
  SELECT
    ds AS metric_time__day
  FROM ***************************.mf_time_spine
  WHERE ds = '2020-01-01'
)

, fct_bookings_rows AS (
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
  filtered_mf_time_spine.metric_time__day
  , 2 * bookings_by_day.__bookings AS bookings_offset_once
FROM filtered_mf_time_spine
INNER JOIN bookings_by_day
  ON DATEADD(day, -5, filtered_mf_time_spine.metric_time__day) = bookings_by_day.metric_time__day
