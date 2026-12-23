-- ============================================================
-- Dawaya Pharmacy -- normalized schema (PostgreSQL)
-- 3NF design loaded from flat_sales_export.csv
-- (1 Jul - 30 Sep 2026 sample). Money is NUMERIC(12,2) EGP.
-- Run this file first, then seed.sql, then queries.sql.
-- ============================================================

DROP TABLE IF EXISTS sale_items CASCADE;
DROP TABLE IF EXISTS sales CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS categories CASCADE;
DROP TABLE IF EXISTS customers CASCADE;
DROP TABLE IF EXISTS employees CASCADE;
DROP TABLE IF EXISTS branches CASCADE;

-- One row per physical branch. branch_id (BR-01..BR-07) is the
-- stable business key from the export, so it is the primary key.
CREATE TABLE branches (
    branch_id      TEXT PRIMARY KEY,
    branch_name    TEXT NOT NULL UNIQUE,
    branch_address TEXT NOT NULL,
    opened_on      DATE
);

-- One row per pharmacist. Each pharmacist belongs to exactly
-- one home branch in the data, hence the branch_id foreign key.
CREATE TABLE employees (
    employee_id TEXT PRIMARY KEY,
    full_name   TEXT NOT NULL,
    branch_id   TEXT NOT NULL REFERENCES branches(branch_id),
    job_title   TEXT NOT NULL DEFAULT 'Pharmacist'
                CHECK (job_title IN ('Pharmacist'))
);

-- Loyalty customers only. Guest checkouts are sales with a
-- NULL customer_id, never a fake customer row. Phone is stored
-- once, normalized to +20 international format, and is unique.
CREATE TABLE customers (
    customer_id TEXT PRIMARY KEY,
    full_name   TEXT NOT NULL,
    phone       TEXT NOT NULL UNIQUE
                CHECK (phone ~ '^\+20[0-9]{10}$')
);

-- Product categories, stored once instead of typed per line.
CREATE TABLE categories (
    category_id   SERIAL PRIMARY KEY,
    category_name TEXT NOT NULL UNIQUE
);

-- One row per SKU. current_unit_price is today's list price;
-- the price actually charged lives on sale_items, because list
-- prices changed on 15 Aug 2026 and history must not move.
CREATE TABLE products (
    product_id         TEXT PRIMARY KEY,
    product_name       TEXT NOT NULL,
    category_id        INTEGER NOT NULL REFERENCES categories(category_id),
    current_unit_price NUMERIC(12,2) NOT NULL CHECK (current_unit_price > 0)
);

-- One row per checkout (the transaction header). Everything
-- that is true once per transaction lives here, not per line.
CREATE TABLE sales (
    sale_id        TEXT PRIMARY KEY,
    sale_datetime  TIMESTAMP NOT NULL,
    branch_id      TEXT NOT NULL REFERENCES branches(branch_id),
    employee_id    TEXT NOT NULL REFERENCES employees(employee_id),
    customer_id    TEXT REFERENCES customers(customer_id),
    payment_method TEXT NOT NULL
                   CHECK (payment_method IN ('Cash','Card','InstaPay'))
);

-- One row per product line inside a checkout. The composite
-- primary key also blocks the same SKU being pasted twice into
-- one transaction. line_total is generated, never typed, which
-- removes the hand-typed total errors found in the export.
CREATE TABLE sale_items (
    sale_id            TEXT NOT NULL REFERENCES sales(sale_id),
    product_id         TEXT NOT NULL REFERENCES products(product_id),
    quantity           INTEGER NOT NULL CHECK (quantity > 0),
    unit_price_at_sale NUMERIC(12,2) NOT NULL CHECK (unit_price_at_sale > 0),
    line_total         NUMERIC(12,2)
                       GENERATED ALWAYS AS (quantity * unit_price_at_sale) STORED,
    PRIMARY KEY (sale_id, product_id)
);

-- Foreign-key and reporting indexes.
CREATE INDEX idx_employees_branch   ON employees(branch_id);
CREATE INDEX idx_products_category  ON products(category_id);
CREATE INDEX idx_sales_branch       ON sales(branch_id);
CREATE INDEX idx_sales_employee     ON sales(employee_id);
CREATE INDEX idx_sales_customer     ON sales(customer_id);
CREATE INDEX idx_sales_datetime     ON sales(sale_datetime);
CREATE INDEX idx_sale_items_product ON sale_items(product_id);
