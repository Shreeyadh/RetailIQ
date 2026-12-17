-- ============================================================
-- RetailIQ Phase 4 — Product Analysis
-- File: sql/03_product_analysis.sql
-- Database: data/retailiq.db (read-only — no INSERT/UPDATE/DELETE)
-- ============================================================
-- Revenue treatment:
--   Product revenue uses TransactionType = 'sale' (gross sales basis),
--   consistent with Phase 3. Cancellations are excluded from product
--   revenue and analysed separately in 07_returns_analysis.sql.
-- Units sold uses SUM(Quantity) for sale transactions (positive qty).
-- ============================================================

-- ------------------------------------------------------------------
-- Query 1: Top 10 products by revenue (gross sales basis)
-- Joins product attributes; orders by revenue descending.
-- ------------------------------------------------------------------

WITH product_revenue AS (
    SELECT
        StockCode,
        MAX(Description) AS description,
        ROUND(SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END), 2) AS revenue_gbp,
        SUM(CASE WHEN TransactionType = 'sale' THEN Quantity ELSE 0 END) AS units_sold,
        COUNT(DISTINCT CASE WHEN TransactionType = 'sale' THEN InvoiceNo END) AS orders_with_product
    FROM transactions
    GROUP BY StockCode
)
SELECT
    StockCode,
    description,
    revenue_gbp,
    units_sold,
    orders_with_product
FROM product_revenue
ORDER BY revenue_gbp DESC
LIMIT 10;

-- ------------------------------------------------------------------
-- Query 2: Top 10 products by units sold
-- Units sold from sale transactions only.
-- ------------------------------------------------------------------

WITH product_units AS (
    SELECT
        StockCode,
        MAX(Description) AS description,
        ROUND(SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END), 2) AS revenue_gbp,
        SUM(CASE WHEN TransactionType = 'sale' THEN Quantity ELSE 0 END) AS units_sold,
        COUNT(DISTINCT CASE WHEN TransactionType = 'sale' THEN InvoiceNo END) AS orders_with_product
    FROM transactions
    GROUP BY StockCode
)
SELECT
    StockCode,
    description,
    revenue_gbp,
    units_sold,
    orders_with_product
FROM product_units
ORDER BY units_sold DESC
LIMIT 10;

-- ------------------------------------------------------------------
-- Query 3: Lowest-performing products by revenue
-- Bottom 10 products by gross sales revenue among products with
-- at least one sale. Includes units sold for context.
-- ------------------------------------------------------------------

WITH product_revenue AS (
    SELECT
        StockCode,
        MAX(Description) AS description,
        ROUND(SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END), 2) AS revenue_gbp,
        SUM(CASE WHEN TransactionType = 'sale' THEN Quantity ELSE 0 END) AS units_sold,
        COUNT(DISTINCT CASE WHEN TransactionType = 'sale' THEN InvoiceNo END) AS orders_with_product
    FROM transactions
    GROUP BY StockCode
    HAVING SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END) > 0
)
SELECT
    StockCode,
    description,
    revenue_gbp,
    units_sold,
    orders_with_product
FROM product_revenue
ORDER BY revenue_gbp ASC
LIMIT 10;

-- ------------------------------------------------------------------
-- Query 4: Product revenue contribution (share of total gross sales)
-- Each product's revenue as a percentage of total gross sales.
-- ------------------------------------------------------------------

WITH product_revenue AS (
    SELECT
        StockCode,
        MAX(Description) AS description,
        ROUND(SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END), 2) AS revenue_gbp
    FROM transactions
    GROUP BY StockCode
),
total_revenue AS (
    SELECT
        SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END) AS total_gross_sales
    FROM transactions
)
SELECT
    pr.StockCode,
    pr.description,
    pr.revenue_gbp,
    ROUND(100.0 * pr.revenue_gbp / NULLIF(tr.total_gross_sales, 0), 2) AS revenue_share_percent
FROM product_revenue pr
CROSS JOIN total_revenue tr
ORDER BY pr.revenue_gbp DESC;

-- ------------------------------------------------------------------
-- Query 5: Product ranking using window functions
-- RANK() and DENSE_RANK() by revenue; NTILE(4) revenue quartiles;
-- LAG to compare each product's revenue to the next-ranked product.
-- ------------------------------------------------------------------

WITH product_revenue AS (
    SELECT
        StockCode,
        MAX(Description) AS description,
        ROUND(SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END), 2) AS revenue_gbp
    FROM transactions
    GROUP BY StockCode
    HAVING SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END) > 0
)
SELECT
    StockCode,
    description,
    revenue_gbp,
    RANK() OVER (ORDER BY revenue_gbp DESC) AS revenue_rank,
    DENSE_RANK() OVER (ORDER BY revenue_gbp DESC) AS revenue_dense_rank,
    NTILE(4) OVER (ORDER BY revenue_gbp DESC) AS revenue_quartile,
    LAG(revenue_gbp) OVER (ORDER BY revenue_gbp DESC) AS next_higher_product_revenue,
    ROUND(revenue_gbp - LAG(revenue_gbp) OVER (ORDER BY revenue_gbp DESC), 2) AS gap_to_next_higher_gbp
FROM product_revenue
ORDER BY revenue_gbp DESC;

-- ------------------------------------------------------------------
-- Query 6: Product count and aggregate stats (reconciliation)
-- Total distinct products, total revenue, total units sold.
-- ------------------------------------------------------------------

SELECT
    COUNT(DISTINCT StockCode) AS distinct_products,
    ROUND(SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END), 2) AS total_gross_sales_gbp,
    SUM(CASE WHEN TransactionType = 'sale' THEN Quantity ELSE 0 END) AS total_units_sold,
    COUNT(*) AS total_transaction_rows
FROM transactions;

-- ------------------------------------------------------------------
-- Query 7: Reconciliation against known Phase 3 totals
-- Confirms product-level revenue sums match database totals.
-- ------------------------------------------------------------------

SELECT
    'Sum of product gross sales (GBP)' AS metric,
    CAST(ROUND(SUM(pr.revenue_gbp), 2) AS TEXT) AS computed_value,
    '10642110.80' AS expected_value,
    CASE WHEN ROUND(SUM(pr.revenue_gbp), 2) = 10642110.80 THEN 'MATCH' ELSE 'MISMATCH' END AS status
FROM (
    SELECT StockCode, SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END) AS revenue_gbp
    FROM transactions
    GROUP BY StockCode
) pr;
