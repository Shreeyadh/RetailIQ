-- ============================================================
-- RetailIQ Database Schema — Phase 3
-- File: sql/01_create_database.sql
-- Description: Schema for the transactions table built from
--              data/cleaned_retail.csv (536,641 cleaned rows).
--              Empty CustomerID values are stored as SQL NULL.
-- ============================================================

DROP TABLE IF EXISTS transactions;

CREATE TABLE transactions (
    InvoiceNo             TEXT,
    StockCode             TEXT,
    Description           TEXT,
    Quantity              INTEGER,
    InvoiceDate           TEXT,
    UnitPrice             REAL,
    CustomerID            INTEGER,          -- NULL when missing (guest checkout)
    Country               TEXT,
    LineAmount            REAL,
    TransactionType       TEXT,             -- sale | cancelled | zero_price | ...
    IsCancellation        TEXT,             -- Yes | No
    DescriptionRecovered  TEXT              -- Yes | No
);

-- Indexes for common filter/join columns
CREATE INDEX idx_transactions_invoice_no   ON transactions(InvoiceNo);
CREATE INDEX idx_transactions_stock_code   ON transactions(StockCode);
CREATE INDEX idx_transactions_customer_id  ON transactions(CustomerID);
CREATE INDEX idx_transactions_invoice_date ON transactions(InvoiceDate);
CREATE INDEX idx_transactions_country      ON transactions(Country);

-- ============================================================
-- End of schema
-- ============================================================
