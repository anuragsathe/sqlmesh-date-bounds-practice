-- Sample data for the date-bounds practice project.
-- Run this in Databricks SQL Editor, one statement at a time.
-- It creates about 2 years of daily sample data. No existing data is needed.

CREATE SCHEMA IF NOT EXISTS workspace.practice;

CREATE OR REPLACE TABLE workspace.practice.daily_transaction_summary (
    category STRING,
    household_group STRING,
    total_amount DOUBLE,
    transaction_count INT,
    avg_income DOUBLE,
    summary_date DATE
)
USING DELTA
PARTITIONED BY (summary_date);

INSERT INTO workspace.practice.daily_transaction_summary
SELECT
    category,
    household_group,
    ROUND(1000 + ABS(HASH(summary_date, category, household_group)) % 9000, 2) AS total_amount,
    CAST(10 + ABS(HASH(category, summary_date)) % 90 AS INT) AS transaction_count,
    ROUND(30000 + ABS(HASH(household_group, summary_date)) % 70000, 2) AS avg_income,
    summary_date
FROM (
    SELECT EXPLODE(SEQUENCE(DATE '2024-01-01', DATE '2025-12-31', INTERVAL 1 DAY)) AS summary_date
) dates
CROSS JOIN (
    SELECT EXPLODE(ARRAY('groceries', 'travel', 'bills', 'shopping', 'health')) AS category
) categories
CROSS JOIN (
    SELECT EXPLODE(ARRAY('gen_z', 'millennial', 'gen_x', 'boomer')) AS household_group
) groups;

-- Check 1: total rows and date range
SELECT
    COUNT(*) AS total_rows,
    MIN(summary_date) AS first_date,
    MAX(summary_date) AS last_date,
    COUNT(DISTINCT summary_date) AS total_days
FROM workspace.practice.daily_transaction_summary;

-- Check 2: one day of data
SELECT *
FROM workspace.practice.daily_transaction_summary
WHERE summary_date = DATE '2025-12-15'
ORDER BY category, household_group;