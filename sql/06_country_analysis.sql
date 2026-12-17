-- ============================================================
-- RetailIQ Phase 4 — Country Analysis
-- File: sql/06_country_analysis.sql
-- Database: data/retailiq.db (read-only — no INSERT/UPDATE/DELETE)
-- ============================================================
-- All countries are stored in title case per data dictionary standard.
-- Revenue treated as net of cancelled invoices (sale + cancelled).
-- Orders = COUNT(DISTINCT InvoiceNo).
-- UK versus international split is based on the Country column value.
-- ============================================================

-- ------------------------------------------------------------------
-- Query 1: Revenue by country
-- Ordered descending. Excludes rows where Country IS NULL.
-- ------------------------------------------------------------------

WITH country_revenue AS (
    SELECT
        Country,
        ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS revenue_gbp,
        COUNT(DISTINCT InvoiceNo) AS orders,
        COUNT(*) AS transaction_rows
    FROM transactions
    WHERE Country IS NOT NULL
    GROUP BY Country
)
SELECT
    Country,
    revenue_gbp,
    orders,
    ROUND(revenue_gbp / NULLIF(orders, 0), 2) AS avg_order_value_gbp
FROM country_revenue
ORDER BY revenue_gbp DESC;

-- ------------------------------------------------------------------
-- Query 2: Orders by country
-- Distinct invoice counts per country.
-- ------------------------------------------------------------------

SELECT
    Country,
    COUNT(DISTINCT InvoiceNo) AS orders,
    COUNT(*) AS transaction_rows
FROM transactions
WHERE Country IS NOT NULL
GROUP BY Country
ORDER BY orders DESC;

-- ------------------------------------------------------------------
-- Query 3: Average order value by country
-- Revenue / orders per country, ordered by avg order value descending.
-- ------------------------------------------------------------------

SELECT
    Country,
    ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS revenue_gbp,
    COUNT(DISTINCT InvoiceNo) AS orders,
    ROUND(ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2)
          / NULLIF(COUNT(DISTINCT InvoiceNo), 0), 2) AS avg_order_value_gbp
FROM transactions
WHERE Country IS NOT NULL
GROUP BY Country
ORDER BY avg_order_value_gbp DESC
LIMIT 20;

-- ------------------------------------------------------------------
-- Query 4: UK versus international sales
-- Classifies each invoice as 'UK' or 'International' based on Country.
-- Includes total revenue, orders, and proportion.
-- ------------------------------------------------------------------

WITH country_split AS (
    SELECT
        CASE
            WHEN Country = 'United Kingdom' THEN 'UK'
            ELSE 'International'
        END AS market,
        ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS revenue_gbp,
        COUNT(DISTINCT InvoiceNo) AS orders,
        COUNT(*) AS transaction_rows
    FROM transactions
    WHERE Country IS NOT NULL
    GROUP BY CASE WHEN Country = 'United Kingdom' THEN 'UK' ELSE 'International' END
)
SELECT
    market,
    revenue_gbp,
    orders,
    ROUND(revenue_gbp / NULLIF(orders, 0), 2) AS avg_order_value_gbp,
    ROUND(100.0 * revenue_gbp / SUM(revenue_gbp) OVER (), 2) AS revenue_share_percent
FROM country_split
ORDER BY revenue_gbp DESC;

-- ------------------------------------------------------------------
-- Query 5: Top international markets
-- Excludes UK, ranks remaining countries by revenue.
-- ------------------------------------------------------------------

SELECT
    Country,
    ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS revenue_gbp,
    COUNT(DISTINCT InvoiceNo) AS orders,
    ROUND(ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2)
          / NULLIF(COUNT(DISTINCT InvoiceNo), 0), 2) AS avg_order_value_gbp
FROM transactions
WHERE Country IS NOT NULL AND Country != 'United Kingdom'
GROUP BY Country
ORDER BY revenue_gbp DESC
LIMIT 15;

-- ------------------------------------------------------------------
-- Query 6: Country reconciliation
-- Confirms total revenue across all countries matches database totals
-- (identified-customer net revenue + guest checkout revenue).
-- ------------------------------------------------------------------

SELECT
    'Total country revenue (GBP)' AS metric,
    CAST(ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS TEXT) AS computed_value,
    '9748131.07 (Phase 3 net revenue, includes all rows)' AS expected_note
FROM transactions
WHERE Country IS NOT NULL

UNION ALL

SELECT
    'Total including NULL Country (GBP)',
    CAST(ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS TEXT),
    '9748131.07 (same total; some rows may have NULL Country)'
FROM transactions;
