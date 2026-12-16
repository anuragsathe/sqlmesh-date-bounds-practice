MODEL (
  name practice.avg_household_net_income_by_generation_metrics,
  kind INCREMENTAL_BY_TIME_RANGE (
    time_column metric_date
  ),
  start '2025-01-01',
  cron '@daily',
  grain (metric_date, household_group)
);

WITH date_spine AS (
  SELECT EXPLODE(
    SEQUENCE(CAST(@start_ds AS DATE), CAST(@end_ds AS DATE), INTERVAL 1 DAY)
  ) AS metric_date
),

bounded_read AS (
  SELECT *
  FROM workspace.practice.daily_transaction_summary
  WHERE summary_date BETWEEN DATE_ADD(CAST(@start_ds AS DATE), -90)
                         AND CAST(@end_ds AS DATE)
)

SELECT
  d.metric_date,
  s.household_group,
  AVG(s.avg_income) AS avg_household_net_income
FROM date_spine d
JOIN bounded_read s
  ON s.summary_date IN (
    d.metric_date,
    DATE_ADD(d.metric_date, -30),
    DATE_ADD(d.metric_date, -60),
    DATE_ADD(d.metric_date, -90)
  )
GROUP BY d.metric_date, s.household_group