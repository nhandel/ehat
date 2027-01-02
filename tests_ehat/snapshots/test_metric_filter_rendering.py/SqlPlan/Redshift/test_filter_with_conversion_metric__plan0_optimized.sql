test_name: test_filter_with_conversion_metric
test_filename: test_metric_filter_rendering.py
sql_engine: Redshift
---
WITH dim_listings_latest_rows AS (
  -- Read Elements From Semantic Model 'listings_latest'
  SELECT
    user_id AS "user"
    , 1 AS __listings
  FROM ***************************.dim_listings_latest
)

, visits_by_user AS (
  -- Read Elements From Semantic Model 'visits_source'
  SELECT
    user_id AS "user"
    , SUM(1) AS __visits
  FROM ***************************.fct_visits
  GROUP BY user_id
)

, fct_buys_with_fct_visits AS (
  -- Number the base events of each conversion, starting with the latest one
  SELECT
    fct_visits.user_id AS "user"
    , fct_buys_rows.__buys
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
      , 1 AS __buys
      , ROW_NUMBER() OVER () AS mf_internal_uuid
    FROM ***************************.fct_buys
  ) fct_buys_rows
    ON fct_visits.user_id = fct_buys_rows."user"
      AND DATE_TRUNC('day', fct_visits.ds) <= fct_buys_rows.metric_time__day
)

, buys_by_user AS (
  -- Find conversions for user within the range of INF
  SELECT
    fct_buys_with_fct_visits."user"
    , SUM(__buys) AS __buys
  FROM fct_buys_with_fct_visits
  WHERE mf_internal_uuid__row_number = 1
  GROUP BY fct_buys_with_fct_visits."user"
)

, visits_and_buys_by_user AS (
  SELECT
    "user"
    , MAX(visits_by_user.__visits) AS __visits
    , MAX(buys_by_user.__buys) AS __buys
  FROM visits_by_user
  FULL OUTER JOIN buys_by_user
    USING ("user")
  GROUP BY "user"
)

SELECT
  SUM(dim_listings_latest_rows.__listings) AS listings
FROM dim_listings_latest_rows
LEFT OUTER JOIN visits_and_buys_by_user
  ON dim_listings_latest_rows."user" = visits_and_buys_by_user."user"
WHERE (CAST(visits_and_buys_by_user.__buys AS DOUBLE PRECISION) / CAST(NULLIF(visits_and_buys_by_user.__visits, 0) AS DOUBLE PRECISION)) > 2
