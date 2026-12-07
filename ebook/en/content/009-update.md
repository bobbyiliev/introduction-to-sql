# UPDATE

`UPDATE` changes values in rows that already exist. You choose the rows with the same `WHERE` clause you used with `SELECT`, and you set new values with `SET`.

The examples change the `shop` data and assume you start from the original sample data. To reset it, run `sample-db.sql` again.

## Update one row

Emma Brown has no city yet. First look at the row you want to change:

```sql
SELECT id, name, city FROM customers WHERE id = 6;
```

```text
 id |    name    | city 
----+------------+------
  6 | Emma Brown | 
(1 row)
```

Then run `UPDATE` with the same `WHERE`:

```sql
UPDATE customers SET city = 'Dublin' WHERE id = 6;
```

```text
UPDATE 1
```

psql tells you how many rows changed. If `WHERE` matches no rows, you see `UPDATE 0`, and that is not an error.

## Always use WHERE

Without `WHERE`, `UPDATE` changes every row in the table, and there is no undo. Before you run an `UPDATE`, run a `SELECT` with the same `WHERE` and check that it returns the rows you expect, and only those. To change one row, use its primary key in `WHERE`, because a name may match more rows than you think.

If you want a safety net, start a transaction with `BEGIN`. You can then check the result and undo it with `ROLLBACK`. Here the `WHERE` is missing by mistake:

```sql
BEGIN;
UPDATE products SET price = 0;
ROLLBACK;
```

```text
BEGIN
UPDATE 10
ROLLBACK
```

`UPDATE 10` shows that every product was changed, and `ROLLBACK` put the old prices back. Chapter 20 covers transactions.

## Update several columns

Separate the columns in `SET` with commas. The Monitor Stand (id 9) is back in stock at a new price:

```sql
UPDATE products SET price = 42.00, stock = 25 WHERE id = 9;
```

```text
UPDATE 1
```

## Use the current value in an expression

The new value can be calculated from the old one. When someone buys a Mechanical Keyboard, reduce its stock by one. `RETURNING` shows the row after the change, the same way it did for `INSERT`:

```sql
UPDATE products SET stock = stock - 1 WHERE id = 3 RETURNING name, stock;
```

```text
        name         | stock 
---------------------+-------
 Mechanical Keyboard |    29
(1 row)

UPDATE 1
```

Raise the price of all books by 10 percent, rounded to cents:

```sql
UPDATE products SET price = ROUND(price * 1.10, 2) WHERE category = 'Books' RETURNING name, price;
```

```text
          name          | price 
------------------------+-------
 SQL Basics             | 27.49
 PostgreSQL in Practice | 42.90
(2 rows)

UPDATE 2
```

Constraints still apply. The `status` column of `orders` only accepts four values, so a typo fails:

```sql
UPDATE orders SET status = 'lost' WHERE id = 1;
```

```text
ERROR:  new row for relation "orders" violates check constraint "orders_status_check"
DETAIL:  Failing row contains (1, 1, 2026-02-03 10:15:00+00, lost).
```

## Update using another table

Sometimes the rows to change depend on data in a different table. PostgreSQL lets you add a `FROM` clause to `UPDATE` and connect the tables in `WHERE`. This ships every pending order from a customer in Toronto:

```sql
UPDATE orders
SET status = 'shipped'
FROM customers
WHERE orders.customer_id = customers.id
  AND customers.city = 'Toronto'
  AND orders.status = 'pending'
RETURNING orders.id, orders.status;
```

```text
 id | status  
----+---------
 10 | shipped
(1 row)

UPDATE 1
```

Both tables have an `id` column, so you write `orders.id` and `customers.id` to say which one you mean. Chapter 11 explains how to connect tables in detail with `JOIN`.

> MySQL writes this with a join instead: `UPDATE orders JOIN customers ON ... SET ...`.

## Summary

* `UPDATE table SET column = value WHERE condition` changes existing rows.
* Without `WHERE`, every row changes. Run the same `WHERE` as a `SELECT` first.
* `SET` can change several columns and can use the current values, as in `stock = stock - 1`.
* `RETURNING` shows the changed rows, and `UPDATE ... FROM` uses data from another table.

In the next chapter you will remove rows with `DELETE`.
