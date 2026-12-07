# Window Functions

A window function computes a value over a group of rows, like `SUM` or `AVG` with `GROUP BY`, but it keeps every row in the result. You use window functions for rankings, running totals and comparing a row with the row before it.

## GROUP BY versus a window

With `GROUP BY`, PostgreSQL folds each group into one row. The average price per category gives you three rows and the product names are gone:

```sql
SELECT category, ROUND(AVG(price), 2) AS category_avg
FROM products
GROUP BY category
ORDER BY category;
```

```text
  category   | category_avg 
-------------+--------------
 Books       |        32.00
 Electronics |        83.35
 Office      |        81.38
(3 rows)
```

A window function keeps the rows. You write the function, then `OVER (...)` to say which rows it looks at.

## OVER ()

An empty `OVER ()` means "all rows of the result". This query shows each product next to the average price of all products (output shortened):

```sql
SELECT name, price, ROUND(AVG(price) OVER (), 2) AS avg_price
FROM products
ORDER BY id;
```

```text
            name             | price  | avg_price 
-----------------------------+--------+-----------
 SQL Basics                  |  24.99 |     72.29
 PostgreSQL in Practice      |  39.00 |     72.29
 Mechanical Keyboard         |  89.90 |     72.29
...
(10 rows)
```

## PARTITION BY

`PARTITION BY` splits the rows into groups, and the function runs inside each group. It works like `GROUP BY`, but all 10 rows stay (output shortened):

```sql
SELECT name, category, price,
       ROUND(AVG(price) OVER (PARTITION BY category), 2) AS category_avg
FROM products
ORDER BY category, price;
```

```text
            name             |  category   | price  | category_avg 
-----------------------------+-------------+--------+--------------
 SQL Basics                  | Books       |  24.99 |        32.00
 PostgreSQL in Practice      | Books       |  39.00 |        32.00
 USB-C Hub                   | Electronics |  34.50 |        83.35
 HD Webcam                   | Electronics |  59.99 |        83.35
...
(10 rows)
```

Now you can compare each product with the average of its own category.

## ORDER BY in the window and ROW_NUMBER

`ORDER BY` inside `OVER` sets the order of the rows in the window. `ROW_NUMBER()` uses it to number the rows 1, 2, 3 and so on. This query numbers each customer's orders by date, so you can see which order was their first (output shortened):

```sql
SELECT customer_id, id AS order_id, ordered_at::date AS ordered_on,
       ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY ordered_at) AS order_number
FROM orders
ORDER BY customer_id, ordered_at;
```

```text
 customer_id | order_id | ordered_on | order_number 
-------------+----------+------------+--------------
           1 |        1 | 2026-02-03 |            1
           1 |        3 | 2026-03-01 |            2
           1 |       12 | 2026-06-20 |            3
           2 |        2 | 2026-02-10 |            1
           2 |        7 | 2026-04-15 |            2
           3 |        4 | 2026-03-12 |            1
...
(12 rows)
```

The numbering starts again at 1 for each customer because of `PARTITION BY customer_id`.

## RANK

`ROW_NUMBER()` always gives different numbers, even when two rows are equal. `RANK()` gives equal rows the same rank and then skips numbers. `DENSE_RANK()` also gives ties the same rank, but does not skip. This query ranks products by the number of units sold. The CTE adds up the units first:

```sql
WITH product_units AS (
    SELECT p.name, SUM(oi.quantity) AS units
    FROM order_items AS oi
    JOIN products AS p ON p.id = oi.product_id
    GROUP BY p.name
)
SELECT name, units,
       ROW_NUMBER() OVER (ORDER BY units DESC, name) AS row_number,
       RANK()       OVER (ORDER BY units DESC) AS rank,
       DENSE_RANK() OVER (ORDER BY units DESC) AS dense_rank
FROM product_units
ORDER BY units DESC, name;
```

```text
            name             | units | row_number | rank | dense_rank 
-----------------------------+-------+------------+------+------------
 A5 Notebook                 |    18 |          1 |    1 |          1
 SQL Basics                  |     5 |          2 |    2 |          2
 USB-C Hub                   |     4 |          3 |    3 |          3
 Desk Lamp                   |     2 |          4 |    4 |          4
 Mechanical Keyboard         |     2 |          5 |    4 |          4
 Noise-Cancelling Headphones |     2 |          6 |    4 |          4
 PostgreSQL in Practice      |     2 |          7 |    4 |          4
 Ergonomic Chair             |     1 |          8 |    8 |          5
 Monitor Stand               |     1 |          9 |    8 |          5
(9 rows)
```

Four products sold 2 units, so they share rank 4, and the next rank is 8. `name` is in the `ROW_NUMBER()` window to break ties. Without it, the order of tied rows is not fixed.

## Running total and LAG

When you use `SUM()` with `ORDER BY` in the window, each row gets the sum of all rows up to and including itself. That is a running total. `LAG(column)` returns the value of that column from the previous row in the window. This query shows both for revenue by order date, without cancelled orders:

```sql
WITH order_totals AS (
    SELECT o.id, o.ordered_at, SUM(oi.quantity * oi.unit_price) AS total
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id = o.id
    WHERE o.status <> 'cancelled'
    GROUP BY o.id
)
SELECT id AS order_id,
       ordered_at::date AS ordered_on,
       total,
       SUM(total) OVER (ORDER BY ordered_at) AS running_total,
       LAG(total) OVER (ORDER BY ordered_at) AS previous_total
FROM order_totals
ORDER BY ordered_at;
```

```text
 order_id | ordered_on | total  | running_total | previous_total 
----------+------------+--------+---------------+----------------
        1 | 2026-02-03 |  38.49 |         38.49 |               
        2 | 2026-02-10 |  89.90 |        128.39 |          38.49
        3 | 2026-03-01 |  66.00 |        194.39 |          89.90
        4 | 2026-03-12 | 149.00 |        343.39 |          66.00
        5 | 2026-03-20 |  84.48 |        427.87 |         149.00
        7 | 2026-04-15 |  72.00 |        499.87 |          84.48
        8 | 2026-05-01 | 124.40 |        624.27 |          72.00
        9 | 2026-05-18 |  63.99 |        688.26 |         124.40
       10 | 2026-06-03 |  45.00 |        733.26 |          63.99
       11 | 2026-06-09 | 171.50 |        904.76 |          45.00
       12 | 2026-06-20 |  93.99 |        998.75 |         171.50
(11 rows)
```

The first order has no previous row, so `previous_total` is `NULL`. With `previous_total` next to `total`, you can see if each order was bigger or smaller than the one before. `LEAD(column)` does the opposite and reads the next row.

## Filtering on a window function

PostgreSQL computes window functions after `WHERE`, so a window function in `WHERE` fails with `ERROR:  window functions are not allowed in WHERE`. Compute the window function in a CTE or subquery first, then filter the result. This finds the most expensive product in each category:

```sql
WITH ranked AS (
    SELECT name, category, price,
           ROW_NUMBER() OVER (PARTITION BY category ORDER BY price DESC) AS position
    FROM products
)
SELECT category, name, price
FROM ranked
WHERE position = 1
ORDER BY category;
```

```text
  category   |            name             | price  
-------------+-----------------------------+--------
 Books       | PostgreSQL in Practice      |  39.00
 Electronics | Noise-Cancelling Headphones | 149.00
 Office      | Ergonomic Chair             | 249.00
(3 rows)
```

Window functions keep every row and add a value computed over a group of rows: a rank, a running total or the value from the row before. The PostgreSQL [tutorial on window functions](https://www.postgresql.org/docs/current/tutorial-window.html) has more examples. The next chapter shows how indexes make queries faster.
