# RetailIQ | Retail Sales & Business Intelligence

An end-to-end retail analytics project using Python, SQL, Excel, Power BI and DAX to transform transaction data into actionable business insights.

## Key Performance Indicators

| Metric | Result |
|---|---:|
| Original transactions | 541,909 |
| Cleaned transactions | 536,641 |
| Gross sales | GBP 10,642,110.80 |
| Net revenue | GBP 9,748,131.07 |
| Sales orders | 19,960 |
| Identified customers | 4,372 |
| Purchasing customers | 4,338 |
| Repeat customers | 2,845 |
| Repeat purchase rate | 65.58% |
| Cancellation value | GBP 893,979.73 |
| Cancellation value rate | 8.40% |

## Tools and Technologies

- Python and openpyxl
- SQL and SQLite
- Microsoft Excel and Power Query
- Power BI and DAX
- Git and GitHub

## Power BI Dashboard

### Executive Overview

![Executive Overview](screenshots/01_executive_overview.png)

### Product Performance

![Product Performance](screenshots/02_product_performance.png)

### Customer Analytics

![Customer Analytics](screenshots/03_customer_analytics.png)

### Returns and Cancellations

![Returns and Cancellations](screenshots/04_returns_cancellations.png)

[Download Power BI Dashboard](dashboard/RetailIQ.pbix)

## Excel Sales Analysis

- Monthly gross sales and cancellations
- Top 10 countries by net revenue
- Top 10 products by net revenue
- Power Query and Data Model integration
- PivotTables and PivotCharts
- Revenue reconciliation against Power BI

[Download Excel Workbook](dashboard/RetailIQ_Excel.xlsx)

## Key Business Insights

- The United Kingdom contributed approximately 84% of net revenue.
- November 2011 was the strongest month for net revenue.
- 65.58% of purchasing customers made repeat purchases.
- RFM analysis identified 454 Champions, representing 10.38% of identified customers and 54.11% of reported customer net spending.
- Regency Cakestand 3 Tier generated GBP 164,459.49 in net revenue.
- Cancellations represented 8.40% of gross sales value.

## Project Structure

- dashboard/ - Power BI and Excel workbooks
- docs/ - Data quality and analytical documentation
- scripts/ - Python data processing scripts
- sql/ - SQL business analysis queries
- screenshots/ - Power BI report previews

## Dataset

UCI Online Retail Dataset (2010-2011).

[Original Dataset](https://archive.ics.uci.edu/dataset/352/online-retail)

Raw datasets and the local SQLite database are excluded from version control.

## Limitations

- December 2011 contains incomplete monthly data.
- RFM segmentation represents a full-period snapshot.
- Cancellation values may include non-merchandise adjustments.
- Net revenue is calculated as gross sales minus cancellation value, excluding other transactions classified as zero_price.
- Product costs and profit margins are unavailable.
- Refreshing the workbooks may require updating local source file paths.

## Author

Shreeya Dhakal

[LinkedIn Profile](https://www.linkedin.com/in/shreeya-dhakal-5303b4195/)
