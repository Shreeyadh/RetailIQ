# RetailIQ KPI Definitions

**Source:** `data/retailiq.db` (SQLite, 536,641 validated transaction rows)  
**Analysis date:** 2026-12-15  
**Data period:** 2010-12-01 to 2011-12-09 (13 months)  

All figures are computed from executed SQL queries in `sql/02_sales_analysis.sql` through `sql/08_kpi_summary.sql`. No figures are fabricated; every number is a direct query result.

---

## Revenue Metrics

| KPI | Formula (SQL) | Description |
|-----|---------------|-------------|
| **Gross sales (GBP)** | `ROUND(SUM(CASE WHEN TransactionType = 'sale' THEN LineAmount ELSE 0 END), 2)` | Sum of LineAmount for all `TransactionType = 'sale'` rows only. Excludes cancelled, zero_price, return and adjustment lines. |
| **Cancellation value (GBP)** | `ROUND(SUM(CASE WHEN TransactionType = 'cancelled' THEN LineAmount ELSE 0 END), 2)` | Sum of LineAmount for all `TransactionType = 'cancelled'` rows. Carries negative sign by convention, reducing net revenue. |
| **Net revenue (GBP)** | `ROUND(SUM(CASE WHEN TransactionType IN ('sale', 'cancelled') THEN LineAmount ELSE 0 END), 2)` | Gross sales + cancellation value. Cancellations reduce net revenue due to negative LineAmount. Zero-price lines are excluded from this calculation and tracked separately. |
| **Zero-price line value (GBP)** | `ROUND(SUM(CASE WHEN TransactionType = 'zero_price' THEN LineAmount ELSE 0 END), 2)` | Sum of LineAmount for all `TransactionType = 'zero_price'` rows (where UnitPrice <= 0). Excluded from net revenue; reported separately. The £22,124.12 Phase 3 vs Phase 4 difference is exactly this zero-price line value. |
| **Total all line amounts (GBP)** | `ROUND(SUM(LineAmount), 2)` | Sum of all LineAmount values across every transaction type (sale + cancelled + zero_price + return + adjustment). Reconciliation: gross_sales + cancellation_value + zero_price_value = total_all_lines. |
| **Average order value (GBP)** | `ROUND(net_revenue_gbp / NULLIF(total_orders, 0), 2)` | Net revenue divided by total distinct orders (COUNT(DISTINCT InvoiceNo)). Rounds to 2 decimal places. |
| **Cancellation rate (%)** | `ROUND(100.0 * COUNT(DISTINCT CASE WHEN TransactionType = 'cancelled' THEN InvoiceNo END) / NULLIF(COUNT(DISTINCT InvoiceNo), 0), 2)` | Distinct cancelled invoices divided by total distinct invoices, as a percentage. |
| **Cancelled as % of gross sales (%)** | `ROUND(100.0 * cancellation_value_gbp / NULLIF(gross_sales_gbp, 0), 2)` | Cancellation value as a percentage of gross sales. Typically negative (e.g., -8.4%). |

---

## Volume & Customer Metrics

| KPI | Formula (SQL) | Description |
|-----|---------------|-------------|
| **Total distinct orders** | `COUNT(DISTINCT InvoiceNo)` | Count of unique InvoiceNo values. Not transaction rows — each order/invoice is counted once regardless of how many lines it contains. |
| **Total transaction rows** | `COUNT(*)` | Total number of rows in the transactions table (536,641). |
| **Identified customers (CustomerID IS NOT NULL)** | `COUNT(DISTINCT CASE WHEN CustomerID IS NOT NULL THEN CustomerID END)` | Count of distinct CustomerID values. Rows with NULL CustomerID are guest/anonymous checkouts (24.9% of transaction rows). |
| **Guest checkout rows (CustomerID IS NULL)** | `SUM(CASE WHEN CustomerID IS NULL THEN 1 ELSE 0 END)` | Count of transaction rows where CustomerID is NULL. These are excluded from customer segmentation and RFM analysis via `WHERE CustomerID IS NOT NULL`. |
| **Unique identified customers** | Same as "Identified customers" | 4,372 customers with a known CustomerID. |
| **Repeat purchase rate (%)** | `ROUND(100.0 * repeat_customers / NULLIF(identified_customers, 0), 2)` | Percentage of identified customers who placed 2 or more distinct orders. |
| **Total units sold (sale transactions)** | `SUM(CASE WHEN TransactionType = 'sale' THEN Quantity ELSE 0 END)` | Sum of Quantity for `TransactionType = 'sale'` rows only. Excludes quantities from returns, cancellations and zero-price lines. |

---

## Geographic Metrics

| KPI | Formula (SQL) | Description |
|-----|---------------|-------------|
| **UK share of revenue** | Calculated as `SUM(CASE WHEN Country = 'United Kingdom' THEN LineAmount ELSE 0 END) / net_revenue_gbp * 100` | Percentage of net revenue from transactions where Country = 'United Kingdom' (title case). |
| **International share of revenue** | `100.0 - UK share of revenue` | Percentage of net revenue from all countries outside the United Kingdom. |

---

## Product Metrics

| KPI | Formula (SQL) | Description |
|-----|---------------|-------------|
| **Distinct products (StockCode)** | `COUNT(DISTINCT StockCode)` | Count of unique StockCode values in the transactions table. |
| **Total units sold** | `SUM(CASE WHEN TransactionType = 'sale' THEN Quantity ELSE 0 END)` | Same as "Total units sold (sale transactions)" under Volume & Customer Metrics. |

---

## Reconciliation Conventions

The following invariants are validated across all SQL queries:

1. **Gross + Cancelled = Net revenue** by definition: `gross_sales_gbp + cancellation_value_gbp = net_revenue_gbp`
2. **Gross + Cancelled + Zero-price = Total all lines**: `gross_sales_gbp + cancellation_value_gbp + zero_price_value_gbp = total_all_line_amounts_gbp`
3. If reconciliation 1 holds and reconciliation 2 holds, then `total_all_lines = net_revenue + zero_price_value`

---

## Key Derived Values (Validated)

| Metric | Value (GBP) | Source |
|--------|-------------|--------|
| Gross sales | £10,642,110.80 | Query 1, `TransactionType = 'sale'` |
| Cancellation value | £-893,979.73 | Query 1, `TransactionType = 'cancelled'` |
| Net revenue | £9,748,131.07 | Query 1, `sale + cancelled` |
| Zero-price line value | £-22,124.12 | Query 1, `TransactionType = 'zero_price'` |
| Total all line amounts | £9,726,006.95 | Query 1, all rows |
| Total distinct orders | 25,900 | Query 1, `COUNT(DISTINCT InvoiceNo)` |
| Identified customers | 4,372 | Query 4, `CustomerID IS NOT NULL` |
| Repeat purchase rate | 65.6% | Query 4, customers with ≥2 orders |
| Distinct products | 3,958 | Query 5, `COUNT(DISTINCT StockCode)` |
| Total units sold | 5,572,420 | Query 5, `TransactionType = 'sale'` Quantity sum |
| UK revenue share | 84.0% | Query 6, `Country = 'United Kingdom'` |
| International revenue share | 16.0% | Query 6, all other countries |

---

## Notes & Conventions

- **NULL handling:** `NULLIF(column, 0)` prevents division-by-zero in rate calculations. `ROUND(..., 2)` standardises all financial values to 2 decimal places.
- **Transaction type classification:** `sale`, `return`, `cancelled`, `zero_price`, `adjustment`, `invalid_price`, `invalid_quantity`. Only `sale`, `cancelled` and `zero_price` are used in core KPI revenue calculations.
- **Country standardisation:** Country names are title case (`United Kingdom`, `France`, `Germany`, etc.).
- **Customer segmentation:** All customer metrics require `WHERE CustomerID IS NOT NULL`. Rows with NULL CustomerID are guest checkouts excluded from segmentation.
- **Order counting:** `COUNT(DISTINCT InvoiceNo)` counts invoices/orders, not transaction rows. A single order may contain multiple lines (e.g., different StockCodes), each a separate row in the table.
- **Zero-price lines:** UnitPrice <= 0 flagged as `TransactionType = 'zero_price'`. Excluded from gross sales and net revenue; reported separately as £-22,124.12. This is the intentional discrepancy between Phase 3 (which included these adjustments in all signed transaction amounts) and Phase 4 (which reports it separately while keeping net revenue = sale + cancelled).