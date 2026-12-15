import openpyxl
import collections

wb = openpyxl.load_workbook('data/Online Retail.xlsx')
ws = wb['Online Retail']

# Get headers - values_only=True returns values directly, not cells
for row in ws.iter_rows(min_row=1, max_row=1, values_only=True):
    headers = list(row)
    break
print("=== COLUMN NAMES AND DATA TYPES ===")
print("Headers:", headers)

# Read all rows for analysis
invoice_no = []
stock_code = []
description = []
quantity = []
invoice_date = []
unit_price = []
customer_id = []
country = []

for i, row in enumerate(ws.iter_rows(min_row=2, max_row=ws.max_row, values_only=True), start=2):
    invoice_no.append(row[0])
    stock_code.append(row[1])
    description.append(row[2])
    quantity.append(row[3])
    invoice_date.append(row[4])
    unit_price.append(row[5])
    customer_id.append(row[6])
    country.append(row[7])

total_rows = len(invoice_no)
print(f"\n=== TOTAL ROWS AND COLUMNS ===")
print(f"Total rows: {total_rows}")
print(f"Total columns: 8")
print(f"Column names: {headers}")

# Data types check
print(f"\n=== DATA TYPES ===")
print(f"InvoiceNo: sample types = {[type(x).__name__ for x in invoice_no[:5]]}")
print(f"StockCode: sample types = {[type(x).__name__ for x in stock_code[:5]]}")
print(f"Description: sample types = {[type(x).__name__ for x in description[:5]]}")
print(f"Quantity: sample types = {[type(x).__name__ for x in quantity[:5]]}")
print(f"InvoiceDate: sample types = {[type(x).__name__ for x in invoice_date[:5]]}")
print(f"UnitPrice: sample types = {[type(x).__name__ for x in unit_price[:5]]}")
print(f"CustomerID: sample types = {[type(x).__name__ for x in customer_id[:5]]}")
print(f"Country: sample types = {[type(x).__name__ for x in country[:5]]}")

# Missing values
print(f"\n=== MISSING VALUES ===")
missing_counts = []
for col_name, col_data in zip(headers, [invoice_no, stock_code, description, quantity, invoice_date, unit_price, customer_id, country]):
    missing = sum(1 for x in col_data if x is None)
    missing_counts.append(missing)
    print(f"  {col_name}: {missing} missing out of {total_rows}")

# Duplicate records
print(f"\n=== DUPLICATE RECORDS ===")
row_tuples = list(zip(invoice_no, stock_code, description, quantity, invoice_date, unit_price, customer_id, country))
duplicates = total_rows - len(set(row_tuples))
print(f"Total unique rows: {len(set(row_tuples))}")
print(f"Duplicate records: {duplicates}")

# Negative quantities
print(f"\n=== NEGATIVE QUANTITIES ===")
neg_qty = sum(1 for q in quantity if q is not None and q < 0)
print(f"Negative quantities: {neg_qty}")

# Cancellation invoices (typically InvoiceNo starting with 'c')
print(f"\n=== CANCELLATION INVOICES ===")
cancellation = sum(1 for inv in invoice_no if isinstance(inv, str) and inv.startswith('c'))
print(f"Cancellation invoices (starting with 'c'): {cancellation}")

# Invalid or zero unit prices
print(f"\n=== INVALID/ZERO UNIT PRICES ===")
invalid_price = sum(1 for p in unit_price if p is None or p == 0)
print(f"Invalid/zero unit prices: {invalid_price}")
valid_prices = [p for p in unit_price if p is not None and p > 0]
if valid_prices:
    print(f"Unit price range: {min(valid_prices)} - {max(valid_prices)}")

# Unique customers, products, countries
print(f"\n=== UNIQUE CUSTOMERS, PRODUCTS AND COUNTRIES ===")
unique_customers = len(set(customer_id))
unique_products = len(set(stock_code))
unique_countries = len(set(country))
print(f"Unique customers: {unique_customers}")
print(f"Unique products (StockCode): {unique_products}")
print(f"Unique countries: {unique_countries}")

# Transaction date range
print(f"\n=== TRANSACTION DATE RANGE ===")
dates = [d for d in invoice_date if d is not None]
min_date = min(dates)
max_date = max(dates)
print(f"Min date: {min_date}")
print(f"Max date: {max_date}")
print(f"Date range: {min_date} to {max_date}")

# Save results to use later
results = {
    "total_rows": total_rows,
    "headers": headers,
    "missing_counts": dict(zip(headers, missing_counts)),
    "duplicates": duplicates,
    "neg_qty": neg_qty,
    "cancellation": cancellation,
    "invalid_price": invalid_price,
    "unique_customers": unique_customers,
    "unique_products": unique_products,
    "unique_countries": unique_countries,
    "min_date": str(min_date),
    "max_date": str(max_date),
}

with open('docs/data_quality_report.md', 'w') as f:
    f.write("# RetailIQ Data Quality Report\n\n")
    f.write(f"- **Total rows:** {total_rows}\n")
    f.write(f"- **Total columns:** 8\n")
    f.write(f"- **Column names:** {', '.join(headers)}\n\n")

    f.write("## Missing Values\n")
    for col, count in zip(headers, missing_counts):
        f.write(f"- **{col}**: {count} missing ({count/total_rows*100:.1f}%)\n")
    f.write("\n")

    f.write("## Duplicate Records\n")
    f.write(f"- **Duplicate records:** {duplicates} out of {total_rows} ({duplicates/total_rows*100:.1f}%)\n\n")

    f.write("## Negative Quantities\n")
    f.write(f"- **Negative quantities:** {neg_qty}\n\n")

    f.write("## Cancellation Invoices\n")
    f.write(f"- **Cancellation invoices:** {cancellation} (Invoices starting with 'c')\n\n")

    f.write("## Invalid/Zero Unit Prices\n")
    f.write(f"- **Invalid/zero unit prices:** {invalid_price}\n\n")

    f.write("## Unique Values\n")
    f.write(f"- **Unique customers:** {unique_customers}\n")
    f.write(f"- **Unique products (StockCode):** {unique_products}\n")
    f.write(f"- **Unique countries:** {unique_countries}\n\n")

    f.write("## Transaction Date Range\n")
    f.write(f"- **Min date:** {min_date}\n")
    f.write(f"- **Max date:** {max_date}\n")
    f.write(f"- **Date range:** {min_date} to {max_date}\n")

print("\n\nData audit complete. Report saved to docs/data_quality_report.md")