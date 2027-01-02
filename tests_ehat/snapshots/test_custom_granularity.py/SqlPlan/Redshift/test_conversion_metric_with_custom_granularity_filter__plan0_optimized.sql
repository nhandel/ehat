test_name: test_conversion_metric_with_custom_granularity_filter
test_filename: test_custom_granularity.py
sql_engine: Redshift
---
WITH fct_visits_rows AS (
  -- Read Elements From Semantic Model 'visits_source'
  SELECT
    1 AS __visits
    , DATE_TRUNC('day', ds) AS ds__day
    , user_id AS "user"
  FROM ***************************.fct_visits
)

, fct_visits_with_mf_time_spine AS (
  SELECT
    fct_visits_rows.ds__day AS metric_time__day
    , fct_visits_rows."user"
    , fct_visits_rows.__visits
    , mf_time_spine.alien_day AS metric_time__alien_day
  FROM fct_visits_rows
  LEFT OUTER JOIN ***************************.mf_time_spine
    ON fct_visits_rows.ds__day = mf_time_spine.ds
)

, visits_by_alien_day AS (
  SELECT
    metric_time__alien_day
    , SUM(__visits) AS __visits
  FROM fct_visits_with_mf_time_spine
  WHERE metric_time__alien_day = '2020-01-01'
  GROUP BY metric_time__alien_day
)

, fct_buys_with_fct_visits AS (
  -- Number the base events of each conversion, starting with the latest one
  SELECT
    fct_visits_with_mf_time_spine.metric_time__alien_day
    , fct_buys_rows.__buys
    , ROW_NUMBER() OVER (
      PARTITION BY fct_buys_rows.mf_internal_uuid
      ORDER BY fct_visits_with_mf_time_spine.metric_time__day DESC
    ) AS mf_internal_uuid__row_number
  FROM fct_visits_with_mf_time_spine
  INNER JOIN (
    -- Read Elements From Semantic Model 'buys_source'
    SELECT
      DATE_TRUNC('day', ds) AS metric_time__day
      , user_id AS "user"
      , 1 AS __buys
      , ROW_NUMBER() OVER () AS mf_internal_uuid
    FROM ***************************.fct_buys
  ) fct_buys_rows
    ON fct_visits_with_mf_time_spine."user" = fct_buys_rows."user"
      AND fct_visits_with_mf_time_spine.metric_time__day <= fct_buys_rows.metric_time__day
      AND fct_visits_with_mf_time_spine.metric_time__day > DATEADD(day, -7, fct_buys_rows.metric_time__day)
)

, buys_by_alien_day AS (
  -- Find conversions for user within the range of 7 day
  SELECT
    metric_time__alien_day
    , SUM(__buys) AS __buys
  FROM fct_buys_with_fct_visits
  WHERE metric_time__alien_day = '2020-01-01' AND mf_internal_uuid__row_number = 1
  GROUP BY metric_time__alien_day
)

, visits_and_buys_by_alien_day AS (
  SELECT
    metric_time__alien_day
    , MAX(visits_by_alien_day.__visits) AS __visits
    , MAX(buys_by_alien_day.__buys) AS __buys
  FROM visits_by_alien_day
  FULL OUTER JOIN buys_by_alien_day
    USING (metric_time__alien_day)
  GROUP BY metric_time__alien_day
)

SELECT
  metric_time__alien_day
  , CAST(__buys AS DOUBLE PRECISION) / CAST(NULLIF(__visits, 0) AS DOUBLE PRECISION) AS visit_buy_conversion_rate_7days
FROM visits_and_buys_by_alien_day
