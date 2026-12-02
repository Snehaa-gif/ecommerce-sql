-- =========================================================
-- E-commerce database (MySQL 8)
-- Run the whole file:  mysql -u root -p < ecommerce.sql
-- Part 1 creates the database, tables and sample data.
-- Part 2 has the 10 queries from the task.
-- =========================================================


-- =========================================================
-- PART 1: DATABASE, TABLES AND SAMPLE DATA
-- =========================================================

-- Start fresh every time the script is run
DROP DATABASE IF EXISTS ecommerce;
CREATE DATABASE ecommerce;
USE ecommerce;

-- customers: one row per customer
CREATE TABLE customers (
  id      INT AUTO_INCREMENT PRIMARY KEY,   -- unique identifier for each customer
  name    VARCHAR(100) NOT NULL,            -- customer's name
  email   VARCHAR(150) NOT NULL UNIQUE,     -- customer's email address
  address VARCHAR(255)                      -- customer's address
);

-- orders: one row per order, linked to the customer who placed it
CREATE TABLE orders (
  id           INT AUTO_INCREMENT PRIMARY KEY,   -- unique identifier for each order
  customer_id  INT NOT NULL,                     -- the customer who placed the order
  order_date   DATE NOT NULL,                    -- date the order was placed
  total_amount DECIMAL(10, 2) NOT NULL,          -- total amount of the order
  CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES customers (id)
);

-- products: one row per product
CREATE TABLE products (
  id          INT AUTO_INCREMENT PRIMARY KEY,   -- unique identifier for each product
  name        VARCHAR(100) NOT NULL,            -- product's name
  price       DECIMAL(10, 2) NOT NULL,          -- product's price
  description TEXT                              -- product's description
);

-- Sample customers
INSERT INTO customers (name, email, address) VALUES
  ('Aarav Sharma', 'aarav@example.com', '12 MG Road, Bengaluru'),
  ('Diya Patel',   'diya@example.com',  '45 Park Street, Kolkata'),
  ('Rohan Mehta',  'rohan@example.com', '8 Marine Drive, Mumbai'),
  ('Ananya Iyer',  'ananya@example.com','22 Anna Salai, Chennai'),
  ('Kabir Singh',  'kabir@example.com', '3 Connaught Place, New Delhi');

-- Sample products
INSERT INTO products (name, price, description) VALUES
  ('Product A',  50.00, 'Wireless mouse with USB receiver'),
  ('Product B', 120.00, 'Mechanical keyboard with backlight'),
  ('Product C',  40.00, 'Laptop stand made of aluminium'),
  ('Product D', 200.00, '27-inch full HD monitor'),
  ('Product E',  25.00, 'USB-C charging cable, 2 metres');

-- Sample orders. Dates are relative to today, so the "last 30 days" query
-- always has something to show. Totals match the order items added in Query 9.
INSERT INTO orders (customer_id, order_date, total_amount) VALUES
  (1, DATE_SUB(CURDATE(), INTERVAL 5 DAY),   170.00),  -- 1: A + B
  (2, DATE_SUB(CURDATE(), INTERVAL 12 DAY),  200.00),  -- 2: D
  (3, DATE_SUB(CURDATE(), INTERVAL 45 DAY),   90.00),  -- 3: C + A
  (1, DATE_SUB(CURDATE(), INTERVAL 60 DAY),   50.00),  -- 4: E x2
  (4, DATE_SUB(CURDATE(), INTERVAL 20 DAY),  280.00),  -- 5: B + C x4
  (2, DATE_SUB(CURDATE(), INTERVAL 2 DAY),   100.00),  -- 6: A x2
  (5, DATE_SUB(CURDATE(), INTERVAL 90 DAY),  145.00);  -- 7: B + E


-- =========================================================
-- PART 2: QUERIES
-- =========================================================

-- ---------------------------------------------------------
-- Query 1: Customers who have placed an order in the last 30 days
-- DISTINCT so a customer with several recent orders is listed once.
-- ---------------------------------------------------------
SELECT DISTINCT c.id, c.name, c.email
FROM customers c
JOIN orders o ON o.customer_id = c.id
WHERE o.order_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
ORDER BY c.id;

-- ---------------------------------------------------------
-- Query 2: Total amount of all orders placed by each customer
-- LEFT JOIN keeps customers with no orders (their total shows as 0.00).
-- ---------------------------------------------------------
SELECT c.id, c.name, COALESCE(SUM(o.total_amount), 0.00) AS total_spent
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.id
GROUP BY c.id, c.name
ORDER BY total_spent DESC;

-- ---------------------------------------------------------
-- Query 3: Update the price of Product C to 45.00
-- ---------------------------------------------------------
UPDATE products
SET price = 45.00
WHERE name = 'Product C';

-- ---------------------------------------------------------
-- Query 4: Add a new column "discount" to the products table
-- Stored as a percentage, e.g. 10.00 = 10% off. Existing rows get 0.00.
-- ---------------------------------------------------------
ALTER TABLE products
ADD COLUMN discount DECIMAL(5, 2) NOT NULL DEFAULT 0.00;

-- ---------------------------------------------------------
-- Query 5: Top 3 products with the highest price
-- ---------------------------------------------------------
SELECT id, name, price
FROM products
ORDER BY price DESC
LIMIT 3;

-- ---------------------------------------------------------
-- Query 9 (run before Query 6): Normalize the database with an order_items table
--
-- The orders table alone can't say WHICH products were in an order.
-- order_items holds one row per product per order, linked to both tables:
--   orders 1 ---- * order_items * ---- 1 products
-- Query 6 needs this table, which is why this step comes first in the file.
-- ---------------------------------------------------------
CREATE TABLE order_items (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  order_id   INT NOT NULL,                 -- which order this line belongs to
  product_id INT NOT NULL,                 -- which product was bought
  quantity   INT NOT NULL DEFAULT 1 CHECK (quantity > 0),
  unit_price DECIMAL(10, 2) NOT NULL,      -- price at the time of the order
  CONSTRAINT fk_items_order   FOREIGN KEY (order_id)   REFERENCES orders (id) ON DELETE CASCADE,
  CONSTRAINT fk_items_product FOREIGN KEY (product_id) REFERENCES products (id)
);

INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
  (1, 1, 1,  50.00), (1, 2, 1, 120.00),   -- order 1: Product A + Product B
  (2, 4, 1, 200.00),                       -- order 2: Product D
  (3, 3, 1,  40.00), (3, 1, 1,  50.00),   -- order 3: Product C + Product A
  (4, 5, 2,  25.00),                       -- order 4: 2 x Product E
  (5, 2, 1, 120.00), (5, 3, 4,  40.00),   -- order 5: Product B + 4 x Product C
  (6, 1, 2,  50.00),                       -- order 6: 2 x Product A
  (7, 2, 1, 120.00), (7, 5, 1,  25.00);   -- order 7: Product B + Product E

-- Update the orders table from order_items, so each order's total
-- is always the sum of its items (the items are now the source of truth).
UPDATE orders o
JOIN (
  SELECT order_id, SUM(quantity * unit_price) AS items_total
  FROM order_items
  GROUP BY order_id
) t ON t.order_id = o.id
SET o.total_amount = t.items_total;

-- Check: every order total now matches its items
SELECT o.id AS order_id, o.total_amount, SUM(oi.quantity * oi.unit_price) AS items_total
FROM orders o
JOIN order_items oi ON oi.order_id = o.id
GROUP BY o.id, o.total_amount
ORDER BY o.id;

-- ---------------------------------------------------------
-- Query 6: Names of customers who have ordered Product A
-- Goes customers -> orders -> order_items -> products.
-- ---------------------------------------------------------
SELECT DISTINCT c.name
FROM customers c
JOIN orders o       ON o.customer_id = c.id
JOIN order_items oi ON oi.order_id = o.id
JOIN products p     ON p.id = oi.product_id
WHERE p.name = 'Product A'
ORDER BY c.name;

-- ---------------------------------------------------------
-- Query 7: Customer's name and order date for each order (orders JOIN customers)
-- ---------------------------------------------------------
SELECT o.id AS order_id, c.name AS customer_name, o.order_date
FROM orders o
JOIN customers c ON c.id = o.customer_id
ORDER BY o.order_date DESC;

-- ---------------------------------------------------------
-- Query 8: Orders with a total amount greater than 150.00
-- ---------------------------------------------------------
SELECT id, customer_id, order_date, total_amount
FROM orders
WHERE total_amount > 150.00
ORDER BY total_amount DESC;

-- ---------------------------------------------------------
-- Query 10: Average total of all orders
-- ---------------------------------------------------------
SELECT ROUND(AVG(total_amount), 2) AS average_order_total
FROM orders;
