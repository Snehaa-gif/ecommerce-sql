# E-commerce Database (MySQL)

A simple e-commerce database with **customers**, **orders** and **products**, sample data, and 10 queries. Everything is in one file: [`ecommerce.sql`](ecommerce.sql).

## How to run

```bash
mysql -u root -p < ecommerce.sql
```

Or open `ecommerce.sql` in MySQL Workbench and run the whole script. It drops and recreates the `ecommerce` database, so it can be run again at any time. Tested on **MySQL 8**.

## Tables

| Table | Columns |
| --- | --- |
| `customers` | `id` (PK, auto-increment), `name`, `email` (unique), `address` |
| `orders` | `id` (PK, auto-increment), `customer_id` (FK → customers.id), `order_date`, `total_amount` |
| `products` | `id` (PK, auto-increment), `name`, `price`, `description`, `discount` (added by Query 4) |
| `order_items` | `id` (PK), `order_id` (FK → orders.id), `product_id` (FK → products.id), `quantity`, `unit_price` (added by Query 9) |

```
customers 1 ──── * orders 1 ──── * order_items * ──── 1 products
```

Sample data: 5 customers, 5 products (Product A to E) and 7 orders. Order dates are set relative to today (`CURDATE()`), so the "last 30 days" query always returns results.

## Queries

| # | Query | Result with the sample data |
| --- | --- | --- |
| 1 | Customers who ordered in the last 30 days | Aarav Sharma, Diya Patel, Ananya Iyer |
| 2 | Total amount of all orders per customer | Diya 300.00, Ananya 280.00, Aarav 220.00, Kabir 145.00, Rohan 90.00 |
| 3 | Update the price of Product C to 45.00 | Product C: 40.00 → 45.00 |
| 4 | Add a `discount` column to products | `DECIMAL(5,2)`, default 0.00 |
| 5 | Top 3 most expensive products | Product D 200.00, Product B 120.00, Product A 50.00 |
| 6 | Customers who ordered Product A | Aarav Sharma, Diya Patel, Rohan Mehta |
| 7 | Customer name + order date for each order (JOIN) | 7 rows, newest first |
| 8 | Orders with total over 150.00 | Orders 5 (280.00), 2 (200.00), 1 (170.00) |
| 9 | Normalize with an `order_items` table | 11 order lines; every order total matches its items |
| 10 | Average total of all orders | 147.86 |

### About Query 9 (normalization)

The `orders` table on its own can't record **which** products are in an order, and an order can have many products. Query 9 adds an `order_items` table with one row per product per order, linked to both `orders` and `products`. The `orders` table is then updated so each `total_amount` is the sum of its items.

Query 6 ("who ordered Product A") needs `order_items`, so in the file Query 9 runs just before Query 6. Every query is numbered and commented.
