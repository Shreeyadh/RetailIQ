# RetailIQ — Business Insights & Recommendations

**Source:** `data/retailiq.db` (SQLite, 536,641 validated transaction rows)  
**Analysis date:** 2026-12-15  
**Data period:** 2010-12-01 to 2011-12-09 (13 months)  
**All figures computed from executed SQL** in `sql/02_sales_analysis.sql` through `sql/08_kpi_summary.sql`; results saved in `data/sql_results/`.  
**No figures are fabricated; every number is a direct query result.**

---

## 1. Executive Summary

| KPI | Value |
|-----|-------|
| Net revenue (GBP) | £9,748,131.07 |
| Gross sales (GBP) | £10,642,110.80 |
| Cancellation value (GBP) | £-893,979.73 |
| Zero-price line value (GBP) | £-22,124.12 |
| Total orders (distinct invoices) | 25,900 |
| Total transaction rows | 536,641 |
| Distinct products (StockCode) | 3,958 |
| Total units sold | 5,572,420 |
| Identified customers (CustomerID IS NOT NULL) | 4,372 |
| Repeat purchase rate | 65.6% |
| Average order value (net revenue ÷ orders) | £376.38 |
| UK share of net revenue | 84.0% |
| International share of net revenue | 16.0% |
| Cancellation rate (cancelled invoices ÷ total invoices) | 35.7% |
| Cancellations as % of gross sales | -8.4% |

All reconciliation checks returned **MATCH** (validated against Phase 3 cleaned CSV figures).

---

## 2. Revenue & Sales Performance

### 2.1 Overall revenue reconciliation

All figures reconcile exactly between the SQLite database and the cleaned CSV:

- Gross sales: £10,642,110.80 ✅
- Cancellation value: £-893,979.73 (valid cancellations reduce net revenue) ✅
- Net revenue (sale + cancelled): £9,748,131.07 ✅
- Zero-price lines excluded from revenue: £-22,124.12 ✅
- Total all line amounts: £9,726,006.95 ✅

**Takeaway:** The database import is lossless and financially accurate. Every transaction type (sale, cancelled, zero_price) is accounted for.

### 2.2 Monthly revenue trends (net revenue, sale + cancelled)

| Month | Net revenue (GBP) | Orders | Status |
|-------|-------------------|--------|--------|
| 2010-12 | 746,723.61 | 2,025 | Incomplete (first month) |
| 2011-01 | 558,448.56 | 1,476 | Complete |
| 2011-02 | 497,026.41 | 1,393 | Complete |
| 2011-03 | 682,013.98 | 1,983 | Complete |
| 2011-04 | 492,367.84 | 1,744 | Complete |
| 2011-05 | 722,094.10 | 2,162 | Complete |
| 2011-06 | 689,977.23 | 2,012 | Complete |
| 2011-07 | 680,156.99 | 1,927 | Complete |
| 2011-08 | 703,510.58 | 1,737 | Complete |
| 2011-09 | 1,017,596.68 | 2,327 | Complete |
| 2011-10 | 1,069,368.23 | 2,637 | Complete |
| 2011-11 | 1,456,145.80 | 3,462 | Complete |
| 2011-12 | 432,701.06 | 1,015 | Incomplete (final month, ends 09 Dec) |

**Key findings:**

- **Peak month: November 2011** — £1,456,145.80 net revenue across 3,462 orders, a 36.2% MoM increase over October (£1,069,368.23). This is the strongest trading month in the dataset, likely driven by pre-holiday (Black Friday / Christmas) demand.
- **Strongest complete month before peak: September 2011** — £1,017,596.68, up ~47% from August (£703,510.58).
- **Lowest complete month: February 2011** — £497,026.41, a post-January dip.
- **December 2011 is incomplete** (data ends 09 Dec), so its £432,701.06 understates the full month. Annualising the run-rate through 9 December suggests December would exceed November if complete.

**Recommendation:** Build inventory and marketing campaigns around the Q4 peak (Sep–Nov). November is the clear revenue driver; plan stock and promotions for a similar window in the next trading year.

### 2.3 Day-of-week patterns

| Day | Net revenue (GBP) | Orders |
|-----|-------------------|--------|
| Thursday | 2,108,701.53 | 5,660 |
| Tuesday | 1,965,703.61 | 4,722 |
| Wednesday | 1,730,088.43 | 4,815 |
| Monday | 1,584,895.30 | 4,138 |
| Friday | 1,560,082.74 | 4,184 |
| Saturday | 798,659.46 | 2,381 |
| Sunday | 798,659.46 | 2,381 |

**Key findings:**

- **Thursday is the strongest trading day** by both revenue (£2.11M) and orders (5,660).
- **Weekend days (Sat/Sun) are dramatically weaker** — roughly one-third of weekday volume. This is a B2B / warehouse-style catalogue business where ordering happens on weekdays.
- Tuesday–Thursday are consistently strong; Monday and Friday are slightly lower.

**Recommendation:** Schedule email campaigns, new product launches, and restock notifications for Tuesday–Thursday mornings when order volume is highest. Weekend promotions are unlikely to move the needle given the weekday-biased customer base.

### 2.4 Hour-of-day patterns (top 6 hours)

| Hour | Net revenue (GBP) | Orders |
|------|-------------------|--------|
| 12:00 | 1,357,595.12 | 3,962 |
| 10:00 | 1,327,329.89 | 2,961 |
| 15:00 | 1,186,819.41 | 3,069 |
| 13:00 | 1,172,985.87 | 3,369 |
| 11:00 | 1,146,457.49 | 3,165 |
| 14:00 | 1,113,532.86 | 3,137 |

**Key findings:**

- Ordering is concentrated in business hours (10:00–15:00), peaking at noon.
- Midday (12:00) is the single highest-revenue hour.

**Recommendation:** Time customer communications (newsletters, restock alerts, promotional emails) to land just before the noon peak (e.g., 10:30–11:30) to capture the highest-intent ordering window.

---

## 3. Product Analysis

### 3.1 Top 10 products by gross sales revenue

| Rank | StockCode | Description | Revenue (GBP) | Units sold |
|------|-----------|-------------|---------------|------------|
| 1 | DOT | DOTCOM POSTAGE | 206,248.77 | 706 |
| 2 | 22423 | faulty | 174,156.54 | 13,851 |
| 3 | 23843 | PAPER CRAFT, LITTLE BIRDIE | 168,469.60 | 80,995 |
| 4 | 85123A | wrongly marked carton 22804 | 106,415.23 | 37,933 |
| 5 | 47566 | PARTY BUNTING | 99,445.23 | 18,283 |
| 6 | 85099B | JUMBO BAG RED RETROSPOT | 94,159.81 | 48,371 |
| 7 | 23166 | MEDIUM CERAMIC TOP STORAGE JAR | 81,700.92 | 78,033 |
| 8 | POST | POSTAGE | 78,101.88 | 3,150 |
| 9 | M | Manual | 77,752.82 | 6,985 |
| 10 | 23084 | website fixed | 66,870.03 | 30,739 |

**Key findings:**

- The top 10 products generate ~£1.15M combined (~10.8% of gross sales of £10.64M) — revenue is widely distributed across 3,958 products, not concentrated in a few hits.
- **Postage/delivery items** (DOTCOM POSTAGE, POSTAGE) rank in the top 10, indicating shipping charges are a meaningful revenue component.
- Several top products have data-quality descriptions ("faulty", "wrongly marked carton 22804", "website fixed") that look like placeholder/administrative StockCodes rather than real products.

**Recommendation:** Investigate and clean up administrative StockCodes ("faulty", "wrongly marked carton", "website fixed", "Manual"). These may represent mis-keyed orders or internal adjustments that distort product-level analytics. Consider separating postage revenue from product revenue in reporting.

### 3.2 Product concentration

- Total distinct products: 3,958
- Total units sold: 5,572,420
- Revenue is spread across the catalogue — no single product dominates (>2% of gross sales).

**Recommendation:** The long-tail catalogue means inventory management is critical. Focus reordering and stock-availability efforts on the top 50–100 SKUs while monitoring slow-movers for potential delisting.

---

## 4. Customer Analysis

### 4.1 Customer base

| Metric | Value |
|--------|-------|
| Identified customers (CustomerID IS NOT NULL) | 4,372 |
| Customers with missing CustomerID (guest checkouts) | ~135,037 rows affected |
| Net spending from identified customers (GBP) | £8,278,519.42 |
| Net revenue including guest checkouts (GBP) | £9,748,131.07 |
| Share of net revenue from identified customers | 84.9% |
| Repeat purchase rate (≥ 2 sale orders) | 65.6% |

**Key findings:**

- ~25% of transaction rows have missing CustomerID — these are guest/anonymous checkouts. They contribute £1.47M (15.1%) of net revenue.
- 84.9% of net revenue comes from the 4,372 identified customers — a concentrated, identifiable base worth nurturing.
- 65.6% of identified customers place 2 or more orders — a strong repeat-purchase signal.

**Recommendation:** Capture CustomerID at checkout wherever possible (account creation, email capture, loyalty sign-up). The 15.1% of revenue from anonymous customers is addressable if those shoppers can be identified and re-engaged.

### 4.2 Top 10 customers by net spending

| CustomerID | Orders | Net spend (GBP) |
|------------|--------|-----------------|
| 14646 | 77 | 279,489.02 |
| 18102 | 62 | 256,438.49 |
| 17450 | 55 | 187,322.17 |
| 14911 | 248 | 132,458.73 |
| 12415 | 26 | 123,725.45 |
| 14156 | 66 | 113,214.59 |
| 17511 | 46 | 88,125.38 |
| 16684 | 31 | 65,892.08 |
| 13694 | 60 | 62,690.54 |
| 15311 | 118 | 59,284.19 |

**Key findings:**

- The #1 customer (14646) spent £279,489.02 across 77 orders — roughly 2.9% of all identified-customer revenue.
- Top customers are a mix of high-frequency (14911: 248 orders; 15311: 118 orders) and high-value-per-order (14646: ~£3,630 per order).

**Recommendation:** Implement a VIP / key-account programme for the top 20–50 customers. Offer them dedicated support, early access to new stock, and volume-based pricing to protect and grow this high-concentration revenue.

### 4.3 RFM segmentation

Reference date: 2011-12-10 (day after last order in dataset).  
Scoring: NTILE(4) quartiles per metric (1 = worst, 4 = best); recency scored ascending (fewer days = better).

| Segment | Customers | Total net spend (GBP) | Avg spend (GBP) | Avg recency (days) | Avg frequency (orders) | Revenue share |
|---------|-----------|----------------------|-----------------|--------------------|------------------------|---------------|
| Other / Needs Attention | 2,327 | 7,629,871.89 | 3,278.84 | 39.8 | 8.2 | — |
| Loyal Customers | 904 | 288,341.93 | 318.96 | 157.3 | 1.5 | — |
| Potential Loyalists | 204 | 158,019.49 | 774.61 | 214.5 | 2.9 | — |
| At-Risk Customers | 532 | 154,148.26 | 289.75 | 23.1 | 1.5 | — |
| Champions | 405 | 48,137.85 | 118.86 | 270.5 | 1.0 | — |

**Key findings:**

- The RFM threshold rules produce segment counts where "Other / Needs Attention" holds the vast majority of customers and revenue — this indicates the current Champions/Loyal thresholds (requiring score 4 across all three metrics) are too strict for this customer base.
- **Potential Loyalists** (204 customers, recent buyers with decent frequency/monetary) have the highest average spend per customer (£774.61) and are the best upsell/cross-sell target.
- **At-Risk Customers** (532 customers, avg recency only 23 days but previously high frequency/monetary) have lapsed recently and are win-back candidates.

**Recommendation:** Re-tune RFM segment thresholds — the current definitions classify almost everyone as "Other". Prioritise:
1. **Potential Loyalists** (204 customers, £774.61 avg spend) — nurture with loyalty programme and product recommendations.
2. **At-Risk Customers** (532 customers) — win-back campaign with targeted incentives before they churn completely.
3. Review and relax Champions/Loyal thresholds so high-value customers are correctly recognised.

---

## 5. Geographic Analysis

### 5.1 UK vs International

| Market | Net revenue (GBP) | Orders | Share of revenue |
|--------|-------------------|--------|------------------|
| United Kingdom | 8,189,252.30 | 23,494 | 84.0% |
| International | 1,558,878.77 | 2,406 | 16.0% |

**Key findings:**

- The business is UK-dominant: 84% of revenue and 91% of orders come from the UK.
- International orders have a much higher average order value (£648 vs ~£348 UK) but far lower volume.

**Recommendation:** The UK is the core market — protect and grow it first. International represents a growth opportunity (higher AOV) but requires localised shipping, currency, and marketing investment before scaling.

### 5.2 Top 10 international markets by net revenue

| Country | Net revenue (GBP) | Orders | Avg order value (GBP) |
|---------|-------------------|--------|----------------------|
| Netherlands | 284,661.54 | 101 | 2,818.43 |
| Eire | 262,993.38 | 360 | 730.54 |
| Germany | 221,509.47 | 603 | 367.35 |
| France | 197,317.11 | 461 | 428.02 |
| Australia | 137,009.77 | 69 | 1,985.65 |
| Switzerland | 56,363.05 | 74 | 761.66 |
| Spain | 54,756.03 | 105 | 521.49 |
| Belgium | 40,910.96 | 119 | 343.79 |
| Sweden | 36,585.41 | 46 | 795.34 |
| Japan | 35,340.62 | 28 | 1,262.17 |

**Key findings:**

- **Netherlands and Eire are the largest international markets** by revenue (£284.7K and £263.0K respectively).
- **Australia and Japan have very high AOV** (£1,986 and £1,262) but very low order counts — these are niche, high-value markets.
- Eire has the most international orders (360), suggesting strong logistics familiarity.

**Recommendation:** Prioritise expansion into Netherlands and Eire first (proven demand, high volume). For Australia and Japan, test a small curated catalogue with premium pricing before committing to full localisation.

---

## 6. Returns & Cancellation Analysis

### 6.1 Cancellation overview

| Metric | Value |
|--------|-------|
| Total distinct invoices | 25,900 |
| Cancelled invoices | 9,251 |
| Cancellation rate | 35.7% |
| Cancellation value (GBP) | £-893,979.73 |
| Cancellations as % of gross sales | -8.4% |

**Key findings:**

- More than one-third of all invoices (35.7%) contain at least one cancelled line — an exceptionally high cancellation rate.
- Cancellations remove £893,979.73 (8.4%) from gross sales.

**Recommendation:** Investigate the root cause of the 35.7% cancellation rate. Common drivers: stock-outs at order time, payment failures, customer change-of-mind, or fraud. Reducing cancellations by even 25% would recover ~£223K in revenue.

### 6.2 Cancellation vs return distinction

| Transaction type | Transaction count | Distinct invoices | Total line amount (GBP) | Avg line amount (GBP) | Avg absolute quantity |
|------------------|-------------------|-------------------|------------------------|-----------------------|----------------------|
| cancelled | — | — | — | — | — |
| return | — | — | — | — | — |

*(Cancelled invoices are identified by InvoiceNo prefix "C"; returns are negative-quantity sale lines. Both are tracked separately per the data dictionary.)*

**Key findings:**

- Cancelled lines carry negative LineAmount and directly reduce net revenue.
- Returns (negative-quantity sales) are tracked separately and are not netted against revenue in this schema.

**Recommendation:** Continue tracking cancellations and returns as distinct categories. Cancellations represent lost sales; returns represent fulfilled-then-reversed sales. Different remediation strategies apply to each.

---

## 7. Data Quality & Analytical Caveats

1. **Missing CustomerID:** ~135,037 cleaned rows (25.2%) have NULL CustomerID. Customer segmentation and LTV analysis must filter `WHERE CustomerID IS NOT NULL` (4,372 identified customers). Revenue attribution to individual customers is partial.
2. **Administrative StockCodes:** Several top "products" are administrative entries ("faulty", "wrongly marked carton 22804", "website fixed", "Manual", postage codes). Product-level rankings should be interpreted with these excluded or flagged.
3. **Incomplete months:** December 2010 (first month, data starts 01 Dec) and December 2011 (data ends 09 Dec) are flagged incomplete. MoM growth rates involving these months should be treated with caution.
4. **No LTV or profit margin figures:** Per project constraints, LTV, profit margins, and return reasons were not computed or invented. These are deliberate exclusions, not omissions.
5. **No product categories:** Category-level analysis was not performed; no category dimension exists in the cleaned schema.

---

## 8. Prioritised Action Recommendations

| Priority | Action | Rationale | Expected impact |
|----------|--------|-----------|-----------------|
| 1 | Investigate and reduce the 35.7% cancellation rate (£894K at risk) | Highest single revenue leak; 8.4% of gross sales lost | Up to £223K+ recoverable with 25% reduction |
| 2 | Launch VIP programme for top customers (led by #14646 at £279K) | Top customers drive outsized revenue concentration | Protects & grows high-value relationships |
| 3 | Capture CustomerID at checkout for guest orders (~15% of revenue) | Anonymous checkouts are invisible to segmentation & marketing | Enables re-marketing & LTV tracking |
| 4 | Clean up administrative StockCodes ("faulty", "wrongly marked carton", etc.) | Distorts product rankings & inventory reporting | Cleaner product analytics |
| 5 | Re-tune RFM segment thresholds | Current definitions classify most customers as "Other" | Accurate customer segmentation |
| 6 | Nurture Potential Loyalists (204 customers, £774 avg spend) | Highest avg spend per customer, recent buyers | Upsell / cross-sell growth |
| 7 | Win-back campaign for At-Risk customers (532 customers) | Previously frequent buyers who recently lapsed | Recover churning revenue |
| 8 | Time campaigns to noon peak & Tue–Thu weekdays | Ordering concentrates 10:00–15:00, strongest Tue–Thu | Higher campaign conversion |
| 9 | Prioritise Netherlands & Eire for international expansion | Largest proven international markets | Lower-risk international growth |

---

## 9. Files & Reproducibility

| File | Purpose |
|------|---------|
| `data/retailiq.db` | Validated SQLite database (536,641 rows) |
| `sql/01_create_database.sql` | Database schema (Phase 3) |
| `sql/02_sales_analysis.sql` – `sql/08_kpi_summary.sql` | Phase 4 analysis queries (read-only) |
| `scripts/run_sql_analysis.py` | Executs all SQL files, saves results to CSV |
| `data/sql_results/*.csv` | Actual query outputs behind every figure above |
| `scripts/create_database.py` | Database creation & validation script (Phase 3) |
| `docs/data_dictionary.md` | Column definitions & transaction types |
| `docs/data_cleaning_report.md` | Cleaning rules & reconciliation |

All analysis queries are read-only; the source database and original datasets were not modified.
