test_name: test_conversion_metric_query_filters
test_filename: test_predicate_pushdown_rendering.py
docstring:
  Tests pushdown optimizer behavior for a simple predicate on a conversion metric.
sql_engine: Redshift
---
WITH fct_visits_rows AS (
  -- Read Elements From Semantic Model 'visits_source'
  SELECT
    DATE_TRUNC('day', ds) AS metric_time__day
    , user_id AS "user"
    , referrer_id AS visit__referrer_id
    , 1 AS __visits
  FROM ***************************.fct_visits
)

, fct_visits_with_dim_users_latest AS (
  SELECT
    dim_users_latest.home_state_latest AS user__home_state_latest
    , fct_visits_rows.metric_time__day
    , fct_visits_rows."user"
    , fct_visits_rows.visit__referrer_id
    , fct_visits_rows.__visits
  FROM fct_visits_rows
  LEFT OUTER JOIN ***************************.dim_users_latest
    ON fct_visits_rows."user" = dim_users_latest.user_id
)

, visits_by_day_and_home_state_latest AS (
  SELECT
    metric_time__day
    , user__home_state_latest
    , SUM(__visits) AS __visits
  FROM fct_visits_with_dim_users_latest
  WHERE visit__referrer_id = '123456'
  GROUP BY metric_time__day, user__home_state_latest
)

, fct_visits_with_fct_buys AS (
  -- Number the base events of each conversion, starting with the latest one
  SELECT
    fct_visits_with_dim_users_latest.metric_time__day
    , fct_visits_with_dim_users_latest.visit__referrer_id
    , fct_visits_with_dim_users_latest.user__home_state_latest
    , fct_buys_rows.__buys
    , ROW_NUMBER() OVER (
      PARTITION BY fct_buys_rows.mf_internal_uuid
      ORDER BY
        fct_visits_with_dim_users_latest.metric_time__day DESC
        , fct_visits_with_dim_users_latest.user__home_state_latest
        , fct_visits_with_dim_users_latest.visit__referrer_id
    ) AS mf_internal_uuid__row_number
  FROM fct_visits_with_dim_users_latest
  INNER JOIN (
    -- Read Elements From Semantic Model 'buys_source'
    SELECT
      DATE_TRUNC('day', ds) AS metric_time__day
      , user_id AS "user"
      , 1 AS __buys
      , ROW_NUMBER() OVER () AS mf_internal_uuid
    FROM ***************************.fct_buys
  ) fct_buys_rows
    ON fct_visits_with_dim_users_latest."user" = fct_buys_rows."user"
      AND fct_visits_with_dim_users_latest.metric_time__day <= fct_buys_rows.metric_time__day
      AND fct_visits_with_dim_users_latest.metric_time__day > DATEADD(day, -7, fct_buys_rows.metric_time__day)
)

, buys_by_day_and_home_state_latest AS (
  -- Find conversions for user within the range of 7 day
  SELECT
    metric_time__day
    , user__home_state_latest
    , SUM(__buys) AS __buys
  FROM fct_visits_with_fct_buys
  WHERE visit__referrer_id = '123456' AND mf_internal_uuid__row_number = 1
  GROUP BY metric_time__day, user__home_state_latest
)

, visits_and_buys_by_day_and_home_state_latest AS (
  SELECT
    metric_time__day
    , user__home_state_latest
    , MAX(visits_by_day_and_home_state_latest.__visits) AS __visits
    , MAX(buys_by_day_and_home_state_latest.__buys) AS __buys
  FROM visits_by_day_and_home_state_latest
  FULL OUTER JOIN buys_by_day_and_home_state_latest
    USING (user__home_state_latest, metric_time__day)
  GROUP BY metric_time__day, user__home_state_latest
)

SELECT
  metric_time__day
  , user__home_state_latest
  , CAST(__buys AS DOUBLE PRECISION) / CAST(NULLIF(__visits, 0) AS DOUBLE PRECISION) AS visit_buy_conversion_rate_7days
FROM visits_and_buys_by_day_and_home_state_latest
