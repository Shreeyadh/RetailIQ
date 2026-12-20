# RetailIQ Data Dictionary

## cleaned_retail.csv

| Column | Type | Description | Example |
|--------|------|-------------|---------|
| InvoiceNo | String | Invoice number. Starts with 'C' for cancellations. | 536365, C536365 |
| StockCode | String | Product code, uppercase, trimmed. | 85123A, 22752 |
| Description | String | Product description, trimmed. Recovered from StockCode where missing. | WHITE HANGING HEART T-LIGHT HOLDER |
| Quantity | Integer | Number of items. Positive = sale, Negative = return. | 6, -2 |
| InvoiceDate | DateTime | ISO 8601 format: YYYY-MM-DD HH:MM:SS. | 2010-12-01 08:26:00 |
| UnitPrice | Float | Price per unit in GBP (£). Zero/negative flagged. | 2.55, 0.00 |
| CustomerID | Integer | Unique customer ID. Empty if missing (guest checkout). | 17850 |
| Country | String | Customer country, standardized title case. | United Kingdom, France |
| LineAmount | Float | Quantity × UnitPrice, rounded to 2 decimals. Negative for returns. | 15.30, -5.10 |
| TransactionType | String | Classification: sale, return, cancelled, zero_price, adjustment, invalid_price, invalid_quantity | sale |
| IsCancellation | String | 'Yes' if InvoiceNo starts with C/c, else 'No' | No |
| DescriptionRecovered | String | 'Yes' if description was filled from StockCode lookup, else 'No' | No |

## excluded_records.csv

| Column | Type | Description |
|--------|------|-------------|
| OriginalRow | Integer | Row number in original Excel (1-indexed, header=row 1) |
| ExclusionReason | String | Reason for exclusion (currently only 'Exact duplicate') |
| InvoiceNo...Country | Mixed | Original values from the 8 source columns |

## TransactionType Values

| Value | Meaning | Analytical Use |
|-------|---------|----------------|
| sale | Normal purchase (qty > 0, price > 0) | Include in gross revenue, LTV, product performance |
| return | Customer return (qty < 0, price > 0) | Track separately if present; excluded from the final net revenue KPI |
| cancelled | Invoice cancelled (InvoiceNo starts with C) | Exclude from gross sales; include signed value in net revenue |
| zero_price | UnitPrice <= 0 (free items, errors) | Exclude from revenue; investigate separately |
| adjustment | Other (qty = 0, etc.) | Review manually |
| invalid_price | Missing UnitPrice | Data quality issue |
| invalid_quantity | Missing Quantity | Data quality issue |

## Key Analytical Guidance

### Revenue Analysis
- Gross sales: `TransactionType = 'sale'`
- Net revenue: `sale + cancelled` using signed LineAmount
- Cancelled: Reduce net revenue using negative LineAmount
- Non-positive price: Exclude from net revenue; track separately

### Customer Segmentation
- Filter `WHERE CustomerID IS NOT NULL`
- 24.9% of rows have no CustomerID (guest checkouts)

### Date Range
- Data spans: 2010-12-01 to 2011-12-09 (~13 months)
