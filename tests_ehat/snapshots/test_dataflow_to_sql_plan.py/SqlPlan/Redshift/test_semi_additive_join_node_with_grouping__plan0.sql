test_name: test_semi_additive_join_node_with_grouping
test_filename: test_dataflow_to_sql_plan.py
docstring:
  Tests converting a dataflow plan to a SQL query plan using a SemiAdditiveJoinNode with a window_grouping.
sql_engine: Redshift
---
-- Join on MAX(ds) and ['user'] grouping by None
SELECT
  subq_1.ds__day
  , subq_1.ds__week
  , subq_1.ds__month
  , subq_1.ds__quarter
  , subq_1.ds__year
  , subq_1.ds__extract_year
  , subq_1.ds__extract_quarter
  , subq_1.ds__extract_month
  , subq_1.ds__extract_day
  , subq_1.ds__extract_dow
  , subq_1.ds__extract_doy
  , subq_1.ds_month__month
  , subq_1.ds_month__quarter
  , subq_1.ds_month__year
  , subq_1.ds_month__extract_year
  , subq_1.ds_month__extract_quarter
  , subq_1.ds_month__extract_month
  , subq_1.account__ds__day
  , subq_1.account__ds__week
  , subq_1.account__ds__month
  , subq_1.account__ds__quarter
  , subq_1.account__ds__year
  , subq_1.account__ds__extract_year
  , subq_1.account__ds__extract_quarter
  , subq_1.account__ds__extract_month
  , subq_1.account__ds__extract_day
  , subq_1.account__ds__extract_dow
  , subq_1.account__ds__extract_doy
  , subq_1.account__ds_month__month
  , subq_1.account__ds_month__quarter
  , subq_1.account__ds_month__year
  , subq_1.account__ds_month__extract_year
  , subq_1.account__ds_month__extract_quarter
  , subq_1.account__ds_month__extract_month
  , subq_1."user"
  , subq_1.account__user
  , subq_1.account_type
  , subq_1.account__account_type
  , subq_1.__account_balance
  , subq_1.__total_account_balance_first_day
  , subq_1.__current_account_balance_by_user
  , subq_1.__total_account_balance_first_day_of_month
FROM (
  -- Find MAX(ds__day) in each partition
  SELECT
    subq_0.ds__day
    , subq_0.ds__week
    , subq_0.ds__month
    , subq_0.ds__quarter
    , subq_0.ds__year
    , subq_0.ds__extract_year
    , subq_0.ds__extract_quarter
    , subq_0.ds__extract_month
    , subq_0.ds__extract_day
    , subq_0.ds__extract_dow
    , subq_0.ds__extract_doy
    , subq_0.ds_month__month
    , subq_0.ds_month__quarter
    , subq_0.ds_month__year
    , subq_0.ds_month__extract_year
    , subq_0.ds_month__extract_quarter
    , subq_0.ds_month__extract_month
    , subq_0.account__ds__day
    , subq_0.account__ds__week
    , subq_0.account__ds__month
    , subq_0.account__ds__quarter
    , subq_0.account__ds__year
    , subq_0.account__ds__extract_year
    , subq_0.account__ds__extract_quarter
    , subq_0.account__ds__extract_month
    , subq_0.account__ds__extract_day
    , subq_0.account__ds__extract_dow
    , subq_0.account__ds__extract_doy
    , subq_0.account__ds_month__month
    , subq_0.account__ds_month__quarter
    , subq_0.account__ds_month__year
    , subq_0.account__ds_month__extract_year
    , subq_0.account__ds_month__extract_quarter
    , subq_0.account__ds_month__extract_month
    , subq_0."user"
    , subq_0.account__user
    , subq_0.account_type
    , subq_0.account__account_type
    , subq_0.__account_balance
    , subq_0.__total_account_balance_first_day
    , subq_0.__current_account_balance_by_user
    , subq_0.__total_account_balance_first_day_of_month
    , MAX(subq_0.ds__day) OVER (PARTITION BY subq_0."user") AS ds__day__complete
  FROM (
    -- Read Elements From Semantic Model 'accounts_source'
    SELECT
      accounts_source_src_28000.account_balance AS __account_balance
      , accounts_source_src_28000.account_balance AS __total_account_balance_first_day
      , accounts_source_src_28000.account_balance AS __current_account_balance_by_user
      , accounts_source_src_28000.account_balance AS __total_account_balance_first_day_of_month
      , DATE_TRUNC('day', accounts_source_src_28000.ds) AS ds__day
      , DATE_TRUNC('week', accounts_source_src_28000.ds) AS ds__week
      , DATE_TRUNC('month', accounts_source_src_28000.ds) AS ds__month
      , DATE_TRUNC('quarter', accounts_source_src_28000.ds) AS ds__quarter
      , DATE_TRUNC('year', accounts_source_src_28000.ds) AS ds__year
      , EXTRACT(year FROM accounts_source_src_28000.ds) AS ds__extract_year
      , EXTRACT(quarter FROM accounts_source_src_28000.ds) AS ds__extract_quarter
      , EXTRACT(month FROM accounts_source_src_28000.ds) AS ds__extract_month
      , EXTRACT(day FROM accounts_source_src_28000.ds) AS ds__extract_day
      , CASE WHEN EXTRACT(dow FROM accounts_source_src_28000.ds) = 0 THEN EXTRACT(dow FROM accounts_source_src_28000.ds) + 7 ELSE EXTRACT(dow FROM accounts_source_src_28000.ds) END AS ds__extract_dow
      , EXTRACT(doy FROM accounts_source_src_28000.ds) AS ds__extract_doy
      , DATE_TRUNC('month', accounts_source_src_28000.ds_month) AS ds_month__month
      , DATE_TRUNC('quarter', accounts_source_src_28000.ds_month) AS ds_month__quarter
      , DATE_TRUNC('year', accounts_source_src_28000.ds_month) AS ds_month__year
      , EXTRACT(year FROM accounts_source_src_28000.ds_month) AS ds_month__extract_year
      , EXTRACT(quarter FROM accounts_source_src_28000.ds_month) AS ds_month__extract_quarter
      , EXTRACT(month FROM accounts_source_src_28000.ds_month) AS ds_month__extract_month
      , accounts_source_src_28000.account_type
      , DATE_TRUNC('day', accounts_source_src_28000.ds) AS account__ds__day
      , DATE_TRUNC('week', accounts_source_src_28000.ds) AS account__ds__week
      , DATE_TRUNC('month', accounts_source_src_28000.ds) AS account__ds__month
      , DATE_TRUNC('quarter', accounts_source_src_28000.ds) AS account__ds__quarter
      , DATE_TRUNC('year', accounts_source_src_28000.ds) AS account__ds__year
      , EXTRACT(year FROM accounts_source_src_28000.ds) AS account__ds__extract_year
      , EXTRACT(quarter FROM accounts_source_src_28000.ds) AS account__ds__extract_quarter
      , EXTRACT(month FROM accounts_source_src_28000.ds) AS account__ds__extract_month
      , EXTRACT(day FROM accounts_source_src_28000.ds) AS account__ds__extract_day
      , CASE WHEN EXTRACT(dow FROM accounts_source_src_28000.ds) = 0 THEN EXTRACT(dow FROM accounts_source_src_28000.ds) + 7 ELSE EXTRACT(dow FROM accounts_source_src_28000.ds) END AS account__ds__extract_dow
      , EXTRACT(doy FROM accounts_source_src_28000.ds) AS account__ds__extract_doy
      , DATE_TRUNC('month', accounts_source_src_28000.ds_month) AS account__ds_month__month
      , DATE_TRUNC('quarter', accounts_source_src_28000.ds_month) AS account__ds_month__quarter
      , DATE_TRUNC('year', accounts_source_src_28000.ds_month) AS account__ds_month__year
      , EXTRACT(year FROM accounts_source_src_28000.ds_month) AS account__ds_month__extract_year
      , EXTRACT(quarter FROM accounts_source_src_28000.ds_month) AS account__ds_month__extract_quarter
      , EXTRACT(month FROM accounts_source_src_28000.ds_month) AS account__ds_month__extract_month
      , accounts_source_src_28000.account_type AS account__account_type
      , accounts_source_src_28000.user_id AS "user"
      , accounts_source_src_28000.user_id AS account__user
    FROM ***************************.fct_accounts accounts_source_src_28000
  ) subq_0
) subq_1
WHERE subq_1.ds__day = subq_1.ds__day__complete
