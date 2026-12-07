# Combining Queries

A join puts columns from different tables side by side. `UNION`, `INTERSECT` and `EXCEPT` work in the other direction: they stack the rows of two queries into one result. Use them when you have two lists of the same kind of thing and want everything, the overlap, or the difference.

## A second table for this chapter

To have two lists of cities to compare, create a small `suppliers` table next to the shop tables:

```sql
CREATE TABLE suppliers (
    id   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL,
    city text NOT NULL
);

INSERT INTO suppliers (name, city) VALUES
    ('Paper and Co', 'London'),
    ('Tech Parts',   'Berlin'),
    ('Book House',   'Paris');
```

```text
CREATE TABLE
INSERT 0 3
```

`sample-db.sql` does not remove this table, so drop it at the end of the chapter.

## UNION ALL

`UNION ALL` returns every row from the first query followed by every row from the second. This lists the city of every customer and every supplier, with a column that says where each row came from:

```sql
SELECT city, 'customer' AS source FROM customers
UNION ALL
SELECT city, 'supplier' FROM suppliers
ORDER BY city, source;
```

```text
  city   |  source  
---------+----------
 Berlin  | customer
 Berlin  | supplier
 London  | customer
 London  | customer
 London  | supplier
 Madrid  | customer
 Madrid  | customer
 Paris   | supplier
 Tokyo   | customer
 Toronto | customer
         | customer
(11 rows)
```

London appears three times and Madrid twice, because `UNION ALL` keeps duplicates. The empty city at the end is Emma Brown's `NULL`.

## UNION

`UNION` removes duplicate rows from the combined result. To get each city once:

```sql
SELECT city FROM customers
UNION
SELECT city FROM suppliers
ORDER BY city;
```

```text
  city   
---------
 Berlin
 London
 Madrid
 Paris
 Tokyo
 Toronto
 
(7 rows)
```

Removing duplicates means PostgreSQL has to sort or hash the whole result, which takes extra work on large tables. Use `UNION ALL` when you know there are no duplicates or you want to keep them.

## The rules

* Both queries must return the same number of columns.
* Columns in the same position must have compatible types. A `text` column cannot be stacked on an `integer` column.
* The column names come from the first query.
* `ORDER BY` goes once, at the end, and sorts the combined result.

If the column counts differ, PostgreSQL refuses to run the query:

```sql
SELECT name, city FROM customers
UNION
SELECT name FROM suppliers;
```

```text
ERROR:  each UNION query must have the same number of columns
LINE 3: SELECT name FROM suppliers;
               ^
```

## INTERSECT

`INTERSECT` returns only the rows that appear in both queries. Cities that have both customers and suppliers:

```sql
SELECT city FROM customers
INTERSECT
SELECT city FROM suppliers
ORDER BY city;
```

```text
  city  
--------
 Berlin
 London
(2 rows)
```

It works with any two lists. Customers who have both a delivered and a pending order:

```sql
SELECT customer_id FROM orders WHERE status = 'delivered'
INTERSECT
SELECT customer_id FROM orders WHERE status = 'pending'
ORDER BY customer_id;
```

```text
 customer_id 
-------------
           1
           3
(2 rows)
```

## EXCEPT

`EXCEPT` returns the rows of the first query that do not appear in the second. The order of the two queries matters. Cities with customers but no supplier:

```sql
SELECT city FROM customers
EXCEPT
SELECT city FROM suppliers
ORDER BY city;
```

```text
  city   
---------
 Madrid
 Tokyo
 Toronto
 
(4 rows)
```

The empty row is the `NULL` city again. Unlike `=` in a `WHERE` clause, these operators treat two `NULL` values as equal, the same way `DISTINCT` does.

Products that have never been ordered, as a list of ids:

```sql
SELECT id FROM products
EXCEPT
SELECT product_id FROM order_items;
```

```text
 id 
----
 10
(1 row)
```

Product 10 is the HD Webcam. Like `UNION`, both `INTERSECT` and `EXCEPT` remove duplicates. Add `ALL` (`INTERSECT ALL`, `EXCEPT ALL`) to keep them.

## Clean up

Remove the `suppliers` table when you are done:

```sql
DROP TABLE suppliers;
```

```text
DROP TABLE
```

## Summary

* `UNION ALL` stacks two results and keeps every row. `UNION` also removes duplicates.
* `INTERSECT` keeps rows found in both results, and `EXCEPT` keeps rows from the first that are not in the second.
* Both queries need the same number of columns with compatible types, and `ORDER BY` goes at the end.

See [combining queries](https://www.postgresql.org/docs/current/queries-union.html) in the PostgreSQL documentation for the details. The next chapter shows how to save a query under a name with a view.
