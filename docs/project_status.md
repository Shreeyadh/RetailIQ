# RetailIQ Project Status

**Phase:** Phase 4 — Advanced SQL Business Analysis — Complete  
**Date:** 2026-12-15  
**Next Phase:** Power BI Dashboard Development (Phase 5) — Not started (do not begin until instructed)

---

## Completed Work

### Phase 1: Data Audit ✅
- Source: `data/Online Retail.xlsx` (541,909 rows, 8 columns)
- Report: `docs/data_quality_report.md`
- Script: `scripts/explore_data.py`
- Key findings:
  - 135,080 missing CustomerID (24.9%)
  - 1,454 missing product descriptions (0.3%)
  - 5,268 exact duplicate records (1.0%)
  - 10,624 negative quantities (returns)
  - 2,515 zero/negative unit prices (0.5%)
  - Date range: 2010-12-01 to 2011-12-09
  - 4,373 unique customers, 4,070 unique products, 38 countries

### Phase 2: Data Cleaning ✅
- Script: `scripts/clean_data.py` (openpyxl, csv, Python stdlib only)
- Original dataset preserved unchanged

---

## Validated Cleaning Statistics

| Metric | Value |
|--------|-------|
| Original row count | 541,909 |
| Cleaned row count | 536,641 |
| Excluded row count | 5,268 |
| Duplicates removed | 5,268 (0.97%) |
| Cleaned + Excluded = Original | ✅ True |

### Transaction Classification (Cleaned Dataset)

| Type | Count | Revenue Treatment |
|------|-------|-------------------|
| Sale | 524,878 | Include in gross revenue |
| Cancelled | 9,251 | Exclude from revenue; cancellation analysis |
| Zero price | 2,512 | Exclude from revenue; investigate separately |

### Revenue Summary (GBP)

| Metric | Value |
|--------|-------|
| Gross sales | £10,642,110.80 |
| Cancellation value | £-893,979.73 |
| Zero-price line amounts | £-22,124.12 |
| **All signed transaction amounts** | **£9,726,006.95** |
| Reconciliation | Gross + Cancelled + Zero-price = Net ✅ |

### Missing Data Handling

| Issue | Count | Decision |
|-------|-------|----------|
| Missing CustomerID | 135,037 in cleaned (25.2%) | Retained for revenue; excluded from customer segmentation via `WHERE CustomerID IS NOT NULL` |
| Missing description recovered | 1,344 | Recovered via StockCode lookup; flagged `DescriptionRecovered = Yes` |

## Phase 3: SQLite Database Creation & Validation ✅
- Script: `scripts/create_database.py` (Python standard library `sqlite3`, `csv`)
- Schema: `sql/01_create_database.sql`
- Database: `data/retailiq.db`
- Validation Statistics:
  - Total database rows: 536,641 (Exact match with `cleaned_retail.csv`)
  - Transaction types: 524,878 sales, 9,251 cancellations, 2,512 zero-price lines
  - Gross sales: £10,642,110.80
  - Cancellation value: £-893,979.73 (correctly reduces net revenue)
  - Zero-price line value: £-22,124.12
  - All signed transaction amounts: £9,726,006.95 (Reconciled ✅)
  - Indexes created: `InvoiceNo`, `StockCode`, `CustomerID`, `InvoiceDate`, `Country`

---

## Output Files

| File | Path | Description |
|------|------|-------------|
| Cleaning script | `scripts/clean_data.py` | Reproducible cleaning pipeline |
| Explore script | `scripts/explore_data.py` | Original data audit script |
| Cleaned data | `data/cleaned_retail.csv` | 536,641 rows with LineAmount, TransactionType, IsCancellation, DescriptionRecovered columns |
| Excluded records | `data/excluded_records.csv` | 5,268 exact duplicates with original values |
| Cleaning report | `docs/data_cleaning_report.md` | Full documentation of rules, stats, reconciliation |
| Data dictionary | `docs/data_dictionary.md` | Column definitions, analytical guidance |
| Requirements | `requirements.txt` | `openpyxl>=3.1.0` |

Original file `data/Online Retail.xlsx` was **not modified**.

---

## Cleaning Decisions Summary

1. **Original preserved** — Excel file untouched; all outputs are new files.
2. **Exact duplicates removed** (5,268) — All 8 standardized fields match; duplicates carry identical revenue so removal is safe.
3. **Missing CustomerID retained** — Kept for revenue analysis; flagged via empty field. Customer segmentation must filter `WHERE CustomerID IS NOT NULL`.
4. **Descriptions recovered** — Most common description per StockCode used for 1,344 missing rows; flagged.
5. **Cancellations preserved** — Cancellation records retained with `TransactionType = cancelled`; negative LineAmount reduces net revenue.
6. **Negative quantities preserved** — Classified as returns/cancelled, not deleted.
7. **Zero/negative prices flagged** — `TransactionType = zero_price`; excluded from revenue.
8. **Standardization** — Dates ISO 8601, CustomerID int, StockCode uppercase, Country title case, text trimmed.
9. **LineAmount** — Quantity × UnitPrice, rounded to 2 decimals.
10. **Full reconciliation** — Row counts and revenue validated before/after cleaning.

---

## Phase 4: Advanced SQL Business Analysis ✅ Complete

**Date completed:** 2026-12-15  
**Database:** `data/retailiq.db` (read-only; source database and original datasets not modified)

### Deliverables

| File | Description |
|------|-------------|
| `sql/02_sales_analysis.sql` | Revenue summary, monthly trends with completeness flags, MoM growth (LAG), daily/hourly patterns, reconciliation |
| `sql/03_product_analysis.sql` | Top/lowest products by revenue & units, revenue contribution share, RANK/DENSE_RANK/NTILE/LAG rankings, reconciliation |
| `sql/04_customer_analysis.sql` | Unique identified customers, repeat purchase rate, top 10 customers by spend, frequency distribution, reconciliation |
| `sql/05_rfm_segmentation.sql` | RFM quartile scoring (NTILE), segment assignment (Champions, Loyal, Potential Loyalists, At-Risk), threshold documentation, reconciliation |
| `sql/06_country_analysis.sql` | Revenue/orders by country, UK vs International split, top international markets |
| `sql/07_returns_analysis.sql` | Cancellation value/rate, % of gross sales, most cancelled products, monthly cancellation trends, cancellation vs return distinction |
| `sql/08_kpi_summary.sql` | Executive dashboard KPI summary: revenue, orders, customers, derived metrics, monthly/product snapshots |
| `scripts/run_sql_analysis.py` | Automated pipeline executing all SQL files statement-by-statement, saving results to `data/sql_results/` |
| `data/sql_results/*.csv` | Actual query outputs behind every figure in `docs/business_insights.md` |
| `docs/business_insights.md` | Numerical findings and actionable business recommendations |
| `docs/kpi_definitions.md` | KPI definitions, formulas and validated values — SQL conventions and revenue treatment |

### Validated Results Summary

- Net revenue: £9,748,131.07 | Gross sales: £10,642,110.80 | Cancellation value: £-893,979.73
- Total orders: 25,900 | Identified customers: 4,372 | Repeat purchase rate: 65.6%
- All reconciliation checks: MATCH
- UK share of revenue: 84.0% | International: 16.0%
- Peak month: November 2011 (£1,456,145.80) | Top day: Thursday | Top hour: 12:00

### Next Steps (Phase 5: Power BI Dashboard Development — Not started)

Do not begin until instructed. Proposed work:
- Connect Power BI to `data/retailiq.db` or `data/sql_results/`
- Build executive dashboard: revenue trends, product performance, RFM segments, geographic mix, cancellation monitoring
- Stop after dashboard development.

Original file `data/Online Retail.xlsx` was **not modified**.