"""
RetailIQ Database Creation — Phase 3
Script: scripts/create_database.py

Creates data/retailiq.db from data/cleaned_retail.csv using Python's
built-in sqlite3 library.

Key behaviors:
- Imports cleaned_retail.csv into a transactions table (see sql/01_create_database.sql).
- Empty CustomerID values are stored as SQL NULL.
- Preserves sales, cancellations and other transaction classifications.
- Creates indexes on InvoiceNo, StockCode, CustomerID, InvoiceDate and Country.
- Validates that the imported row count matches the cleaned CSV.
- Reconciles gross sales, cancellation value and net revenue.
- Documents other adjustments and excluded transactions separately.
- Does NOT modify data/cleaned_retail.csv or data/Online Retail.xlsx.
"""

import csv
import os
import sqlite3
from decimal import Decimal, ROUND_HALF_UP

# ---------------------------------------------------------------------------
# Configuration (resolve relative to this script's location)
# ---------------------------------------------------------------------------
HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT_ROOT = os.path.abspath(os.path.join(HERE, os.pardir))

SCHEMA_FILE      = os.path.join(PROJECT_ROOT, "sql", "01_create_database.sql")
CLEANED_CSV      = os.path.join(PROJECT_ROOT, "data", "cleaned_retail.csv")
DATABASE_FILE    = os.path.join(PROJECT_ROOT, "data", "retailiq.db")
EXCLUDED_CSV     = os.path.join(PROJECT_ROOT, "data", "excluded_records.csv")


def read_schema(schema_path):
    with open(schema_path, "r", encoding="utf-8") as f:
        return f.read()


def count_csv_rows(csv_path):
    """Return (data_row_count, header_list)."""
    with open(csv_path, "r", encoding="utf-8", newline="") as f:
        reader = csv.reader(f)
        header = next(reader)
        count = sum(1 for _ in reader)
    return count, header


def parse_money(value):
    """Parse a money string into a float, treating empty as None."""
    if value is None or str(value).strip() == "":
        return None
    return float(str(value).strip())


def parse_int(value):
    """Parse an int string into an int, treating empty as None (SQL NULL)."""
    if value is None or str(value).strip() == "":
        return None
    return int(str(value).strip())


def import_data(conn, csv_path):
    """Insert rows from cleaned_retail.csv into the transactions table.

    Empty CustomerID values become SQL NULL.
    Returns the number of rows inserted.
    """
    insert_sql = """
        INSERT INTO transactions (
            InvoiceNo, StockCode, Description, Quantity, InvoiceDate,
            UnitPrice, CustomerID, Country, LineAmount,
            TransactionType, IsCancellation, DescriptionRecovered
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    """

    rows_inserted = 0
    with open(csv_path, "r", encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        batch = []
        batch_size = 10000
        for row in reader:
            batch.append((
                row.get("InvoiceNo"),
                row.get("StockCode"),
                row.get("Description"),
                parse_int(row.get("Quantity")),
                row.get("InvoiceDate"),
                parse_money(row.get("UnitPrice")),
                parse_int(row.get("CustomerID")),  # empty -> NULL
                row.get("Country"),
                parse_money(row.get("LineAmount")),
                row.get("TransactionType"),
                row.get("IsCancellation"),
                row.get("DescriptionRecovered"),
            ))
            if len(batch) >= batch_size:
                conn.executemany(insert_sql, batch)
                rows_inserted += len(batch)
                batch = []
        if batch:
            conn.executemany(insert_sql, batch)
            rows_inserted += len(batch)

    return rows_inserted


def reconcile(conn):
    """Reconcile gross sales, cancellation value and net revenue.

    Returns a dict of validation statistics.
    """
    cur = conn.cursor()

    # Row counts by transaction type
    type_counts = {}
    for txn_type, count in cur.execute(
        "SELECT TransactionType, COUNT(*) FROM transactions GROUP BY TransactionType"
    ):
        type_counts[txn_type] = count

    # Gross sales revenue (TransactionType = 'sale')
    gross_sales = cur.execute(
        "SELECT COALESCE(SUM(LineAmount), 0) FROM transactions WHERE TransactionType = 'sale'"
    ).fetchone()[0] or 0.0

    # Cancellation value (TransactionType = 'cancelled'; negative LineAmount)
    cancellation_value = cur.execute(
        "SELECT COALESCE(SUM(LineAmount), 0) FROM transactions WHERE TransactionType = 'cancelled'"
    ).fetchone()[0] or 0.0

    # Zero-price value
    zero_price_value = cur.execute(
        "SELECT COALESCE(SUM(LineAmount), 0) FROM transactions WHERE TransactionType = 'zero_price'"
    ).fetchone()[0] or 0.0

    # Net revenue = gross sales + cancellation value (cancelled lines carry
    # negative LineAmount, so they reduce net revenue)
    net_revenue = gross_sales + cancellation_value

    # Validation: gross + cancelled + zero_price should equal net (all included lines)
    total_all_lines = cur.execute("SELECT COALESCE(SUM(LineAmount), 0) FROM transactions").fetchone()[0] or 0.0

    # Excluded records count
    excluded_count = 0
    excluded_rows = 0
    if os.path.exists(EXCLUDED_CSV):
        excluded_count, _ = count_csv_rows(EXCLUDED_CSV)
        excluded_rows = excluded_count

    return {
        "type_counts": type_counts,
        "gross_sales": round(gross_sales, 2),
        "cancellation_value": round(cancellation_value, 2),
        "zero_price_value": round(zero_price_value, 2),
        "net_revenue": round(net_revenue, 2),
        "total_all_lines": round(total_all_lines, 2),
        "reconciliation_ok": abs((gross_sales + cancellation_value + zero_price_value) - total_all_lines) < 0.01,
        "excluded_count": excluded_rows,
    }


def main():
    print("=" * 60)
    print("RetailIQ Database Creation - Phase 3")
    print("=" * 60)

    # --- Read schema ---
    print(f"\n[1/6] Reading schema from {SCHEMA_FILE} ...")
    schema_sql = read_schema(SCHEMA_FILE)

    # --- Count source CSV rows ---
    print(f"\n[2/6] Counting rows in {CLEANED_CSV} ...")
    source_row_count, header = count_csv_rows(CLEANED_CSV)
    print(f"    Source CSV rows: {source_row_count:,}")
    print(f"    Columns: {', '.join(header)}")

    # --- Create database ---
    print(f"\n[3/6] Creating database {DATABASE_FILE} ...")
    if os.path.exists(DATABASE_FILE):
        os.remove(DATABASE_FILE)
        print(f"    Removed existing database file.")

    conn = sqlite3.connect(DATABASE_FILE)
    try:
        conn.executescript(schema_sql)
        print("    Schema applied (transactions table + 5 indexes).")

        # --- Import data ---
        print(f"\n[4/6] Importing data from {CLEANED_CSV} ...")
        inserted = import_data(conn, CLEANED_CSV)
        conn.commit()
        print(f"    Rows inserted: {inserted:,}")

        # --- Validate row count ---
        print(f"\n[5/6] Validating row count ...")
        db_row_count = conn.execute("SELECT COUNT(*) FROM transactions").fetchone()[0]
        print(f"    Database row count: {db_row_count:,}")
        print(f"    Source CSV row count: {source_row_count:,}")
        row_count_match = db_row_count == source_row_count
        print(f"    Row count matches: {row_count_match}")
        if not row_count_match:
            raise SystemExit(
                f"Row count mismatch: database has {db_row_count:,} rows, "
                f"but CSV has {source_row_count:,} rows."
            )

        # --- Reconcile revenue ---
        print(f"\n[6/6] Reconciling revenue ...")
        stats = reconcile(conn)

        print("\n" + "-" * 60)
        print("VALIDATION STATISTICS")
        print("-" * 60)
        print(f"  Source CSV rows          : {source_row_count:,}")
        print(f"  Database rows            : {db_row_count:,}")
        print(f"  Row count match          : {row_count_match}")
        print()
        print("  Transaction type counts  :")
        for txn_type in sorted(stats["type_counts"]):
            print(f"    - {txn_type:<15} {stats['type_counts'][txn_type]:,}")
        print()
        print(f"  Gross sales (sale)       : £{stats['gross_sales']:>15,.2f}")
        print(f"  Cancellation value       : £{stats['cancellation_value']:>15,.2f}")
        print(f"  Zero-price value         : £{stats['zero_price_value']:>15,.2f}")
        print(f"  Net revenue (net)        : £{stats['net_revenue']:>15,.2f}")
        print(f"  Total all line amounts   : £{stats['total_all_lines']:>15,.2f}")
        print(f"  Reconciliation OK        : {stats['reconciliation_ok']}")
        print()
        print("  Other adjustments        :")
        print(f"    Excluded records (excluded_records.csv): {stats['excluded_count']:,}")
        print("    - Exact duplicates removed during cleaning (see docs/data_cleaning_report.md)")
        print("    - Zero-price transactions excluded from net revenue; flagged for investigation")
        print("    - Cancelled invoices excluded from net revenue; retained for cancellation analysis")
        print("-" * 60)

        # Verify cancellations reduce net revenue
        if stats["cancellation_value"] < 0:
            print("\n  ✅ Valid cancellations reduce net revenue (cancellation value < 0).")
        else:
            print("\n  ⚠️  Warning: cancellation value is not negative.")

        conn.commit()
    finally:
        conn.close()

    print(f"\nDatabase created successfully: {DATABASE_FILE}")


if __name__ == "__main__":
    main()
