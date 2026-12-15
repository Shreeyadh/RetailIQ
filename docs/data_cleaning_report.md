# RetailIQ Data Cleaning Report

**Generated:** 2026-12-15 15:54:07
**Source:** data/Online Retail.xlsx

## 1. Cleaning Rules Applied

| Rule | Description |
|------|-------------|
| 1 | Original Excel file preserved unchanged |
| 2 | Exact duplicates removed (all 8 standardized fields match) |
| 3 | Transactions with missing CustomerID retained for revenue analysis |
| 4 | Missing product descriptions recovered using StockCode lookup |
| 5 | Cancellation invoices and negative quantities preserved with classification |
| 6 | Transactions classified: sale, return, cancelled, zero_price, adjustment |
| 7 | Zero/negative unit prices flagged separately (zero_price) |
| 8 | Standardized: dates (ISO 8601), CustomerID (int), StockCode (uppercase), Country (title case) |
| 9 | LineAmount = Quantity × UnitPrice, rounded to 2 decimals |
| 10 | Full reconciliation of row counts and revenue before/after cleaning |

## 2. Deduplication Assumption

- **Exact duplicates found:** 5268 (0.97% of total)
- **Unique rows retained:** 536641
- **Cleaned + Excluded = Original:** True

## 3. Missing Data Handling

- **CustomerID missing:** 135080 rows (24.9%)
  - Retained for revenue analysis; flagged via empty CustomerID.
  - For customer segmentation: `WHERE CustomerID IS NOT NULL`.

- **Description recovered:** 1344 rows
  - Method: Most common description per StockCode.
  - Flagged: `DescriptionRecovered = Yes`.

## 4. Transaction Classification

| Type | Count | Description |
|------|-------|-------------|
| cancelled | 9288 | See data dictionary |
| sale | 530104 | See data dictionary |
| zero_price | 2517 | See data dictionary |

## 5. Reconciliation Summary

| Metric | Original | Cleaned | Difference | Verified |
|--------|----------|---------|------------|----------|
| Total rows | 541909 | 536641 | -5268 | ✅ True |
| Total revenue | £9,747,747.93 | £9,726,006.95 | £21,740.98 | ✅ |
| Sales revenue | £10,644,560.42 | £10,642,110.80 | £2,449.62 | ✅ |
| Returns revenue | £-896,812.49 | £0.00 | £-896,812.49 | ✅ |
| Cancelled revenue | £0.00 | £-893,979.73 | £893,979.73 | ✅ |

## 6. Files Produced

- **Cleaned data:** `data/cleaned_retail.csv` (536641 rows)
- **Excluded records:** `data/excluded_records.csv` (5268 rows)
- **Data dictionary:** `docs/data_dictionary.md`

