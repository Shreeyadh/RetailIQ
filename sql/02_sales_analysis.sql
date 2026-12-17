-- ============================================================
-- RetailIQ Phase 4 — Sales Analysis
-- File: sql/02_sales_analysis.sql
-- Database: data/retailiq.db (read-only — no INSERT/UPDATE/DELETE)
-- ============================================================
-- All queries read from the transactions table only.
-- Revenue definitions (per data dictionary):
--   Gross sales  = SUM(LineAmount) WHERE TransactionType = 'sale'
--   Net revenue  = SUM(LineAmount) WHERE TransactionType IN ('sale','cancelled')
--                  Cancelled lines carry negative LineAmount, so they reduce net revenue.
--   Zero-price   = tracked separately, excluded from revenue.
-- Orders = COUNT(DISTINCT InvoiceNo) — not transaction rows.
-- ============================================================

-- ------------------------------------------------------------------
-- Query 1: Overall revenue summary
-- Gross sales, net revenue, cancellation value, zero-price value,
-- total orders (distinct invoices), and average order value.
-- ------------------------------------------------------------------

WITH revenue_summary AS (
    SELECT
        -- Gross sales: only 'sale' transactions (positive revenue)
        ROUND(SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END), 2) AS gross_sales_gbp,
        -- Cancellation value: 'cancelled' transactions carry negative LineAmount
        ROUND(SUM(CASE WHEN TransactionType = 'cancelled' THEN LineAmount ELSE 0 END), 2) AS cancellation_value_gbp,
        -- Net revenue: gross sales + cancelled (cancelled reduces net revenue)
        ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS net_revenue_gbp,
        -- Zero-price value: tracked separately, excluded from revenue
        ROUND(SUM(CASE WHEN TransactionType = 'zero_price' THEN LineAmount ELSE 0 END), 2) AS zero_price_value_gbp,
        -- Total all line amounts (gross + cancelled + zero_price) — full reconciliation
        ROUND(SUM(LineAmount), 2) AS total_all_line_amounts_gbp,
        -- Distinct invoices = orders (not transaction rows)
        COUNT(DISTINCT InvoiceNo) AS total_orders,
        -- Total transaction rows (for reconciliation against cleaned CSV)
        COUNT(*) AS total_transaction_rows
    FROM transactions
)
SELECT
    gross_sales_gbp,
    cancellation_value_gbp,
    net_revenue_gbp,
    zero_price_value_gbp,
    total_all_line_amounts_gbp,
    total_orders,
    total_transaction_rows,
    -- Average order value: net revenue / distinct orders
    ROUND(net_revenue_gbp / NULLIF(total_orders, 0), 2) AS average_order_value_gbp
FROM revenue_summary;

-- ------------------------------------------------------------------
-- Query 2: Monthly revenue trends
-- Groups by calendar month (YYYY-MM). Flags incomplete months.
-- An incomplete month is the first month (data starts mid-period)
-- or the last month (data ends before month-end).
-- Data spans 2010-12-01 to 2011-12-09, so Dec 2011 is incomplete.
-- ------------------------------------------------------------------

WITH monthly AS (
    SELECT
        strftime('%Y-%m', InvoiceDate) AS year_month,
        MIN(InvoiceDate) AS month_start_date,
        MAX(InvoiceDate) AS month_end_date,
        -- Gross sales for the month (sale only)
        ROUND(SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END), 2) AS gross_sales_gbp,
        -- Net revenue: gross + cancelled (cancelled reduces net)
        ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS net_revenue_gbp,
        COUNT(DISTINCT InvoiceNo) AS orders,
        COUNT(*) AS transaction_rows
    FROM transactions
    GROUP BY strftime('%Y-%m', InvoiceDate)
),
month_flags AS (
    SELECT
        year_month,
        month_start_date,
        month_end_date,
        gross_sales_gbp,
        net_revenue_gbp,
        orders,
        transaction_rows,
        -- Flag incomplete months:
        --   First month if its start is not the 1st of the month (data begins mid-month)
        --   Last month if its end is not the last day of the month
        CASE
            WHEN strftime('%d', month_start_date) != '01' THEN 'incomplete (partial first month)'
            WHEN month_end_date < date(month_start_date, '+1 month', '-1 day') THEN 'incomplete (partial last month)'
            ELSE 'complete'
        END AS month_status
    FROM monthly
)
SELECT
    year_month,
    month_start_date,
    month_end_date,
    gross_sales_gbp,
    net_revenue_gbp,
    orders,
    transaction_rows,
    month_status
FROM month_flags
ORDER BY year_month;

-- ------------------------------------------------------------------
-- Query 3: Month-over-month revenue growth
-- Uses LAG window function to compare each month's net revenue to the prior month.
-- Incomplete months are flagged so growth rates are interpreted with care.
-- ------------------------------------------------------------------

WITH monthly AS (
    SELECT
        strftime('%Y-%m', InvoiceDate) AS year_month,
        ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS net_revenue_gbp
    FROM transactions
    GROUP BY strftime('%Y-%m', InvoiceDate)
),
monthly_with_lag AS (
    SELECT
        year_month,
        net_revenue_gbp,
        LAG(net_revenue_gbp) OVER (ORDER BY year_month) AS prev_month_net_revenue,
        -- Identify first and last months in the dataset (potentially incomplete)
        CASE
            WHEN year_month = (SELECT MIN(strftime('%Y-%m', InvoiceDate)) FROM transactions)
                 THEN 'incomplete (first month)'
            WHEN year_month = (SELECT MAX(strftime('%Y-%m', InvoiceDate)) FROM transactions)
                 THEN 'incomplete (final month)'
            ELSE 'complete'
        END AS month_status
    FROM monthly
)
SELECT
    year_month,
    net_revenue_gbp,
    prev_month_net_revenue,
    month_status,
    CASE
        WHEN prev_month_net_revenue IS NULL THEN NULL
        WHEN prev_month_net_revenue = 0 THEN NULL
        ELSE ROUND(100.0 * (net_revenue_gbp - prev_month_net_revenue) / prev_month_net_revenue, 2)
    END AS mom_growth_percent
FROM monthly_with_lag
ORDER BY year_month;

-- ------------------------------------------------------------------
-- Query 4: Daily sales patterns — by day of week
-- Net revenue and orders aggregated by day of the week.
-- ------------------------------------------------------------------

WITH daily AS (
    SELECT
        InvoiceDate,
        strftime('%w', InvoiceDate) AS day_of_week_num,
        CASE strftime('%w', InvoiceDate)
            WHEN '0' THEN 'Sunday'
            WHEN '1' THEN 'Monday'
            WHEN '2' THEN 'Tuesday'
            WHEN '3' THEN 'Wednesday'
            WHEN '4' THEN 'Thursday'
            WHEN '5' THEN 'Friday'
            WHEN '6' THEN 'Saturday'
        END AS day_of_week,
        SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END) AS net_revenue,
        COUNT(DISTINCT InvoiceNo) AS orders
    FROM transactions
    GROUP BY InvoiceDate
)
SELECT
    day_of_week,
    day_of_week_num,
    ROUND(SUM(net_revenue), 2) AS total_net_revenue_gbp,
    SUM(orders) AS total_orders,
    ROUND(AVG(net_revenue), 2) AS avg_daily_net_revenue_gbp
FROM daily
GROUP BY day_of_week, day_of_week_num
ORDER BY day_of_week_num;

-- ------------------------------------------------------------------
-- Query 5: Daily sales patterns — by day of month
-- Net revenue and orders aggregated by day of month (1-31).
-- Helps identify month-end or month-start effects.
-- ------------------------------------------------------------------

WITH daily2 AS (
    SELECT
        CAST(strftime('%d', InvoiceDate) AS INTEGER) AS day_of_month,
        SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END) AS net_revenue,
        COUNT(DISTINCT InvoiceNo) AS orders
    FROM transactions
    GROUP BY CAST(strftime('%d', InvoiceDate) AS INTEGER)
)
SELECT
    day_of_month,
    ROUND(SUM(net_revenue), 2) AS total_net_revenue_gbp,
    SUM(orders) AS total_orders
FROM daily2
GROUP BY day_of_month
ORDER BY day_of_month;

-- ------------------------------------------------------------------
-- Query 6: Hourly sales patterns
-- Net revenue and orders by hour of day (0-23).
-- ------------------------------------------------------------------

SELECT
    CAST(strftime('%H', InvoiceDate) AS INTEGER) AS hour_of_day,
    ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS net_revenue_gbp,
    COUNT(DISTINCT InvoiceNo) AS orders,
    COUNT(*) AS transaction_rows
FROM transactions
GROUP BY CAST(strftime('%H', InvoiceDate) AS INTEGER)
ORDER BY hour_of_day;

-- ------------------------------------------------------------------
-- Query 7: Revenue reconciliation against cleaned dataset
-- Verifies SQL-computed totals match the validated Phase 3 figures
-- from data/cleaned_retail.csv and data/retailiq.db.
-- ------------------------------------------------------------------

SELECT
    'Total transaction rows' AS metric,
    CAST(COUNT(*) AS TEXT) AS db_value,
    '536641' AS expected_value,
    CASE WHEN COUNT(*) = 536641 THEN 'MATCH' ELSE 'MISMATCH' END AS status
FROM transactions

UNION ALL

SELECT
    'Distinct invoices (orders)',
    CAST(COUNT(DISTINCT InvoiceNo) AS TEXT),
    '25900',
    CASE WHEN COUNT(DISTINCT InvoiceNo) = 25900 THEN 'MATCH' ELSE 'MISMATCH' END
FROM transactions

UNION ALL

SELECT
    'Gross sales (GBP)',
    CAST(ROUND(SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END), 2) AS TEXT),
    '10642110.80',
    CASE WHEN ROUND(SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END), 2) = 10642110.80 THEN 'MATCH' ELSE 'MISMATCH' END
FROM transactions

UNION ALL

SELECT
    'Cancellation value (GBP)',
    CAST(ROUND(SUM(CASE WHEN TransactionType = 'cancelled' THEN LineAmount ELSE 0 END), 2) AS TEXT),
    '-893979.73',
    CASE WHEN ROUND(SUM(CASE WHEN TransactionType = 'cancelled' THEN LineAmount ELSE 0 END), 2) = -893979.73 THEN 'MATCH' ELSE 'MISMATCH' END
FROM transactions

UNION ALL

SELECT
    'Net revenue: sale + cancelled (GBP)',
    CAST(ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS TEXT),
    '9748131.07',
    CASE WHEN ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) = 9748131.07 THEN 'MATCH' ELSE 'MISMATCH' END
FROM transactions

UNION ALL

SELECT
    'Total all line amounts (GBP)',
    CAST(ROUND(SUM(LineAmount), 2) AS TEXT),
    '9726006.95',
    CASE WHEN ROUND(SUM(LineAmount), 2) = 9726006.95 THEN 'MATCH' ELSE 'MISMATCH' END
FROM transactions;
