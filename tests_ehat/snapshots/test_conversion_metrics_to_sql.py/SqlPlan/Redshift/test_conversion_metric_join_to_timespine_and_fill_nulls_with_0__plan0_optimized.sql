test_name: test_conversion_metric_join_to_timespine_and_fill_nulls_with_0
test_filename: test_conversion_metrics_to_sql.py
docstring:
  Test conversion metric that joins to time spine and fills nulls with 0.
sql_engine: Redshift
---
WITH visits_fill_nulls_with_0_join_to_timespine_by_day AS (
  -- Read Elements From Semantic Model 'visits_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , SUM(1) AS __visits_fill_nulls_with_0_join_to_timespine
  FROM ***************************.fct_visits
  GROUP BY DATE_TRUNC('day', ds)
)

, visits_fill_nulls_with_0_join_to_timespine_by_day_2 AS (
  SELECT
    mf_time_spine.ds AS metric_time__day
    , visits_fill_nulls_with_0_join_to_timespine_by_day.__visits_fill_nulls_with_0_join_to_timespine
  FROM ***************************.mf_time_spine
  LEFT OUTER JOIN visits_fill_nulls_with_0_join_to_timespine_by_day
    ON mf_time_spine.ds = visits_fill_nulls_with_0_join_to_timespine_by_day.metric_time__day
)

, fct_buys_with_fct_visits AS (
  -- Number the base events of each conversion, starting with the latest one
  SELECT
    DATE_TRUNC('day', fct_visits.ds) AS metric_time__day
    , fct_buys_rows.__buys_null_filled
    , ROW_NUMBER() OVER (
      PARTITION BY fct_buys_rows.mf_internal_uuid
      ORDER BY DATE_TRUNC('day', fct_visits.ds) DESC
    ) AS mf_internal_uuid__row_number
  FROM ***************************.fct_visits
  INNER JOIN (
    -- Read Elements From Semantic Model 'buys_source'
    SELECT
      DATE_TRUNC('day', ds) AS metric_time__day
      , user_id AS "user"
      , 1 AS __buys_null_filled
      , ROW_NUMBER() OVER () AS mf_internal_uuid
    FROM ***************************.fct_buys
  ) fct_buys_rows
    ON fct_visits.user_id = fct_buys_rows."user"
      AND DATE_TRUNC('day', fct_visits.ds) <= fct_buys_rows.metric_time__day
      AND DATE_TRUNC('day', fct_visits.ds) > DATEADD(day, -7, fct_buys_rows.metric_time__day)
)

, buys_null_filled_by_day AS (
  -- Find conversions for user within the range of 7 day
  SELECT
    metric_time__day
    , SUM(__buys_null_filled) AS __buys_null_filled
  FROM fct_buys_with_fct_visits
  WHERE mf_internal_uuid__row_number = 1
  GROUP BY metric_time__day
)

, buys_null_filled_by_day_2 AS (
  SELECT
    mf_time_spine.ds AS metric_time__day
    , buys_null_filled_by_day.__buys_null_filled
  FROM ***************************.mf_time_spine
  LEFT OUTER JOIN buys_null_filled_by_day
    ON mf_time_spine.ds = buys_null_filled_by_day.metric_time__day
)

, visits_fill_nulls_with_0_join_to_timespine_and_more_by_day AS (
  SELECT
    metric_time__day
    , COALESCE(MAX(visits_fill_nulls_with_0_join_to_timespine_by_day_2.__visits_fill_nulls_with_0_join_to_timespine), 0) AS __visits_fill_nulls_with_0_join_to_timespine
    , COALESCE(MAX(buys_null_filled_by_day_2.__buys_null_filled), 0) AS __buys_null_filled
  FROM visits_fill_nulls_with_0_join_to_timespine_by_day_2
  FULL OUTER JOIN buys_null_filled_by_day_2
    USING (metric_time__day)
  GROUP BY metric_time__day
)

SELECT
  metric_time__day
  , CAST(__buys_null_filled AS DOUBLE PRECISION) / CAST(NULLIF(__visits_fill_nulls_with_0_join_to_timespine, 0) AS DOUBLE PRECISION) AS visit_buy_conversion_rate_7days_fill_nulls_with_0
FROM visits_fill_nulls_with_0_join_to_timespine_and_more_by_day
