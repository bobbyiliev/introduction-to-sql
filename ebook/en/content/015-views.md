# Views

A view is a saved query with a name. Once you create it, you can query the view as if it were a table. Views let you write a long query once and reuse it, and they give other people a simple table to read instead of a join they have to remember.

## Creating a view

Many reports in the shop need the total of each order. The total is not stored anywhere. You have to join `orders` and `order_items` and add up `quantity * unit_price`. Save that query as a view with `CREATE VIEW`:

```sql
CREATE VIEW order_totals AS
SELECT o.id AS order_id,
       o.customer_id,
       o.ordered_at,
       o.status,
       SUM(oi.quantity * oi.unit_price) AS total
FROM orders AS o
JOIN order_items AS oi ON oi.order_id = o.id
GROUP BY o.id;
```

```text
CREATE VIEW
```

You can list `o.customer_id`, `o.ordered_at` and `o.status` without adding them to `GROUP BY` because `o.id` is the primary key of `orders`. PostgreSQL knows that each `id` has only one value for the other columns.

A view does not store any rows. PostgreSQL saves the query, and runs it again each time you read from the view.

## Querying a view

Read from the view the same way you read from a table (output shortened):

```sql
SELECT * FROM order_totals ORDER BY order_id;
```

```text
 order_id | customer_id |       ordered_at       |  status   | total  
----------+-------------+------------------------+-----------+--------
        1 |           1 | 2026-02-03 10:15:00+00 | delivered |  38.49
        2 |           2 | 2026-02-10 14:02:00+00 | delivered |  89.90
        3 |           1 | 2026-03-01 09:30:00+00 | delivered |  66.00
...
(12 rows)
```

You can filter a view, sort it, and join it with other tables. This query finds the orders over 100 and the name of the customer who placed each one:

```sql
SELECT c.name, ot.order_id, ot.total
FROM order_totals AS ot
JOIN customers AS c ON c.id = ot.customer_id
WHERE ot.total > 100
ORDER BY ot.total DESC;
```

```text
    name     | order_id | total  
-------------+----------+--------
 Jonas Weber |        6 | 249.00
 Priya Patel |       11 | 171.50
 Sam Lee     |        4 | 149.00
 Emma Brown  |        8 | 124.40
(4 rows)
```

In psql, `\dv` lists the views in the current database:

```sql
\dv
```

```text
              List of views
 Schema |     Name     | Type |  Owner   
--------+--------------+------+----------
 public | order_totals | view | postgres
(1 row)
```

## Changing a view

To change the query behind a view, use `CREATE OR REPLACE VIEW`. This version adds an `items` column with the number of items in each order:

```sql
CREATE OR REPLACE VIEW order_totals AS
SELECT o.id AS order_id,
       o.customer_id,
       o.ordered_at,
       o.status,
       SUM(oi.quantity * oi.unit_price) AS total,
       SUM(oi.quantity) AS items
FROM orders AS o
JOIN order_items AS oi ON oi.order_id = o.id
GROUP BY o.id;
```

```text
CREATE VIEW
```

`SELECT * FROM order_totals` now returns the new `items` column as well. `CREATE OR REPLACE VIEW` can only add new columns at the end. It cannot remove columns, rename them or change their type. If you leave out a column, you get this error:

```text
ERROR:  cannot drop columns from view
```

In that case, drop the view and create it again.

## Dropping a view

`DROP VIEW` removes the view. The tables and their data stay as they are.

```sql
DROP VIEW order_totals;
```

```text
DROP VIEW
```

## Materialized views

A normal view runs its query every time. On large tables that can be slow. A materialized view runs the query once and stores the result on disk, like a table. Reading it is fast, but the stored result does not change when the data in the tables changes.

Create a materialized view with the revenue per product category:

```sql
CREATE MATERIALIZED VIEW category_sales AS
SELECT p.category,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items AS oi
JOIN products AS p ON p.id = oi.product_id
GROUP BY p.category;
```

```text
SELECT 3
```

```sql
SELECT * FROM category_sales ORDER BY category;
```

```text
  category   | revenue 
-------------+---------
 Books       |  202.95
 Electronics |  615.80
 Office      |  429.00
(3 rows)
```

Now Sam Lee adds an HD Webcam (59.99, in Electronics) to his pending order 10. This changes the data, so run `sample-db.sql` again later if you want to reset it.

```sql
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (10, 10, 1, 59.99);
```

```text
INSERT 0 1
```

Read the materialized view again. The Electronics revenue is still 615.80. The stored result is stale:

```sql
SELECT * FROM category_sales ORDER BY category;
```

```text
  category   | revenue 
-------------+---------
 Books       |  202.95
 Electronics |  615.80
 Office      |  429.00
(3 rows)
```

To update it, run `REFRESH MATERIALIZED VIEW`. PostgreSQL runs the query again and replaces the stored rows:

```sql
REFRESH MATERIALIZED VIEW category_sales;
```

```text
REFRESH MATERIALIZED VIEW
```

```sql
SELECT * FROM category_sales ORDER BY category;
```

```text
  category   | revenue 
-------------+---------
 Books       |  202.95
 Electronics |  675.79
 Office      |  429.00
(3 rows)
```

A refresh runs the whole query again, so on big tables it takes time. Many teams refresh on a schedule, for example every hour, and accept that the data can be up to an hour old. To remove a materialized view, use `DROP MATERIALIZED VIEW category_sales;`.

You can read more in the PostgreSQL documentation for [CREATE VIEW](https://www.postgresql.org/docs/current/sql-createview.html) and [materialized views](https://www.postgresql.org/docs/current/rules-materializedviews.html).

Use a view when you want a saved query that always shows current data, and a materialized view when reads must be fast and slightly old data is fine. In the "Live Queries with Materialize" chapter, you will see materialized views that stay up to date on their own.
