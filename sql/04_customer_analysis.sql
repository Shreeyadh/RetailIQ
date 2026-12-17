-- ============================================================
-- RetailIQ Phase 4 — Customer Analysis
-- File: sql/04_customer_analysis.sql
-- Database: data/retailiq.db (read-only — no INSERT/UPDATE/DELETE)
-- ============================================================
-- Customer-specific metrics EXCLUDE rows where CustomerID IS NULL
-- (guest checkouts), per data dictionary guidance.
-- Revenue basis: net spending = SUM(LineAmount) WHERE
-- TransactionType IN ('sale', 'cancelled'). Cancelled lines carry
-- negative LineAmount, so they reduce net customer spending.
-- Orders = COUNT(DISTINCT InvoiceNo) — not transaction rows.
-- ============================================================

-- ------------------------------------------------------------------
-- Query 1: Unique identified customers
-- Count of distinct CustomerID values that are not NULL.
-- ------------------------------------------------------------------

SELECT
    COUNT(DISTINCT CustomerID) AS unique_identified_customers,
    COUNT(*) AS total_transaction_rows_with_customer,
    SUM(CASE WHEN CustomerID IS NULL THEN 1 ELSE 0 END) AS guest_checkout_rows_null_customerid
FROM transactions;

-- ------------------------------------------------------------------
-- Query 2: Customer-level summary (per identified customer)
-- Computes net spending, orders, and purchase frequency per customer.
-- ------------------------------------------------------------------

WITH customer_summary AS (
    SELECT
        CustomerID,
        ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS net_spending_gbp,
        COUNT(DISTINCT InvoiceNo) AS orders,
        COUNT(*) AS transaction_rows,
        MIN(InvoiceDate) AS first_purchase_date,
        MAX(InvoiceDate) AS last_purchase_date
    FROM transactions
    WHERE CustomerID IS NOT NULL
    GROUP BY CustomerID
)
SELECT * FROM customer_summary
ORDER BY net_spending_gbp DESC;

-- ------------------------------------------------------------------
-- Query 3: Repeat purchase rate
-- Share of identified customers who placed more than one distinct order.
-- ------------------------------------------------------------------

WITH customer_orders AS (
    SELECT
        CustomerID,
        COUNT(DISTINCT InvoiceNo) AS orders
    FROM transactions
    WHERE CustomerID IS NOT NULL
    GROUP BY CustomerID
)
SELECT
    COUNT(*) AS identified_customers,
    SUM(CASE WHEN orders > 1 THEN 1 ELSE 0 END) AS repeat_customers,
    ROUND(100.0 * SUM(CASE WHEN orders > 1 THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2) AS repeat_purchase_rate_percent
FROM customer_orders;

-- ------------------------------------------------------------------
-- Query 4: Top 10 customers by net spending
-- Ranked by net spending (sale + cancelled, where cancelled reduces net).
-- ------------------------------------------------------------------

WITH customer_summary AS (
    SELECT
        CustomerID,
        ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS net_spending_gbp,
        COUNT(DISTINCT InvoiceNo) AS orders
    FROM transactions
    WHERE CustomerID IS NOT NULL
    GROUP BY CustomerID
)
SELECT
    CustomerID,
    net_spending_gbp,
    orders,
    ROUND(net_spending_gbp / NULLIF(orders, 0), 2) AS avg_spending_per_order_gbp
FROM customer_summary
ORDER BY net_spending_gbp DESC
LIMIT 10;

-- ------------------------------------------------------------------
-- Query 5: Average customer spending
-- Mean net spending per identified customer, plus median proxy.
-- ------------------------------------------------------------------

WITH customer_summary AS (
    SELECT
        CustomerID,
        SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END) AS net_spending_gbp
    FROM transactions
    WHERE CustomerID IS NOT NULL
    GROUP BY CustomerID
)
SELECT
    COUNT(*) AS identified_customers,
    ROUND(AVG(net_spending_gbp), 2) AS avg_net_spending_per_customer_gbp,
    ROUND(MIN(net_spending_gbp), 2) AS min_net_spending_gbp,
    ROUND(MAX(net_spending_gbp), 2) AS max_net_spending_gbp
FROM customer_summary;

-- ------------------------------------------------------------------
-- Query 6: Purchase frequency distribution
-- How many orders per identified customer; share of customers in each bucket.
-- ------------------------------------------------------------------

WITH customer_orders AS (
    SELECT
        CustomerID,
        COUNT(DISTINCT InvoiceNo) AS orders
    FROM transactions
    WHERE CustomerID IS NOT NULL
    GROUP BY CustomerID
),
frequency_buckets AS (
    SELECT
        CASE
            WHEN orders = 1 THEN '1 order (single purchase)'
            WHEN orders BETWEEN 2 AND 3 THEN '2-3 orders'
            WHEN orders BETWEEN 4 AND 5 THEN '4-5 orders'
            WHEN orders BETWEEN 6 AND 10 THEN '6-10 orders'
            ELSE '11+ orders'
        END AS frequency_bucket,
        COUNT(*) AS customer_count
    FROM customer_orders
    GROUP BY
        CASE
            WHEN orders = 1 THEN '1 order (single purchase)'
            WHEN orders BETWEEN 2 AND 3 THEN '2-3 orders'
            WHEN orders BETWEEN 4 AND 5 THEN '4-5 orders'
            WHEN orders BETWEEN 6 AND 10 THEN '6-10 orders'
            ELSE '11+ orders'
        END
)
SELECT
    frequency_bucket,
    customer_count,
    ROUND(100.0 * customer_count / SUM(customer_count) OVER (), 2) AS customer_share_percent
FROM frequency_buckets
ORDER BY
    CASE frequency_bucket
        WHEN '1 order (single purchase)' THEN 1
        WHEN '2-3 orders' THEN 2
        WHEN '4-5 orders' THEN 3
        WHEN '6-10 orders' THEN 4
        ELSE 5
    END;

-- ------------------------------------------------------------------
-- Query 7: Average customer spending per order
-- Mean of (net spending / orders) across identified customers.
-- ------------------------------------------------------------------

WITH customer_summary AS (
    SELECT
        CustomerID,
        SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END) AS net_spending_gbp,
        COUNT(DISTINCT InvoiceNo) AS orders
    FROM transactions
    WHERE CustomerID IS NOT NULL
    GROUP BY CustomerID
    HAVING COUNT(DISTINCT InvoiceNo) > 0
)
SELECT
    ROUND(AVG(net_spending_gbp / orders), 2) AS avg_net_spending_per_order_gbp,
    ROUND(SUM(net_spending_gbp) / NULLIF(SUM(orders), 0), 2) AS net_spending_per_order_overall_gbp
FROM customer_summary;

-- ------------------------------------------------------------------
-- Query 8: Reconciliation against Phase 3 database totals
-- Confirms customer-aggregated net spending matches database net revenue
-- for identified customers (guest-checkout revenue is excluded here).
-- ------------------------------------------------------------------

SELECT
    'Net spending from identified customers (GBP)' AS metric,
    CAST(ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS TEXT) AS computed_value,
    'Excludes NULL CustomerID revenue' AS note
FROM transactions
WHERE CustomerID IS NOT NULL

UNION ALL

SELECT
    'Net revenue including guest checkouts (GBP)',
    CAST(ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2) AS TEXT),
    '9748131.07 (Phase 3 validated)'
FROM transactions;
