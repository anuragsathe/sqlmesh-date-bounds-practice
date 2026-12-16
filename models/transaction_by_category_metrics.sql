MODEL (
  name practice.transaction_by_category_metrics,
  kind INCREMENTAL_BY_TIME_RANGE (
    time_column metric_date
  ),
  start '2025-01-01',
  cron '@daily',
  grain (metric_date, category)
);

WITH date_spine AS (
  SELECT EXPLODE(
    SEQUENCE(CAST(@start_ds AS DATE), CAST(@end_ds AS DATE), INTERVAL 1 DAY)
  ) AS metric_date
),

bounded_read AS (
  SELECT *
  FROM workspace.practice.daily_transaction_summary
  WHERE summary_date BETWEEN DATE_TRUNC('month', ADD_MONTHS(CAST(@start_ds AS DATE), -1))
                         AND CAST(@end_ds AS DATE)
),

month_to_date AS (
  SELECT
    d.metric_date,
    s.category,
    SUM(s.total_amount) AS mtd_total_amount,
    SUM(s.transaction_count) AS mtd_transaction_count
  FROM date_spine d
  JOIN workspace.practice.daily_transaction_summary s
    ON s.summary_date BETWEEN DATE_TRUNC('month', d.metric_date) AND d.metric_date
  GROUP BY d.metric_date, s.category
),

prior_month AS (
  SELECT
    d.metric_date,
    s.category,
    SUM(s.total_amount) AS prior_month_total_amount,
    SUM(s.transaction_count) AS prior_month_transaction_count
  FROM date_spine d
  JOIN workspace.practice.daily_transaction_summary s
    ON s.summary_date BETWEEN ADD_MONTHS(DATE_TRUNC('month', d.metric_date), -1)
                          AND DATE_ADD(DATE_TRUNC('month', d.metric_date), -1)
  GROUP BY d.metric_date, s.category
)

SELECT
  m.metric_date,
  m.category,
  m.mtd_total_amount,
  m.mtd_transaction_count,
  p.prior_month_total_amount,
  p.prior_month_transaction_count
FROM month_to_date m
JOIN prior_month p
  ON p.metric_date = m.metric_date
 AND p.category = m.category