-- ============================================================
-- Dawaya Pharmacy -- business questions Q1-Q10 (PostgreSQL)
-- For Tarek El-Sayed, VP of Operations. Amounts in EGP.
-- Run schema.sql and seed.sql first. Every query is followed
-- by its business insight. A safe INSERT/UPDATE/DELETE demo
-- (rolled back) is at the end of this file.
-- ============================================================

-- ---------------- Part 1: Filtering and sorting ----------------

-- Q1. List every product whose current unit price is above EGP 300, with its category, sorted from the most expensive.
SELECT p.product_id, p.product_name, c.category_name,
       p.current_unit_price
FROM products p
INNER JOIN categories c ON c.category_id = p.category_id
WHERE p.current_unit_price > 300
ORDER BY p.current_unit_price DESC, p.product_name;
-- Business insight: Ten of the 32 products (31%) sit above EGP 300, and premium Skin Care alone takes three of the top five places, led by La Roche-Posay Anthelios SPF50 at EGP 1,120. These high-ticket lines need tight stock and expiry control because a single unit ties up as much cash as roughly 20 Pain Relief packs.

-- Q2. List all transactions at Dawaya Heliopolis in August 2026 with their date, pharmacist and payment method, newest first.
SELECT s.sale_id, s.sale_datetime, e.full_name AS pharmacist_name,
       s.payment_method
FROM sales s
INNER JOIN branches b  ON b.branch_id = s.branch_id
INNER JOIN employees e ON e.employee_id = s.employee_id
WHERE b.branch_name = 'Dawaya Heliopolis'
  AND s.sale_datetime >= '2026-08-01'
  AND s.sale_datetime <  '2026-09-01'
ORDER BY s.sale_datetime DESC;
-- Business insight: Heliopolis recorded 21 sampled transactions in August 2026, split between Amina Mansour and Mohamed Saber, and cash still dominated (13 of 21, 62%) ahead of Card (5) and InstaPay (3). Cash handling and end-of-day reconciliation therefore remain the branch's main payment risk.

-- Q3. List the guest checkouts (no loyalty customer) that were paid in cash at Dawaya Nasr City or Dawaya Dokki, sorted by date.
SELECT s.sale_id, s.sale_datetime, b.branch_name,
       e.full_name AS pharmacist_name, s.payment_method
FROM sales s
INNER JOIN branches b  ON b.branch_id = s.branch_id
INNER JOIN employees e ON e.employee_id = s.employee_id
WHERE s.customer_id IS NULL
  AND s.payment_method = 'Cash'
  AND (b.branch_name = 'Dawaya Nasr City'
       OR b.branch_name = 'Dawaya Dokki')
ORDER BY s.sale_datetime;
-- Business insight: Only 11 guest cash checkouts appear at Nasr City (8) and Dokki (3) in the sample, so most cash trade at both branches is already attached to a loyalty record. These 11 anonymous baskets are the clearest target for a till prompt offering free loyalty enrolment.

-- ---------------- Part 2: Aggregation ----------------

-- Q4. For each branch, show the total revenue and the number of transactions. Show only branches with more than 35 transactions, highest revenue first.
SELECT b.branch_name,
       COUNT(DISTINCT s.sale_id) AS transaction_count,
       SUM(si.line_total) AS total_revenue
FROM branches b
INNER JOIN sales s      ON s.branch_id = b.branch_id
INNER JOIN sale_items si ON si.sale_id = s.sale_id
GROUP BY b.branch_id, b.branch_name
HAVING COUNT(DISTINCT s.sale_id) > 35
ORDER BY total_revenue DESC;
-- Business insight: Nasr City is the revenue engine with EGP 56,864.60 from 72 transactions (26.3% of sampled revenue), followed by Heliopolis at EGP 49,893.60. Smouha (33 transactions) and Dokki (26) fall below the 35-transaction cut, so their absence here reflects sampled volume, not zero trade.

-- Q5. For each product category, show the total quantity sold and the average unit price. Show only categories with more than 90 units sold.
SELECT c.category_name,
       SUM(si.quantity) AS total_quantity_sold,
       ROUND(AVG(si.unit_price_at_sale), 2) AS average_unit_price
FROM categories c
INNER JOIN products p   ON p.category_id = c.category_id
INNER JOIN sale_items si ON si.product_id = p.product_id
GROUP BY c.category_id, c.category_name
HAVING SUM(si.quantity) > 90
ORDER BY total_quantity_sold DESC;
-- Business insight: Cold & Flu sells the most units (137) at a low average unit price of EGP 55.52, while Diabetes sells fewer units (96) at the highest average price, EGP 433.29. Volume categories need availability; high-price categories need margin and stock-value control.

-- Q6. For each pharmacist, show the total revenue they handled and their average transaction value. Show only pharmacists above EGP 15,000.
WITH sale_totals AS (
    SELECT s.sale_id, s.employee_id, SUM(si.line_total) AS sale_total
    FROM sales s
    INNER JOIN sale_items si ON si.sale_id = s.sale_id
    GROUP BY s.sale_id, s.employee_id
)
SELECT e.full_name AS pharmacist_name,
       COUNT(*) AS transaction_count,
       SUM(st.sale_total) AS total_revenue,
       ROUND(AVG(st.sale_total), 2) AS average_transaction_value
FROM employees e
INNER JOIN sale_totals st ON st.employee_id = e.employee_id
GROUP BY e.employee_id, e.full_name
HAVING SUM(st.sale_total) > 15000
ORDER BY total_revenue DESC;
-- Business insight: Amina Mansour handled the most revenue (EGP 31,348.00 over 43 transactions), but Karim Fathy has the highest average transaction value at EGP 967.26 despite fewer transactions. Coaching should therefore separate throughput (Amina, Mostafa Ramadan) from basket-building (Karim, Mohamed Saber).

-- ---------------- Part 3: Joins across three or more tables ----------------

-- Q7. Who are the top 10 loyalty customers by total spend? Show name, phone, number of visits and total spent.
SELECT c.customer_id, c.full_name AS customer_name, c.phone,
       COUNT(DISTINCT s.sale_id) AS visit_count,
       SUM(si.line_total) AS total_spent
FROM customers c
INNER JOIN sales s       ON s.customer_id = c.customer_id
INNER JOIN sale_items si ON si.sale_id = s.sale_id
GROUP BY c.customer_id, c.full_name, c.phone
ORDER BY total_spent DESC
LIMIT 10;
-- Business insight: Tarek Lotfy leads loyalty spend at EGP 5,627.00 across 6 visits, while Rania Soliman reached EGP 5,464.00 in only 2 visits, showing a much larger basket per visit. Retention offers should reward frequency for customers like Tarek and protect the high-basket relationship with customers like Rania.

-- Q8. Print an itemized receipt for transaction TXN-7009: date, branch, pharmacist, customer, each product with quantity, unit price and line total.
SELECT s.sale_id, s.sale_datetime, b.branch_name,
       e.full_name AS pharmacist_name,
       c.full_name AS customer_name,
       p.product_name, si.quantity,
       si.unit_price_at_sale AS unit_price,
       si.line_total
FROM sales s
INNER JOIN branches b    ON b.branch_id = s.branch_id
INNER JOIN employees e   ON e.employee_id = s.employee_id
LEFT JOIN customers c    ON c.customer_id = s.customer_id
INNER JOIN sale_items si ON si.sale_id = s.sale_id
INNER JOIN products p    ON p.product_id = si.product_id
WHERE s.sale_id = 'TXN-7009'
ORDER BY p.product_name;
-- Business insight: Receipt TXN-7009 totals EGP 1,624.00 across four lines at Smouha, and the single La Roche-Posay sunscreen (EGP 1,120.00) is 69% of the basket. One premium Skin Care item can outweigh several everyday medicine lines, which is why line-level storage matters for honest basket analysis.

-- Q9. For Dawaya Smouha, list every product sold with its category and total quantity, sorted by category and then by quantity (highest first).
SELECT p.product_name, c.category_name,
       SUM(si.quantity) AS total_quantity
FROM branches b
INNER JOIN sales s       ON s.branch_id = b.branch_id
INNER JOIN sale_items si ON si.sale_id = s.sale_id
INNER JOIN products p    ON p.product_id = si.product_id
INNER JOIN categories c  ON c.category_id = p.category_id
WHERE b.branch_name = 'Dawaya Smouha'
GROUP BY p.product_id, p.product_name, c.category_name
ORDER BY c.category_name, total_quantity DESC, p.product_name;
-- Business insight: Smouha sold 26 of the 32 catalogue products in the sample, with Otrivin Adult Nasal Spray the top seller at 8 units and Nexium next at 7. The branch has broad range coverage, so slow lines there are more likely a demand issue than an assortment gap.

-- Q10. List every branch with each of its pharmacists and the revenue each pharmacist handled. Branches and pharmacists with no sales must still appear, with 0 revenue.
SELECT b.branch_name,
       e.full_name AS pharmacist_name,
       COUNT(DISTINCT s.sale_id) AS transaction_count,
       COALESCE(SUM(si.line_total), 0) AS total_revenue
FROM branches b
LEFT JOIN employees e    ON e.branch_id = b.branch_id
LEFT JOIN sales s        ON s.employee_id = e.employee_id
LEFT JOIN sale_items si  ON si.sale_id = s.sale_id
GROUP BY b.branch_id, b.branch_name, e.employee_id, e.full_name
ORDER BY b.branch_name, total_revenue DESC;
-- Business insight: Every trading branch appears with both pharmacists, and Dawaya New Capital correctly shows Mai Hossam with 0 transactions and EGP 0 because it opened after the sample period. Within-branch gaps are material (for example Karim Fathy EGP 22,247.00 vs Nourhan Adel EGP 13,229.00 at Maadi), so rostering and shift mix should be checked before judging individual performance.

-- ============================================================
-- CRUD demonstration (INSERT / UPDATE / DELETE)
-- Everything below runs inside one transaction and is rolled
-- back, so the seeded data and every result above stay exact.
-- It also proves the New Capital branch can trade: a demo
-- guest sale there, a phone correction, then removal.
-- ============================================================
BEGIN;

-- INSERT: a new loyalty customer, a sale at Dawaya New Capital
-- served by Mai Hossam, and one line on that sale.
INSERT INTO customers (customer_id, full_name, phone)
VALUES ('CU-DEMO', 'Demo Customer', '+201000000000');

INSERT INTO sales (sale_id, sale_datetime, branch_id, employee_id,
                   customer_id, payment_method)
VALUES ('TXN-DEMO', '2026-10-02 10:00', 'BR-07', 'PH-0113',
        'CU-DEMO', 'InstaPay');

INSERT INTO sale_items (sale_id, product_id, quantity, unit_price_at_sale)
VALUES ('TXN-DEMO', 'SKU-1001', 2, 72.00);

-- UPDATE: correct the demo customer's phone number.
UPDATE customers
SET phone = '+201111111111'
WHERE customer_id = 'CU-DEMO';

-- DELETE: remove the demo line, sale and customer again
-- (children first, respecting the foreign keys).
DELETE FROM sale_items WHERE sale_id = 'TXN-DEMO';
DELETE FROM sales      WHERE sale_id = 'TXN-DEMO';
DELETE FROM customers  WHERE customer_id = 'CU-DEMO';

ROLLBACK;
-- End of demo: database is exactly as seeded.
