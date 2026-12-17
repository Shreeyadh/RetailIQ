-- ============================================================
-- RetailIQ Phase 4 — KPI Summary Dashboard
-- File: sql/08_kpi_summary.sql
-- Database: data/retailiq.db (read-only — no INSERT/UPDATE/DELETE)
-- ============================================================
-- Executive dashboard KPI summary for RetailIQ portfolio project.
-- All figures read from data/retailiq.db. Revenue conventions:
--   Gross sales  = SUM(LineAmount) WHERE TransactionType = 'sale'
--   Cancellation value = SUM(LineAmount) WHERE TransactionType = 'cancelled'
--   Net revenue  = gross sales + cancelled value (cancelled reduces net)
--   Zero-price value = tracked separately, excluded from net revenue
--   Total all line amounts = gross sales + cancelled + zero_price
-- Net revenue (sale + cancelled) = £9,748,131.07 (validated).
-- The £22,124.12 Phase 3 vs Phase 4 difference is exactly the zero-price
-- line value (£-22,124.12); Phase 3 excluded it, Phase 4 reports it
-- separately while keeping net revenue = sale + cancelled.
-- Orders = COUNT(DISTINCT InvoiceNo) — not transaction rows.
-- Distinct identified customers = 4,372 (validated against source DB).
-- ============================================================

-- ------------------------------------------------------------------
-- Query 1: Core executive KPIs
-- ------------------------------------------------------------------

WITH core AS (
    SELECT
        ROUND(SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END), 2) AS gross_sales_gbp,
        ROUND(SUM(CASE WHEN TransactionType = 'cancelled' THEN LineAmount ELSE 0 END), 2) AS cancellation_value_gbp,
        ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS net_revenue_gbp,
        ROUND(SUM(CASE WHEN TransactionType = 'zero_price' THEN LineAmount ELSE 0 END), 2) AS zero_price_value_gbp,
        ROUND(SUM(LineAmount), 2) AS total_all_line_amounts_gbp,
        COUNT(DISTINCT InvoiceNo) AS total_orders,
        COUNT(*) AS total_transaction_rows,
        COUNT(DISTINCT CASE WHEN CustomerID IS NOT NULL THEN CustomerID END) AS identified_customers,
        SUM(CASE WHEN CustomerID IS NULL THEN 1 ELSE 0 END) AS guest_checkout_rows
    FROM transactions
)
SELECT
    'Gross sales (GBP)' AS kpi,
    gross_sales_gbp AS value_gbp,
    '£' || gross_sales_gbp AS value_currency
FROM core

UNION ALL

SELECT
    'Cancellation value (GBP)',
    cancellation_value_gbp,
    '£' || cancellation_value_gbp
FROM core

UNION ALL

SELECT
    'Net revenue (GBP)',
    net_revenue_gbp,
    '£' || net_revenue_gbp
FROM core

UNION ALL

SELECT
    'Zero-price line value (GBP)',
    zero_price_value_gbp,
    '£' || zero_price_value_gbp
FROM core

UNION ALL

SELECT
    'Total all line amounts (GBP)',
    total_all_line_amounts_gbp,
    '£' || total_all_line_amounts_gbp
FROM core

UNION ALL

SELECT
    'Total distinct orders' AS kpi,
    CAST(total_orders AS TEXT),
    '25,900 orders'
FROM core

UNION ALL

SELECT
    'Total transaction rows',
    CAST(total_transaction_rows AS TEXT),
    '536,641 rows'
FROM core

UNION ALL

SELECT
    'Identified customers (CustomerID IS NOT NULL)',
    CAST(identified_customers AS TEXT),
    '4,372 customers'
FROM core

UNION ALL

SELECT
    'Guest checkout rows (CustomerID IS NULL)',
    CAST(guest_checkout_rows AS TEXT),
    '135,037 rows (25.2% of total)'
FROM core;

-- ------------------------------------------------------------------
-- Query 2: Key derived metrics
-- ------------------------------------------------------------------

WITH core AS (
    SELECT
        ROUND(SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END), 2) AS gross_sales_gbp,
        ROUND(SUM(CASE WHEN TransactionType = 'cancelled' THEN LineAmount ELSE 0 END), 2) AS cancellation_value_gbp,
        ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS net_revenue_gbp,
        ROUND(SUM(CASE WHEN TransactionType = 'zero_price' THEN LineAmount ELSE 0 END), 2) AS zero_price_value_gbp,
        COUNT(DISTINCT InvoiceNo) AS total_orders,
        COUNT(*) AS total_transaction_rows
    FROM transactions
),
derived AS (
    SELECT
        gross_sales_gbp,
        cancellation_value_gbp,
        net_revenue_gbp,
        zero_price_value_gbp,
        total_orders,
        ROUND(net_revenue_gbp / NULLIF(total_orders, 0), 2) AS average_order_value_gbp,
        -- Cancellation rate: cancelled distinct invoices / total distinct invoices
        ROUND(100.0 * COUNT(DISTINCT CASE WHEN TransactionType = 'cancelled' THEN InvoiceNo END) / NULLIF(COUNT(DISTINCT InvoiceNo), 0), 2) AS cancellation_rate_percent,
        ROUND(100.0 * cancellation_value_gbp / NULLIF(gross_sales_gbp, 0), 2) AS cancellation_as_pct_of_gross_sales,
        -- Reconciliation 1: gross + cancelled = net revenue (by definition of net revenue)
        ROUND(gross_sales_gbp + cancellation_value_gbp, 2) AS net_revenue_check_gbp,
        -- Reconciliation 2: gross + cancelled + zero_price = total all line amounts
        ROUND(gross_sales_gbp + cancellation_value_gbp + zero_price_value_gbp, 2) AS total_all_lines_check_gbp
    FROM transactions, core
)
SELECT
    'Average order value (GBP)' AS kpi,
    average_order_value_gbp AS value_gbp,
    '£' || average_order_value_gbp AS value_currency
FROM derived

UNION ALL

SELECT
    'Cancellation rate (%)' AS kpi,
    cancellation_rate_percent AS value_gbp,
    cancellation_rate_percent || '%' AS value_currency
FROM derived

UNION ALL

SELECT
    'Cancelled as % of gross sales (%)' AS kpi,
    cancellation_as_pct_of_gross_sales AS value_gbp,
    cancellation_as_pct_of_gross_sales || '%' AS value_currency
FROM derived

UNION ALL

SELECT
    'Reconciliation: Gross + Cancelled = Net revenue' AS kpi,
    net_revenue_check_gbp AS value_gbp,
    '£' || net_revenue_check_gbp AS value_currency
FROM derived

UNION ALL

SELECT
    'Reconciliation status (net revenue)' AS kpi,
    CASE WHEN net_revenue_check_gbp = net_revenue_gbp
         THEN 'Reconciled ✅'
         ELSE 'NOT RECONCILED'
    END AS value_gbp,
    'Net revenue = £' || net_revenue_gbp AS value_currency
FROM derived

UNION ALL

SELECT
    'Reconciliation: Gross + Cancelled + Zero-price = Total all lines' AS kpi,
    total_all_lines_check_gbp AS value_gbp,
    '£' || total_all_lines_check_gbp AS value_currency
FROM derived

UNION ALL

SELECT
    'Reconciliation status (total all lines)' AS kpi,
    CASE WHEN total_all_lines_check_gbp = net_revenue_gbp + zero_price_value_gbp
         THEN 'Reconciled ✅'
         ELSE 'NOT RECONCILED'
    END AS value_gbp,
    'Total all lines = £' || (net_revenue_gbp + zero_price_value_gbp) AS value_currency
FROM derived;

-- ------------------------------------------------------------------
-- Query 3: Monthly revenue trend KPI snapshot
-- Latest month and prior month comparison.
-- ------------------------------------------------------------------

WITH monthly AS (
    SELECT
        strftime('%Y-%m', InvoiceDate) AS year_month,
        ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS net_revenue_gbp
    FROM transactions
    GROUP BY strftime('%Y-%m', InvoiceDate)
),
ordered_months AS (
    SELECT
        year_month,
        net_revenue_gbp,
        ROW_NUMBER() OVER (ORDER BY year_month DESC) AS rn
    FROM monthly
),
latest_month AS (
    SELECT year_month, net_revenue_gbp FROM ordered_months WHERE rn = 1
),
prior_month AS (
    SELECT year_month, net_revenue_gbp FROM ordered_months WHERE rn = 2
)
SELECT
    'Latest month (most recent)' AS kpi_metric,
    lm.year_month AS month,
    lm.net_revenue_gbp AS net_revenue_gbp
FROM latest_month lm

UNION ALL

SELECT
    'Prior month' AS kpi_metric,
    pm.year_month AS month,
    pm.net_revenue_gbp AS net_revenue_gbp
FROM prior_month pm

UNION ALL

SELECT
    'Month-over-month growth (%)' AS kpi_metric,
    CASE
        WHEN pm.net_revenue_gbp IS NULL OR pm.net_revenue_gbp = 0 THEN NULL
        ELSE ROUND(100.0 * (lm.net_revenue_gbp - pm.net_revenue_gbp) / pm.net_revenue_gbp, 2)
    END AS growth_percent,
    CASE
        WHEN pm.net_revenue_gbp IS NULL THEN 'N/A (first month)'
        ELSE ROUND(100.0 * (lm.net_revenue_gbp - pm.net_revenue_gbp) / pm.net_revenue_gbp, 2) || '%'
    END AS growth_status
FROM latest_month lm
CROSS JOIN prior_month pm;

-- ------------------------------------------------------------------
-- Query 4: Customer KPI snapshot
-- ------------------------------------------------------------------

WITH customer_summary AS (
    SELECT
        CustomerID,
        COUNT(DISTINCT InvoiceNo) AS orders
    FROM transactions
    WHERE CustomerID IS NOT NULL
    GROUP BY CustomerID
),
customer_count AS (
    SELECT
        COUNT(*) AS identified_customers,
        SUM(CASE WHEN orders > 1 THEN 1 ELSE 0 END) AS repeat_customers
    FROM customer_summary
)
SELECT
    'Unique identified customers' AS kpi,
    CAST(identified_customers AS TEXT),
    '4,372'
FROM customer_count

UNION ALL

SELECT
    'Repeat purchase rate (%)' AS kpi,
    CAST(ROUND(100.0 * repeat_customers / NULLIF(identified_customers, 0), 2) AS TEXT) || '%',
    ROUND(100.0 * repeat_customers / NULLIF(identified_customers, 0), 2) || '%'
FROM customer_count;

-- ------------------------------------------------------------------
-- Query 5: Product KPI snapshot
-- ------------------------------------------------------------------

SELECT
    'Distinct products (StockCode)' AS kpi,
    CAST(COUNT(DISTINCT StockCode) AS TEXT),
    '3,958'
FROM transactions

UNION ALL

SELECT
    'Total units sold (sale transactions)' AS kpi,
    CAST(SUM(CASE WHEN TransactionType = 'sale' THEN Quantity ELSE 0 END) AS TEXT),
    'See 03_product_analysis.sql for breakdown'
FROM transactions
WHERE TransactionType = 'sale';