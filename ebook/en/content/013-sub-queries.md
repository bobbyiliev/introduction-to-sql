# Subqueries and CTEs

A subquery is a query inside another query, written in parentheses. It lets you use the result of one question to answer another, for example to find the products that cost more than the average. A CTE (common table expression) does the same job with a name, which makes longer queries easier to read.

## A subquery in WHERE

To find the products that cost more than the average, you first need the average:

```sql
SELECT round(avg(price), 2) FROM products;
```

```text
 round 
-------
 72.29
(1 row)
```

Instead of copying that number into a second query, put the first query inside the second:

```sql
SELECT name, price
FROM products
WHERE price > (SELECT avg(price) FROM products)
ORDER BY price DESC;
```

```text
            name             | price  
-----------------------------+--------
 Ergonomic Chair             | 249.00
 Noise-Cancelling Headphones | 149.00
 Mechanical Keyboard         |  89.90
(3 rows)
```

PostgreSQL runs the inner query, gets one value, and uses it in the comparison. A subquery used like this must return exactly one row and one column. If it returns more than one row, PostgreSQL stops with `ERROR:  more than one row returned by a subquery used as an expression`.

## IN with a subquery

When the subquery returns a list of values, use `IN`. Customers with at least one pending order:

```sql
SELECT name
FROM customers
WHERE id IN (SELECT customer_id FROM orders WHERE status = 'pending');
```

```text
   name   
----------
 Alex Doe
 Sam Lee
(2 rows)
```

You can use the same kind of subquery in `UPDATE` and `DELETE`, for example `DELETE FROM orders WHERE customer_id IN (SELECT ...)`.

## EXISTS and NOT EXISTS

`EXISTS` is true when the subquery returns at least one row. The subquery can refer to the outer query, so it runs once for each outer row. This is called a correlated subquery. Customers who have never placed an order:

```sql
SELECT c.name
FROM customers AS c
WHERE NOT EXISTS (
    SELECT 1 FROM orders AS o WHERE o.customer_id = c.id
);
```

```text
    name     
-------------
 Lucia Rossi
(1 row)
```

For each customer, PostgreSQL checks whether any order has that customer's `id`. The `SELECT 1` is a convention: `EXISTS` only cares whether a row exists, not what it contains. This gives the same result as the `LEFT JOIN ... IS NULL` pattern from the JOIN chapter.

Prefer `NOT EXISTS` over `NOT IN` for this kind of check. If the `NOT IN` subquery returns even one `NULL`, the condition is never true and you get no rows at all.

## ANY and ALL

`ANY` and `ALL` compare a value with every value a subquery returns. `> ALL` means greater than every value, and `> ANY` means greater than at least one. Products that cost more than every book:

```sql
SELECT name, price
FROM products
WHERE price > ALL (SELECT price FROM products WHERE category = 'Books')
ORDER BY price;
```

```text
            name             | price  
-----------------------------+--------
 Monitor Stand               |  45.00
 HD Webcam                   |  59.99
 Mechanical Keyboard         |  89.90
 Noise-Cancelling Headphones | 149.00
 Ergonomic Chair             | 249.00
(5 rows)
```

`= ANY (...)` means the same as `IN (...)`. In practice, `IN`, `EXISTS` and a comparison with `max()` or `min()` cover most cases.

## A subquery in FROM

A subquery in `FROM` acts like a temporary table, often called a derived table. This query first adds up each order, then takes the average of those totals:

```sql
SELECT round(avg(order_total), 2) AS average_order
FROM (
    SELECT order_id, sum(quantity * unit_price) AS order_total
    FROM order_items
    GROUP BY order_id
) AS totals;
```

```text
 average_order 
---------------
        103.98
(1 row)
```

`AS totals` gives the derived table a name. Since PostgreSQL 16 the name is optional, but MySQL and older PostgreSQL versions require it, so it is a good habit to always add one.

## A subquery in SELECT

A subquery in the `SELECT` list must return a single value for each row. This one counts the orders of each customer:

```sql
SELECT c.name,
       (SELECT count(*) FROM orders AS o WHERE o.customer_id = c.id) AS orders
FROM customers AS c
WHERE c.city = 'Madrid';
```

```text
     name     | orders 
--------------+--------
 Maria Garcia |      2
 Lucia Rossi  |      0
(2 rows)
```

The same result can come from a `LEFT JOIN` with `GROUP BY`. For large tables, the join is usually the better choice.

## CTEs with WITH

Nested subqueries become hard to read quickly, because you have to read them from the inside out. A CTE moves the subquery to the top of the statement and gives it a name. This is the average order query again, written with `WITH`:

```sql
WITH order_totals AS (
    SELECT order_id, sum(quantity * unit_price) AS order_total
    FROM order_items
    GROUP BY order_id
)
SELECT round(avg(order_total), 2) AS average_order
FROM order_totals;
```

```text
 average_order 
---------------
        103.98
(1 row)
```

You read it from top to bottom: first build `order_totals`, then use it like a table. The CTE only exists while this one statement runs.

### Chaining CTEs

You can define several CTEs, separated by commas, and each one can use the ones before it. This query finds the top three customers by money spent, without cancelled orders:

```sql
WITH order_totals AS (
    SELECT o.id, o.customer_id, sum(oi.quantity * oi.unit_price) AS total
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id = o.id
    WHERE o.status <> 'cancelled'
    GROUP BY o.id, o.customer_id
),
customer_totals AS (
    SELECT customer_id, count(*) AS orders, sum(total) AS spent
    FROM order_totals
    GROUP BY customer_id
)
SELECT c.name, ct.orders, ct.spent
FROM customer_totals AS ct
JOIN customers AS c ON c.id = ct.customer_id
ORDER BY ct.spent DESC
LIMIT 3;
```

```text
    name     | orders | spent  
-------------+--------+--------
 Priya Patel |      2 | 255.98
 Alex Doe    |      3 | 198.48
 Sam Lee     |      2 | 194.00
(3 rows)
```

Each step does one thing and has a name that says what it holds. When a query grows past a few lines, a CTE is usually easier to read and change than a nested subquery.

## WITH RECURSIVE

A recursive CTE refers to itself. It is used for data shaped like a tree, such as categories inside categories or employees and their managers. The smallest example counts from 1 to 5:

```sql
WITH RECURSIVE numbers AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1 FROM numbers WHERE n < 5
)
SELECT n FROM numbers;
```

```text
 n 
---
 1
 2
 3
 4
 5
(5 rows)
```

The first `SELECT` gives the starting row. The second adds a new row based on the previous one, until the `WHERE` condition stops it. You will not need recursive queries often, but it helps to know they exist. See [WITH queries](https://www.postgresql.org/docs/current/queries-with.html) in the PostgreSQL documentation for more.

## Summary

* A subquery in `WHERE` can return one value (`>`, `=`) or a list (`IN`).
* `EXISTS` and `NOT EXISTS` check whether matching rows exist. Prefer `NOT EXISTS` to `NOT IN`.
* A subquery in `FROM` is a derived table. Give it an alias.
* `WITH` names a subquery so you can read the query from top to bottom.

The next chapter shows how to combine the results of several queries with `UNION`, `INTERSECT` and `EXCEPT`.
