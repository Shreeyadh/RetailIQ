"""
RetailIQ Phase 4 — Advanced SQL Business Analysis
Script: scripts/run_sql_analysis.py

Executes all Phase 4 SQL analysis files against data/retailiq.db
and saves EACH query result as a separate, descriptively named CSV file
inside data/sql_results/.

Read-only operation: no INSERT/UPDATE/DELETE on the source database.
Output: data/sql_results/<analysis_file>_query<N>.csv for each SELECT statement.

Key implementation detail: sqlite3 executes one statement at a time.
This script splits multi-statement SQL on semicolons and executes
each statement separately, collecting and saving EVERY result set —
not just the last one.
"""

import csv
import sqlite3
from pathlib import Path
from urllib.parse import quote

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
SCRIPT_DIR = Path(__file__).parent      # scripts/
PROJECT_ROOT = SCRIPT_DIR.parent        # RetailIQ root
DB_FILE = PROJECT_ROOT / "data" / "retailiq.db"
SQL_DIR = PROJECT_ROOT / "sql"
RESULTS_DIR = PROJECT_ROOT / "data" / "sql_results"

# Ensure results directory exists
RESULTS_DIR.mkdir(parents=True, exist_ok=True)

# Build a read-only SQLite URI — the source database is never modified
db_uri = "file:" + quote(str(DB_FILE), safe=":/") + "?mode=ro"


def split_sql_statements(sql_text):
    """Split SQL text into individual statements on semicolons.

    SQL-aware: does NOT split on semicolons that appear inside
    single-quoted string literals, '--' line comments, or '/* */'
    block comments. CTEs (WITH ... SELECT) remain intact as a single
    statement because they contain no semicolons until the final
    SELECT terminates.

    Filters out empty statements and strips whitespace.
    """
    statements = []
    current = []
    i = 0
    n = len(sql_text)
    in_single_string = False   # inside '...'
    in_line_comment = False    # inside -- ... (to end of line)
    in_block_comment = False   # inside /* ... */

    while i < n:
        ch = sql_text[i]
        nxt = sql_text[i + 1] if i + 1 < n else ""

        if in_line_comment:
            current.append(ch)
            if ch == "\n":
                in_line_comment = False
            i += 1
            continue

        if in_block_comment:
            current.append(ch)
            if ch == "*" and nxt == "/":
                current.append("/")
                i += 2
                in_block_comment = False
                continue
            i += 1
            continue

        if in_single_string:
            current.append(ch)
            if ch == "'":
                # Escaped quote: two single quotes in a row = one literal quote
                if nxt == "'":
                    current.append("'")
                    i += 2
                    continue
                in_single_string = False
            i += 1
            continue

        # Not in string or comment — check for comment/string starts and statement end
        if ch == "-" and nxt == "-":
            current.append(ch)
            current.append(nxt)
            in_line_comment = True
            i += 2
            continue

        if ch == "/" and nxt == "*":
            current.append(ch)
            current.append(nxt)
            in_block_comment = True
            i += 2
            continue

        if ch == "'":
            current.append(ch)
            in_single_string = True
            i += 1
            continue

        if ch == ";":
            # Statement terminator (outside strings/comments)
            stmt = "".join(current).strip()
            if stmt:
                statements.append(stmt)
            current = []
            i += 1
            continue

        current.append(ch)
        i += 1

    # Handle any trailing text without a final semicolon
    stmt = "".join(current).strip()
    if stmt:
        statements.append(stmt)

    return statements


def execute_and_save(sql_filepath, csv_prefix, description=""):
    """Read a .sql file, execute it statement-by-statement, save each result set to CSV.

    Each SELECT statement's result is saved to a separate CSV file named
    <csv_prefix>_query<N>.csv where N is the 1-based statement index within
    the file. Descriptive names make it obvious which query produced which file.
    """
    sql_path = SQL_DIR / sql_filepath

    if not sql_path.exists():
        print(f"⚠ SQL file not found: {sql_path}")
        return 0

    print(f"\n▶ Executing: {sql_filepath}")
    if description:
        print(f"   {description}")

    with open(sql_path, "r", encoding="utf-8") as f:
        sql_text = f.read()

    # Split SQL into individual statements by semicolon
    statements = split_sql_statements(sql_text)

    # Read-only connection — no writes to the source database
    conn = sqlite3.connect(db_uri, uri=True)
    cur = conn.cursor()

    total_result_sets = 0

    for i, stmt in enumerate(statements):
        try:
            print(f"   Statement {i+1}: executing (len={len(stmt)})")
            cur.execute(stmt)

            # Check if this statement produced a result set (SELECT)
            if cur.description is not None:
                result_cols = [desc[0] for desc in cur.description]
                result_rows = cur.fetchall()

                csv_filename = f"{csv_prefix}_query{i+1:02d}.csv"
                csv_path = RESULTS_DIR / csv_filename

                with open(csv_path, "w", encoding="utf-8", newline="") as f:
                    writer = csv.writer(f)
                    writer.writerow(result_cols)
                    writer.writerows(result_rows)

                print(f"   ✅ Result set captured: {len(result_rows)} rows, {len(result_cols)} columns")
                print(f"   ✅ Saved to {csv_filename}")
                total_result_sets += 1
            else:
                # No result set (DDL, etc.)
                conn.commit()
                print(f"   ℹ No result set from this statement.")

        except Exception as e:
            print(f"   ⚠ Statement {i+1} error: {e}")
            # Continue to next statement rather than failing entirely
            continue

    conn.close()
    print(f"   📊 Total result sets saved: {total_result_sets}")
    return total_result_sets


# ---------------------------------------------------------------------------
# Main: Run all Phase 4 SQL analysis files
# ---------------------------------------------------------------------------
def main():
    print("=" * 70)
    print("RetailIQ Phase 4 — Advanced SQL Business Analysis")
    print("=" * 70)
    print(f"Database: {DB_FILE}")
    print(f"SQL directory: {SQL_DIR}")
    print(f"Results directory: {RESULTS_DIR}")
    print(f"Connection mode: read-only (source database not modified)")
    print()

    # Map of SQL files to CSV output name prefixes and descriptions.
    # Each SELECT statement within a file gets its own CSV:
    #   <csv_prefix>_query01.csv, <csv_prefix>_query02.csv, ...
    analysis_files = [
        # Phase 4.1: Sales Analysis
        ("02_sales_analysis.sql", "sales_analysis",
         "Overall revenue summary, monthly trends, MoM growth, daily/hourly patterns"),

        # Phase 4.2: Product Analysis
        ("03_product_analysis.sql", "product_analysis",
         "Top products by revenue/units, lowest performers, revenue contribution, rankings"),

        # Phase 4.3: Customer Analysis
        ("04_customer_analysis.sql", "customer_analysis",
         "Unique customers, repeat purchase rate, top customers, frequency distribution"),

        # Phase 4.4: RFM Segmentation
        ("05_rfm_segmentation.sql", "rfm_segmentation",
         "Recency/Frequency/Monetary scores, customer segments with thresholds"),

        # Phase 4.5: Country Analysis
        ("06_country_analysis.sql", "country_analysis",
         "Revenue/orders by country, UK vs international, top international markets"),

        # Phase 4.6: Returns & Cancellation Analysis
        ("07_returns_analysis.sql", "returns_analysis",
         "Cancellation value/rate, % of gross sales, most cancelled products, monthly trends"),

        # Phase 4.7: KPI Summary
        ("08_kpi_summary.sql", "kpi_summary",
         "Executive dashboard KPIs: revenue, orders, customers, derived metrics"),
    ]

    total_result_sets = 0

    for sql_file, csv_prefix, description in analysis_files:
        count = execute_and_save(sql_file, csv_prefix, description)
        total_result_sets += count

    print("\n" + "=" * 70)
    print(f"Phase 4 analysis complete.")
    print(f"Total result sets saved across all CSVs: {total_result_sets}")
    print(f"Results located in: {RESULTS_DIR}")
    print()
    print("Generated CSV files:")
    if RESULTS_DIR.exists():
        for f in sorted(RESULTS_DIR.iterdir()):
            if f.is_file():
                print(f"  - {f.name}")
    print()
    print("Next step: Review data/sql_results/ CSVs, then generate docs/business_insights.md")


if __name__ == "__main__":
    main()