# RetailIQ Project Status

**Phase:** Data Cleaning (Phase 2) — Complete  
**Date:** 2026-12-15  
**Next Phase:** SQL Analysis (Phase 3) — Not started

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
| **Net revenue** | **£9,726,006.95** |
| Reconciliation | Gross + Cancelled + Zero-price = Net ✅ |

### Missing Data Handling

| Issue | Count | Decision |
|-------|-------|----------|
| Missing CustomerID | 135,037 in cleaned (25.2%) | Retained for revenue; excluded from customer segmentation via `WHERE CustomerID IS NOT NULL` |
| Missing description recovered | 1,344 | Recovered via StockCode lookup; flagged `DescriptionRecovered = Yes` |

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
5. **Cancellations preserved** — 9,251 cancelled invoices kept with `TransactionType = cancelled`; excluded from net revenue.
6. **Negative quantities preserved** — Classified as returns/cancelled, not deleted.
7. **Zero/negative prices flagged** — `TransactionType = zero_price`; excluded from revenue.
8. **Standardization** — Dates ISO 8601, CustomerID int, StockCode uppercase, Country title case, text trimmed.
9. **LineAmount** — Quantity × UnitPrice, rounded to 2 decimals.
10. **Full reconciliation** — Row counts and revenue validated before/after cleaning.

---

## Next Steps (Phase 3: SQL Analysis)

Not yet started. Proposed analysis:
- Connect cleaned_retail.csv to SQLite or Power BI
- Query revenue by country, product, time period
- Customer segmentation (LTV, RFM) using CustomerID IS NOT NULL
- Return rate analysis
- Cancellation patterns

Stop here — do not begin SQL analysis until instructed.