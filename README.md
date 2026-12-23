# Dawaya Pharmacy — Database Architecture & Insights

A normalized PostgreSQL database built from the flat spreadsheet export
`data/flat_sales_export.csv` (sample of 1 July – 30 September 2026), answering
the ten business questions from Tarek El-Sayed, VP of Operations.

**Headline reconciliation:** 573 exported rows → 281 sales, 571 sale items
(2 exact duplicate lines removed), 882 units, **EGP 216,201.60** revenue.
Dawaya New Capital (BR-07) and pharmacist Mai Hossam (PH-0113) are included
with zero sales, as required.

## Contents

```
dawaya_project_deliverables/
├── README.md
├── scripts/
│   ├── schema.sql      -- 3NF tables, keys, constraints, indexes
│   ├── seed.sql        -- cleaned load of the full export + verification
│   └── queries.sql     -- Q1–Q10 with insights + safe CRUD demo
├── docs/
│   ├── Dawaya_Database_Architecture_and_Insights.pdf
│   ├── data_dictionary.md
│   └── business_questions.md
└── data/
    └── flat_sales_export.csv
```

## How to run (local PostgreSQL)

Prerequisite: PostgreSQL installed locally with the `psql` command-line tool
on your PATH (PostgreSQL 13 or newer; no extensions needed).

1. Create an empty database (run once, from your terminal):

   ```bash
   createdb dawaya
   ```

   If `createdb` is not available, open `psql` connected to the default
   `postgres` database and run `CREATE DATABASE dawaya;` instead.

2. From inside this `dawaya_project_deliverables/` folder, load the schema,
   then the seed data, then run the queries — in that order:

   ```bash
   psql -d dawaya -v ON_ERROR_STOP=1 -f scripts/schema.sql
   psql -d dawaya -v ON_ERROR_STOP=1 -f scripts/seed.sql
   psql -d dawaya -v ON_ERROR_STOP=1 -f scripts/queries.sql
   ```

   On Windows, run the same commands in PowerShell or Command Prompt from
   this folder; if `psql` is not on your PATH, use its full path, for
   example `"C:\Program Files\PostgreSQL\16\bin\psql.exe"`.

3. Verify the load. `seed.sql` ends with a verification query whose expected
   output is: 7 branches, 13 employees, 95 customers, 9 categories,
   32 products, 281 sales, 571 sale items, 882 units, EGP 216,201.60.
   You can re-check at any time with:

   ```bash
   psql -d dawaya -c "SELECT COUNT(*) AS sales FROM sales;"
   psql -d dawaya -c "SELECT COUNT(*) AS items, SUM(quantity) AS units, SUM(line_total) AS revenue_egp FROM sale_items;"
   ```

Notes:

- `schema.sql` drops and recreates the seven tables, so re-running the three
  files from the top always rebuilds the same database.
- `queries.sql` ends with an INSERT/UPDATE/DELETE demonstration wrapped in a
  transaction that is rolled back, so it proves CRUD works without changing
  any seeded data or query result.
- Amounts are Egyptian pounds (EGP), stored as `NUMERIC(12,2)`.

## Design in one paragraph

Seven tables in third normal form: `branches`, `employees`, `customers`,
`categories`, `products`, `sales` (one row per checkout) and `sale_items`
(one row per product line, composite primary key, generated `line_total`).
Stable business IDs from the export (BR-, PH-, CU-, SKU-, TXN-) are the
primary keys; guest checkouts are sales with a NULL `customer_id`; the price
charged is kept on each line because list prices changed on 15 August 2026.
Full justification, ERD, normalization analysis, data-cleaning audit and
Q1–Q10 results are in
`docs/Dawaya_Database_Architecture_and_Insights.pdf`.

## GitHub repository

If the submission requires a GitHub repository link, create the repository
yourself (for example `dawaya-pharmacy-database`), push this
`dawaya_project_deliverables/` folder to it, and paste the repository URL
into the submission form. No repository link is included here because the
repo must be created under your own account.
