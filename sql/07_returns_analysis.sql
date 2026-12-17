-- ============================================================
-- RetailIQ Phase 4 — Returns & Cancellation Analysis
-- File: sql/07_returns_analysis.sql
-- Database: data/retailiq.db (read-only — no INSERT/UPDATE/DELETE)
-- ============================================================
-- Distinguishes cancellation invoices (InvoiceNo starts with 'C')
-- from other negative-quantity adjustments (returns).
-- Revenue treatment (Phase 3 conventions):
--   Gross sales  = SUM(LineAmount) WHERE TransactionType = 'sale'
--   Cancellation value = SUM(LineAmount) WHERE TransactionType = 'cancelled'
--   Net revenue  = gross sales + cancelled value (cancelled reduces net)
-- Returns are NOT subtracted from net revenue in this schema;
-- they are tracked separately as negative-quantity sales.
-- Per data dictionary: TransactionType 'return' has negative Quantity
-- but positive UnitPrice; these are distinct from cancelled invoices.
-- ============================================================

-- ------------------------------------------------------------------
-- Query 1: Cancellation value and cancellation transaction rate
-- Cancellation value = SUM(LineAmount) WHERE TransactionType = 'cancelled'
-- Cancellation rate = cancelled invoices / total distinct invoices
-- ------------------------------------------------------------------

WITH totals AS (
    SELECT
        COUNT(DISTINCT InvoiceNo) AS total_distinct_invoices,
        COUNT(*) AS total_transaction_rows,
        SUM(CASE WHEN TransactionType = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_invoice_count,
        SUM(CASE WHEN TransactionType = 'cancelled' THEN LineAmount ELSE 0 END) AS cancellation_value_gbp
    FROM transactions
)
SELECT
    'Total distinct invoices' AS metric,
    CAST(total_distinct_invoices AS TEXT) AS value,
    '25900' AS expected,
    CASE WHEN total_distinct_invoices = 25900 THEN 'MATCH' ELSE 'MISMATCH' END AS status
FROM totals

UNION ALL

SELECT
    'Cancelled invoices count',
    CAST(cancelled_invoice_count AS TEXT),
    '9251',
    CASE WHEN cancelled_invoice_count = 9251 THEN 'MATCH' ELSE 'MISMATCH' END
FROM totals

UNION ALL

SELECT
    'Cancellation transaction rate',
    CAST(ROUND(100.0 * cancelled_invoice_count / NULLIF(total_distinct_invoices, 0), 2) AS TEXT) || '%',
    ROUND(100.0 * 9251 / 25900, 2) || '%',
    CASE WHEN ROUND(100.0 * cancelled_invoice_count / NULLIF(total_distinct_invoices, 0), 2) = ROUND(100.0 * 9251 / 25900, 2) THEN 'MATCH' ELSE 'MISMATCH' END
FROM totals

UNION ALL

SELECT
    'Cancellation value (GBP)',
    CAST(ROUND(cancellation_value_gbp, 2) AS TEXT),
    '-893979.73',
    CASE WHEN ROUND(cancellation_value_gbp, 2) = -893979.73 THEN 'MATCH' ELSE 'MISMATCH' END
FROM totals;

-- ------------------------------------------------------------------
-- Query 2: Cancellation value as percentage of gross sales
-- ------------------------------------------------------------------

SELECT
    ROUND(100.0 * cancellation_value_gbp / NULLIF(gross_sales_gbp, 0), 2) AS cancellation_value_as_pct_of_gross_sales,
    cancellation_value_gbp AS cancellation_value_gbp,
    gross_sales_gbp AS gross_sales_gbp
FROM (
    SELECT
        SUM(CASE WHEN TransactionType = 'cancelled' THEN LineAmount ELSE 0 END) AS cancellation_value_gbp,
        SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END) AS gross_sales_gbp
    FROM transactions
);

-- ------------------------------------------------------------------
-- Query 3: Most frequently cancelled products
-- Looks at StockCode among cancelled invoices; counts how many
-- cancelled line occurrences per product.
-- ------------------------------------------------------------------

SELECT
    StockCode,
    MAX(Description) AS description,
    COUNT(*) AS cancelled_line_count,
    ROUND(AVG(ABS(Quantity)), 1) AS avg_units_per_cancellation,
    ROUND(AVG(ABS(LineAmount)), 2) AS avg_cancellation_value_gbp
FROM transactions
WHERE TransactionType = 'cancelled'
GROUP BY StockCode
ORDER BY cancelled_line_count DESC
LIMIT 15;

-- ------------------------------------------------------------------
-- Query 4: Monthly cancellation trends
-- Cancellation count and value per calendar month.
-- ------------------------------------------------------------------

WITH monthly_cancel AS (
    SELECT
        strftime('%Y-%m', InvoiceDate) AS year_month,
        COUNT(*) AS cancelled_count,
        ROUND(SUM(LineAmount), 2) AS cancelled_value_gbp
    FROM transactions
    WHERE TransactionType = 'cancelled'
    GROUP BY strftime('%Y-%m', InvoiceDate)
)
SELECT
    year_month,
    cancelled_count,
    cancelled_value_gbp,
    ROUND(100.0 * cancelled_count / NULLIF(
        (SELECT COUNT(*) FROM transactions t2
         WHERE strftime('%Y-%m', t2.InvoiceDate) = year_month), 0), 2) AS cancellation_share_of_month
FROM monthly_cancel
ORDER BY year_month;

-- ------------------------------------------------------------------
-- Query 5: Distinguish cancellation invoices from other negative-quantity adjustments
-- Side-by-side: cancelled vs. return transaction types on key metrics.
-- ------------------------------------------------------------------

SELECT
    TransactionType,
    COUNT(*) AS transaction_count,
    COUNT(DISTINCT InvoiceNo) AS distinct_invoices,
    ROUND(SUM(LineAmount), 2) AS total_line_amount_gbp,
    ROUND(AVG(ABS(LineAmount)), 2) AS avg_line_amount_gbp,
    ROUND(AVG(ABS(Quantity)), 1) AS avg_absolute_quantity
FROM transactions
WHERE TransactionType IN ('cancelled', 'return')
GROUP BY TransactionType
ORDER BY TransactionType;

-- ------------------------------------------------------------------
-- Query 6: Reconciliation against Phase 3 totals
-- Confirms cancellation value and count match Phase 3 database validation.
-- ------------------------------------------------------------------

SELECT
    'Cancelled count' AS metric,
    CAST(COUNT(*) AS TEXT) AS db_computed_value,
    '9251 (Phase 3 validated)' AS expected,
    CASE WHEN COUNT(*) = 9251 THEN 'MATCH' ELSE 'MISMATCH' END AS status
FROM transactions
WHERE TransactionType = 'cancelled'

UNION ALL

SELECT
    'Cancellation value (GBP)' AS metric,
    CAST(ROUND(SUM(LineAmount), 2) AS TEXT),
    '-893979.73 (Phase 3 validated)',
    CASE WHEN ROUND(SUM(LineAmount), 2) = -893979.73 THEN 'MATCH' ELSE 'MISMATCH' END
FROM transactions
WHERE TransactionType = 'cancelled';
