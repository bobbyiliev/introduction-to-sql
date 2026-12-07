# JOIN

A join combines rows from two or more tables into one result. Almost every real query needs one, because a well designed database keeps each kind of data in its own table.

## Why data is split into tables

Look at the first rows of the `orders` table:

```sql
SELECT id, customer_id, ordered_at, status FROM orders LIMIT 3;
```

```text
 id | customer_id |       ordered_at       |  status   
----+-------------+------------------------+-----------
  1 |           1 | 2026-02-03 10:15:00+00 | delivered
  2 |           2 | 2026-02-10 14:02:00+00 | delivered
  3 |           1 | 2026-03-01 09:30:00+00 | delivered
(3 rows)
```

An order does not store the customer's name. It stores `customer_id`, which points to a row in `customers`. If every order repeated the name and email, a customer who changes their email would need many rows updated, and sooner or later two rows would disagree. So each fact is stored once, and the tables are linked with keys: `orders.customer_id` is a foreign key that refers to the primary key `customers.id`. A join follows those links and puts the pieces back together.

## INNER JOIN

To list each order with the name of the customer who placed it, join `orders` to `customers`:

```sql
SELECT orders.id, customers.name, orders.status
FROM orders
INNER JOIN customers ON customers.id = orders.customer_id
ORDER BY orders.id;
```

```text
 id |     name     |  status   
----+--------------+-----------
  1 | Alex Doe     | delivered
  2 | Maria Garcia | delivered
  3 | Alex Doe     | delivered
  4 | Sam Lee      | delivered
  5 | Priya Patel  | delivered
...
(12 rows)
```

(output shortened)

`ON customers.id = orders.customer_id` says which rows belong together: for each order, PostgreSQL finds the customer whose `id` matches the order's `customer_id`. An inner join keeps only rows that have a match on both sides, so Lucia Rossi, who has no orders, is not in the result. `JOIN` on its own means `INNER JOIN`, and most people write the short form.

## Table aliases

An alias is a short name for a table inside one query. It keeps joins readable:

```sql
SELECT o.id, c.name, o.status
FROM orders AS o
JOIN customers AS c ON c.id = o.customer_id
WHERE c.city = 'London'
ORDER BY o.id;
```

```text
 id |    name     |  status   
----+-------------+-----------
  1 | Alex Doe    | delivered
  3 | Alex Doe    | delivered
  5 | Priya Patel | delivered
 11 | Priya Patel | shipped
 12 | Alex Doe    | pending
(5 rows)
```

The `AS` is optional (`FROM orders o` works too). Both tables have an `id` column, so a bare `id` in this query would fail with `ERROR:  column reference "id" is ambiguous`. Prefix every column with its alias in a join, even when the name is unique. The query is easier to read and keeps working when someone adds a column later.

## Joining three or four tables

Add one `JOIN ... ON` for each extra table. The `order_items` table links orders to products, so three tables show which products were in each order:

```sql
SELECT o.id AS order_id, p.name AS product, oi.quantity, oi.unit_price
FROM orders AS o
JOIN order_items AS oi ON oi.order_id = o.id
JOIN products AS p ON p.id = oi.product_id
WHERE o.id IN (1, 3, 5)
ORDER BY o.id, p.name;
```

```text
 order_id |        product         | quantity | unit_price 
----------+------------------------+----------+------------
        1 | A5 Notebook            |        3 |       4.50
        1 | SQL Basics             |        1 |      24.99
        3 | Desk Lamp              |        1 |      27.00
        3 | PostgreSQL in Practice |        1 |      39.00
        5 | SQL Basics             |        2 |      24.99
        5 | USB-C Hub              |        1 |      34.50
(6 rows)
```

Add `customers` as a fourth table to see what Kenji Sato bought:

```sql
SELECT c.name, o.ordered_at, p.name AS product, oi.quantity
FROM customers AS c
JOIN orders AS o ON o.customer_id = c.id
JOIN order_items AS oi ON oi.order_id = o.id
JOIN products AS p ON p.id = oi.product_id
WHERE c.name = 'Kenji Sato'
ORDER BY p.name;
```

```text
    name    |       ordered_at       |        product         | quantity 
------------+------------------------+------------------------+----------
 Kenji Sato | 2026-05-18 19:10:00+00 | PostgreSQL in Practice |        1
 Kenji Sato | 2026-05-18 19:10:00+00 | SQL Basics             |        1
(2 rows)
```

## LEFT JOIN

A `LEFT JOIN` keeps every row from the left table (the one before `JOIN`), even when there is no match on the right. The columns from the right table are then `NULL`, which psql shows as an empty value:

```sql
SELECT c.name, o.id AS order_id
FROM customers AS c
LEFT JOIN orders AS o ON o.customer_id = c.id
WHERE c.city = 'Madrid'
ORDER BY c.id, o.id;
```

```text
     name     | order_id 
--------------+----------
 Maria Garcia |        2
 Maria Garcia |        7
 Lucia Rossi  |         
(3 rows)
```

This gives you a common pattern for finding rows with no match: `LEFT JOIN`, then keep only the rows where the right side is `NULL`. Customers who never ordered:

```sql
SELECT c.name
FROM customers AS c
LEFT JOIN orders AS o ON o.customer_id = c.id
WHERE o.id IS NULL;
```

```text
    name     
-------------
 Lucia Rossi
(1 row)
```

Products that were never ordered:

```sql
SELECT p.name
FROM products AS p
LEFT JOIN order_items AS oi ON oi.product_id = p.id
WHERE oi.product_id IS NULL;
```

```text
   name    
-----------
 HD Webcam
(1 row)
```

To count orders per customer, including customers with none, use a `LEFT JOIN` with `GROUP BY` and count a column from the right table:

```sql
SELECT c.name, count(o.id) AS orders
FROM customers AS c
LEFT JOIN orders AS o ON o.customer_id = c.id
GROUP BY c.id, c.name
ORDER BY orders, c.name;
```

```text
     name     | orders 
--------------+--------
 Lucia Rossi  |      0
 Emma Brown   |      1
 Jonas Weber  |      1
...
(8 rows)
```

(output shortened)

`count(o.id)` skips `NULL` values, so Lucia gets 0. `count(*)` counts rows and would give her 1.

## RIGHT JOIN

A `RIGHT JOIN` keeps every row from the right table instead. It is the same as a `LEFT JOIN` with the two tables swapped. This finds the same customer as before:

```sql
SELECT c.name
FROM orders AS o
RIGHT JOIN customers AS c ON c.id = o.customer_id
WHERE o.id IS NULL;
```

```text
    name     
-------------
 Lucia Rossi
(1 row)
```

Most people write only `LEFT JOIN` and put the table they want to keep first, which makes queries easier to follow.

## FULL OUTER JOIN

A `FULL OUTER JOIN` (or `FULL JOIN`) keeps unmatched rows from both sides. Here, `VALUES` builds a small table of warehouse cities inside the query:

```sql
SELECT c.name, c.city, w.city AS warehouse
FROM customers AS c
FULL JOIN (VALUES ('London'), ('Paris')) AS w (city) ON w.city = c.city
ORDER BY c.name;
```

```text
     name     |  city   | warehouse 
--------------+---------+-----------
 Alex Doe     | London  | London
 Emma Brown   |         | 
 Jonas Weber  | Berlin  | 
 Kenji Sato   | Tokyo   | 
 Lucia Rossi  | Madrid  | 
 Maria Garcia | Madrid  | 
 Priya Patel  | London  | London
 Sam Lee      | Toronto | 
              |         | Paris
(9 rows)
```

Customers in other cities have an empty `warehouse`, and Paris, which has no customers, has an empty `name`. Full joins are rare. They are mostly used to compare two lists and find what is missing on either side.

## CROSS JOIN

A `CROSS JOIN` has no `ON` condition. It pairs every row of the first table with every row of the second:

```sql
SELECT s.size, p.name
FROM (VALUES ('Small'), ('Large')) AS s (size)
CROSS JOIN products AS p
WHERE p.category = 'Books';
```

```text
 size  |          name          
-------+------------------------
 Small | SQL Basics
 Large | SQL Basics
 Small | PostgreSQL in Practice
 Large | PostgreSQL in Practice
(4 rows)
```

Two sizes times two books gives four rows. Be careful with large tables: 10,000 rows crossed with 10,000 rows is 100 million rows. Older code often lists tables with a comma, as in `FROM orders, customers`. That is also a cross join unless a `WHERE` condition links the tables, so prefer `JOIN ... ON`.

A table can also be joined to itself (a self-join) by giving it two aliases, for example `FROM customers AS a JOIN customers AS b ON a.city = b.city` to pair customers from the same city.

## ON vs WHERE in a LEFT JOIN

With an inner join, a condition gives the same result in `ON` or in `WHERE`. With a `LEFT JOIN` it does not. Say you want every customer, plus their pending order if they have one. With the status check in `WHERE`:

```sql
SELECT c.name, o.id AS order_id, o.status
FROM customers AS c
LEFT JOIN orders AS o ON o.customer_id = c.id
WHERE o.status = 'pending';
```

```text
   name   | order_id | status  
----------+----------+---------
 Alex Doe |       12 | pending
 Sam Lee  |       10 | pending
(2 rows)
```

`WHERE` runs after the join. For customers without a pending order, `o.status` is another status or `NULL`, so `WHERE` removes them and the `LEFT JOIN` acts like an inner join. Move the condition into `ON` to keep every customer:

```sql
SELECT c.name, o.id AS order_id, o.status
FROM customers AS c
LEFT JOIN orders AS o ON o.customer_id = c.id AND o.status = 'pending'
ORDER BY c.id;
```

```text
     name     | order_id | status  
--------------+----------+---------
 Alex Doe     |       12 | pending
 Maria Garcia |          | 
 Sam Lee      |       10 | pending
 Priya Patel  |          | 
 Jonas Weber  |          | 
 Emma Brown   |          | 
 Kenji Sato   |          | 
 Lucia Rossi  |          | 
(8 rows)
```

A condition in `ON` decides which right-side rows match. A condition in `WHERE` filters the final result.

## Summary

* `JOIN ... ON` (an inner join) returns only rows that match in both tables.
* `LEFT JOIN` keeps all rows from the left table. Add `WHERE right_table.id IS NULL` to find rows with no match.
* `RIGHT JOIN` is a `LEFT JOIN` with the tables swapped, `FULL JOIN` keeps unmatched rows from both sides, and `CROSS JOIN` pairs every row with every row.
* Give tables short aliases and prefix every column with one.
* In a `LEFT JOIN`, put conditions on the right table in `ON` to keep all left rows.

See [joined tables](https://www.postgresql.org/docs/current/queries-table-expressions.html#QUERIES-JOIN) in the PostgreSQL documentation for more. The next chapter covers the built-in functions you can apply to the columns you select.
