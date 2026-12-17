-- ============================================================
-- RetailIQ Phase 4 — RFM Segmentation
-- File: sql/05_rfm_segmentation.sql
-- Database: data/retailiq.db (read-only — no INSERT/UPDATE/DELETE)
-- ============================================================
-- RFM = Recency, Frequency, Monetary.
--   Recency  = days since customer's last purchase (from reference date).
--   Frequency = number of distinct orders placed by the customer.
--   Monetary  = total net spending (sale + cancelled; cancelled reduces net).
-- Reference date: MAX(InvoiceDate) + 1 day = 2011-12-10 (day after last order).
-- Customer segmentation uses explicit threshold scoring (NOT NTILE equal-sized
-- buckets), so segments are mutually exclusive and exhaustive without forcing
-- equal segment sizes.
-- Only customers with CustomerID IS NOT NULL are included.
-- ============================================================

-- ------------------------------------------------------------------
-- Query 1: Segment summary with counts and monetary totals
-- Each query is self-contained: WITH clause + single SELECT, one semicolon.
-- ------------------------------------------------------------------

WITH reference_date AS (
    SELECT
        MAX(InvoiceDate) AS latest_order_date,
        date(MAX(InvoiceDate), '+1 day') AS reference_date
    FROM transactions
),
rfm_base AS (
    SELECT
        t.CustomerID,
        CAST(julianday(rd.reference_date) - julianday(MAX(t.InvoiceDate)) AS INTEGER) AS recency_days,
        COUNT(DISTINCT t.InvoiceNo) AS frequency_orders,
        ROUND(SUM(CASE WHEN t.TransactionType IN ('sale', 'cancelled') THEN t.LineAmount ELSE 0 END), 2) AS monetary_spending_gbp
    FROM transactions t
    CROSS JOIN reference_date rd
    WHERE t.CustomerID IS NOT NULL
    GROUP BY t.CustomerID
),
rfm_scored AS (
    SELECT
        rb.CustomerID,
        rb.recency_days,
        rb.frequency_orders,
        rb.monetary_spending_gbp,
        -- Recency score (4 = most recent, threshold-based not equal-sized):
        CASE
            WHEN rb.recency_days <= 30  THEN 4
            WHEN rb.recency_days <= 60  THEN 3
            WHEN rb.recency_days <= 90  THEN 2
            ELSE 1
        END AS recency_score,
        -- Frequency score (4 = most frequent, threshold-based):
        CASE
            WHEN rb.frequency_orders >= 10 THEN 4
            WHEN rb.frequency_orders >= 5  THEN 3
            WHEN rb.frequency_orders >= 2  THEN 2
            ELSE 1
        END AS frequency_score,
        -- Monetary score (4 = highest spending, threshold-based):
        CASE
            WHEN rb.monetary_spending_gbp >= 500  THEN 4
            WHEN rb.monetary_spending_gbp >= 200  THEN 3
            WHEN rb.monetary_spending_gbp >= 50   THEN 2
            ELSE 1
        END AS monetary_score
    FROM rfm_base rb
),
rfm_segmented AS (
    SELECT
        rs.CustomerID,
        rs.recency_days,
        rs.frequency_orders,
        rs.monetary_spending_gbp,
        rs.recency_score,
        rs.frequency_score,
        rs.monetary_score,
        rs.recency_score || rs.frequency_score || rs.monetary_score AS rfm_score,
        -- Mutually exclusive segments (first match wins) and exhaustive (ELSE covers all):
        CASE
            WHEN rs.recency_score = 4 AND rs.frequency_score = 4 AND rs.monetary_score = 4
                 THEN 'Champions'
            WHEN rs.recency_score >= 3 AND rs.frequency_score >= 3 AND rs.monetary_score >= 3
                 THEN 'Loyal Customers'
            WHEN rs.recency_score = 4 AND rs.frequency_score >= 2 AND rs.monetary_score >= 2
                 THEN 'Potential Loyalists'
            WHEN rs.recency_score <= 2 AND rs.frequency_score >= 3 AND rs.monetary_score >= 3
                 THEN 'At-Risk Customers'
            ELSE 'Other / Needs Attention'
        END AS segment
    FROM rfm_scored rs
)
SELECT
    segment,
    COUNT(*) AS customer_count,
    ROUND(SUM(monetary_spending_gbp), 2) AS total_net_spending_gbp,
    ROUND(AVG(monetary_spending_gbp), 2) AS avg_net_spending_gbp,
    ROUND(AVG(recency_days), 1) AS avg_recency_days,
    ROUND(AVG(frequency_orders), 1) AS avg_frequency_orders,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS customer_share_percent,
    ROUND(100.0 * SUM(monetary_spending_gbp) / SUM(SUM(monetary_spending_gbp)) OVER (), 2) AS revenue_share_percent
FROM rfm_segmented
GROUP BY segment
ORDER BY total_net_spending_gbp DESC;

-- ------------------------------------------------------------------
-- Query 2: RFM score distribution (count of customers per RFM score)
-- Helps validate score spread before applying segment thresholds.
-- ------------------------------------------------------------------

WITH reference_date AS (
    SELECT
        MAX(InvoiceDate) AS latest_order_date,
        date(MAX(InvoiceDate), '+1 day') AS reference_date
    FROM transactions
),
rfm_base AS (
    SELECT
        t.CustomerID,
        CAST(julianday(rd.reference_date) - julianday(MAX(t.InvoiceDate)) AS INTEGER) AS recency_days,
        COUNT(DISTINCT t.InvoiceNo) AS frequency_orders,
        ROUND(SUM(CASE WHEN t.TransactionType IN ('sale', 'cancelled') THEN t.LineAmount ELSE 0 END), 2) AS monetary_spending_gbp
    FROM transactions t
    CROSS JOIN reference_date rd
    WHERE t.CustomerID IS NOT NULL
    GROUP BY t.CustomerID
),
rfm_scored AS (
    SELECT
        rb.CustomerID,
        rb.recency_days,
        rb.frequency_orders,
        rb.monetary_spending_gbp,
        CASE
            WHEN rb.recency_days <= 30  THEN 4
            WHEN rb.recency_days <= 60  THEN 3
            WHEN rb.recency_days <= 90  THEN 2
            ELSE 1
        END AS recency_score,
        CASE
            WHEN rb.frequency_orders >= 10 THEN 4
            WHEN rb.frequency_orders >= 5  THEN 3
            WHEN rb.frequency_orders >= 2  THEN 2
            ELSE 1
        END AS frequency_score,
        CASE
            WHEN rb.monetary_spending_gbp >= 500  THEN 4
            WHEN rb.monetary_spending_gbp >= 200  THEN 3
            WHEN rb.monetary_spending_gbp >= 50   THEN 2
            ELSE 1
        END AS monetary_score
    FROM rfm_base rb
),
rfm_segmented AS (
    SELECT
        rs.CustomerID,
        rs.recency_score,
        rs.frequency_score,
        rs.monetary_score,
        rs.recency_score || rs.frequency_score || rs.monetary_score AS rfm_score,
        CASE
            WHEN rs.recency_score = 4 AND rs.frequency_score = 4 AND rs.monetary_score = 4
                 THEN 'Champions'
            WHEN rs.recency_score >= 3 AND rs.frequency_score >= 3 AND rs.monetary_score >= 3
                 THEN 'Loyal Customers'
            WHEN rs.recency_score = 4 AND rs.frequency_score >= 2 AND rs.monetary_score >= 2
                 THEN 'Potential Loyalists'
            WHEN rs.recency_score <= 2 AND rs.frequency_score >= 3 AND rs.monetary_score >= 3
                 THEN 'At-Risk Customers'
            ELSE 'Other / Needs Attention'
        END AS segment
    FROM rfm_scored rs
)
SELECT
    rfm_score,
    segment,
    COUNT(*) AS customer_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS customer_share_percent
FROM rfm_segmented
GROUP BY rfm_score, segment
ORDER BY customer_count DESC;

-- ------------------------------------------------------------------
-- Query 3: Segment threshold documentation and justification
-- ------------------------------------------------------------------

SELECT
    'Dimension' AS dimension,
    'Method' AS method,
    'Justification' AS justification
UNION ALL
SELECT
    'Scoring method',
    'Threshold-based (not NTILE)',
    'Explicit thresholds per metric; NOT equal-sized buckets'
UNION ALL
SELECT
    'Scoring', 'Recency score',
    '4: <=30 days, 3: <=60 days, 2: <=90 days, 1: >90 days'
UNION ALL
SELECT
    'Scoring', 'Frequency score',
    '4: >=10 orders, 3: >=5, 2: >=2, 1: <2'
UNION ALL
SELECT
    'Scoring', 'Monetary score',
    '4: >=£500, 3: >=£200, 2: >=£50, 1: <£50'
UNION ALL
SELECT
    'Segment', 'Champions',
    'Recency=4, Frequency=4, Monetary=4'
UNION ALL
SELECT
    'Segment', 'Loyal Customers',
    'Recency>=3, Frequency>=3, Monetary>=3'
UNION ALL
SELECT
    'Segment', 'Potential Loyalists',
    'Recency=4, Frequency>=2, Monetary>=2'
UNION ALL
SELECT
    'Segment', 'At-Risk Customers',
    'Recency<=2, Frequency>=3, Monetary>=3'
UNION ALL
SELECT
    'Segment', 'Other / Needs Attention',
    'All remaining customers (ELSE)'
UNION ALL
SELECT
    'Reference date', '2011-12-10',
    'MAX(InvoiceDate) + 1 day; day after last order'
UNION ALL
SELECT
    'Mutual exclusivity', 'First match wins',
    'CASE evaluates conditions in order; first match assigns segment'
UNION ALL
SELECT
    'Exhaustiveness', 'ELSE clause',
    'Every customer falls into a segment; "Other / Needs Attention" covers the rest';

-- ------------------------------------------------------------------
-- Query 4: Reconciliation — total customers match validated figure
-- Distinct identified customers = 4,372 (validated against source DB).
-- ------------------------------------------------------------------

WITH reference_date AS (
    SELECT
        MAX(InvoiceDate) AS latest_order_date,
        date(MAX(InvoiceDate), '+1 day') AS reference_date
    FROM transactions
),
rfm_base AS (
    SELECT
        t.CustomerID,
        CAST(julianday(rd.reference_date) - julianday(MAX(t.InvoiceDate)) AS INTEGER) AS recency_days,
        COUNT(DISTINCT t.InvoiceNo) AS frequency_orders,
        ROUND(SUM(CASE WHEN t.TransactionType IN ('sale', 'cancelled') THEN t.LineAmount ELSE 0 END), 2) AS monetary_spending_gbp
    FROM transactions t
    CROSS JOIN reference_date rd
    WHERE t.CustomerID IS NOT NULL
    GROUP BY t.CustomerID
),
rfm_scored AS (
    SELECT
        rb.CustomerID,
        rb.recency_days,
        rb.frequency_orders,
        rb.monetary_spending_gbp,
        CASE
            WHEN rb.recency_days <= 30  THEN 4
            WHEN rb.recency_days <= 60  THEN 3
            WHEN rb.recency_days <= 90  THEN 2
            ELSE 1
        END AS recency_score,
        CASE
            WHEN rb.frequency_orders >= 10 THEN 4
            WHEN rb.frequency_orders >= 5  THEN 3
            WHEN rb.frequency_orders >= 2  THEN 2
            ELSE 1
        END AS frequency_score,
        CASE
            WHEN rb.monetary_spending_gbp >= 500  THEN 4
            WHEN rb.monetary_spending_gbp >= 200  THEN 3
            WHEN rb.monetary_spending_gbp >= 50   THEN 2
            ELSE 1
        END AS monetary_score
    FROM rfm_base rb
),
rfm_segmented AS (
    SELECT
        rs.CustomerID,
        CASE
            WHEN rs.recency_score = 4 AND rs.frequency_score = 4 AND rs.monetary_score = 4
                 THEN 'Champions'
            WHEN rs.recency_score >= 3 AND rs.frequency_score >= 3 AND rs.monetary_score >= 3
                 THEN 'Loyal Customers'
            WHEN rs.recency_score = 4 AND rs.frequency_score >= 2 AND rs.monetary_score >= 2
                 THEN 'Potential Loyalists'
            WHEN rs.recency_score <= 2 AND rs.frequency_score >= 3 AND rs.monetary_score >= 3
                 THEN 'At-Risk Customers'
            ELSE 'Other / Needs Attention'
        END AS segment
    FROM rfm_scored rs
)
SELECT
    'Identified customers with RFM scores' AS metric,
    CAST(COUNT(DISTINCT CustomerID) AS TEXT) AS computed_value,
    '4372 (distinct CustomerID validated against source DB)' AS expected_note
FROM rfm_segmented;