# DELETE

`DELETE` removes rows from a table. It uses the same `WHERE` clause as `SELECT` and `UPDATE`, and it has the same danger: without `WHERE`, it removes every row.

The examples change the `shop` data and assume you start from the original sample data. When you are done, run `sample-db.sql` again to get all the rows back.

## Delete rows with WHERE

The HD Webcam (id 10) was never ordered. Remove it from the shop:

```sql
DELETE FROM products WHERE id = 10;
```

```text
DELETE 1
```

As with `UPDATE`, psql shows how many rows were removed, and `DELETE 0` means nothing matched.

`DELETE FROM products;` with no `WHERE` would try to remove every product. Use the same habit as in the last chapter: run a `SELECT` with your `WHERE` first, and only then change `SELECT` to `DELETE`. A deleted row is gone. The only way to get it back is a backup (see the chapter on backups) or a transaction you have not committed yet (chapter 20).

## See what you deleted with RETURNING

`RETURNING` shows the rows that were removed. Lucia Rossi has no orders, so you can delete her account:

```sql
DELETE FROM customers WHERE id = 8 RETURNING name, email;
```

```text
    name     |       email       
-------------+-------------------
 Lucia Rossi | lucia@example.com
(1 row)

DELETE 1
```

## Foreign keys protect related rows

Alex Doe (id 1) has three orders. The `orders.customer_id` column is a foreign key that points to `customers.id`, so PostgreSQL does not let you delete him:

```sql
DELETE FROM customers WHERE id = 1;
```

```text
ERROR:  update or delete on table "customers" violates foreign key constraint "orders_customer_id_fkey" on table "orders"
DETAIL:  Key (id)=(1) is still referenced from table "orders".
```

Without this check, his orders would point to a customer who does not exist. To delete him you would first have to delete his orders. Products work the same way: you cannot delete a product that appears in `order_items`.

Deleting an order works differently. The `order_items.order_id` foreign key was created with `ON DELETE CASCADE`, so when you delete an order, PostgreSQL deletes its items too. Order 6 was cancelled and has one item:

```sql
SELECT order_id, product_id, quantity FROM order_items WHERE order_id = 6;
```

```text
 order_id | product_id | quantity 
----------+------------+----------
        6 |          8 |        1
(1 row)
```

```sql
DELETE FROM orders WHERE id = 6;
```

```text
DELETE 1
```

```sql
SELECT order_id, product_id, quantity FROM order_items WHERE order_id = 6;
```

```text
 order_id | product_id | quantity 
----------+------------+----------
(0 rows)
```

psql reported `DELETE 1` for the order, but the item row is gone as well. What a foreign key does on delete is set when the table is created: look at `REFERENCES orders (id) ON DELETE CASCADE` in `sample-db.sql`.

## Delete using another table

To decide which rows to delete based on another table, PostgreSQL adds a `USING` clause. It works like `FROM` in `UPDATE`. This removes the pending orders of the customer with the email `sam@example.com`:

```sql
DELETE FROM orders
USING customers
WHERE orders.customer_id = customers.id
  AND customers.email = 'sam@example.com'
  AND orders.status = 'pending'
RETURNING orders.id, orders.status;
```

```text
 id | status  
----+---------
 10 | pending
(1 row)

DELETE 1
```

Order 10 and, because of `ON DELETE CASCADE`, its order items are gone. Sam Lee's delivered order stays.

> MySQL writes this as `DELETE orders FROM orders JOIN customers ON ... WHERE ...`.

## TRUNCATE

`TRUNCATE order_items;` removes all rows from a table at once. It is much faster than `DELETE` on large tables, because it does not look at the rows one by one, but it has no `WHERE` and does not fire `ON DELETE` triggers. Use `DELETE` to remove some rows and `TRUNCATE` to empty a table completely. PostgreSQL refuses to truncate a table that other tables reference, such as `customers`, unless you add `CASCADE`.

## Summary

* `DELETE FROM table WHERE condition` removes rows. Without `WHERE`, it removes all of them.
* `RETURNING` shows the deleted rows, and `DELETE ... USING` uses data from another table.
* A foreign key stops you from deleting a row that other rows still point to, unless it was created with `ON DELETE CASCADE`.
* `TRUNCATE` empties a whole table quickly.

Remember to run `sample-db.sql` again to reset the data before the next chapter, where you combine tables with `JOIN`.
