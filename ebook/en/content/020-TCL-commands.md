# Transactions

A transaction groups several SQL statements into one unit of work. Either all of them succeed, or none of them do. Transactions keep your data correct when a change needs more than one statement, or when something fails halfway.

The examples in this chapter change data. Run `sample-db.sql` again at any time to reset the `shop` database.

## All or nothing

Think about placing an order in the shop. You need one row in `orders` and one or more rows in `order_items`. If the first `INSERT` works and the second one fails, you are left with an order that has no items. A transaction prevents that: the order and its items are saved together, or not at all.

## Autocommit

So far, every statement you ran was saved as soon as it finished. psql works in autocommit mode: outside a transaction, each statement is its own small transaction and is committed right away. You cannot undo it.

To group statements, start a transaction yourself.

## BEGIN and COMMIT

`BEGIN` starts a transaction. `COMMIT` saves all its changes at once. Lucia Rossi places her first order:

```sql
BEGIN;
INSERT INTO orders (customer_id, status) VALUES (8, 'pending') RETURNING id;
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (13, 10, 1, 59.99),
       (13, 7, 2, 4.50);
COMMIT;
```

```text
BEGIN
 id 
----
 13
(1 row)

INSERT 0 1
INSERT 0 2
COMMIT
```

The new order got id 13, and the second `INSERT` uses that id. Until `COMMIT`, other sessions connected to the database do not see the new rows. After `COMMIT`, everyone sees the order and its items together.

Inside a transaction, the psql prompt changes from `shop=#` to `shop=*#`, so you can see that a transaction is open.

> `START TRANSACTION` is the SQL standard spelling of `BEGIN`, and it works in PostgreSQL and MySQL.

## ROLLBACK

`ROLLBACK` cancels the transaction and throws away every change made since `BEGIN`. Say you meant to delete the items of one order, but forgot the `WHERE` clause:

```sql
BEGIN;
DELETE FROM order_items;
SELECT count(*) FROM order_items;
```

```text
BEGIN
DELETE 22
 count 
-------
     0
(1 row)
```

All 22 rows are gone, but only inside your transaction. Roll it back:

```sql
ROLLBACK;
SELECT count(*) FROM order_items;
```

```text
ROLLBACK
 count 
-------
    22
(1 row)
```

The rows are back. This is a good habit: when you run a risky `UPDATE` or `DELETE` by hand, start with `BEGIN`, check the result, and then `COMMIT` or `ROLLBACK`.

## An error aborts the transaction

If a statement fails inside a transaction, PostgreSQL marks the whole transaction as failed. Here Maria Garcia's new order has an item with a product that does not exist:

```sql
BEGIN;
INSERT INTO orders (customer_id) VALUES (2) RETURNING id;
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (14, 99, 1, 10.00);
SELECT * FROM orders WHERE id = 14;
```

```text
BEGIN
 id 
----
 14
(1 row)

INSERT 0 1
ERROR:  insert or update on table "order_items" violates foreign key constraint "order_items_product_id_fkey"
DETAIL:  Key (product_id)=(99) is not present in table "products".
ERROR:  current transaction is aborted, commands ignored until end of transaction block
```

After the error, PostgreSQL refuses every other statement in the transaction, even a plain `SELECT`. The psql prompt shows this as `shop=!#`. The only thing you can do is end the transaction. Even `COMMIT` now rolls back, and psql says so:

```sql
COMMIT;
SELECT * FROM orders WHERE id = 14;
```

```text
ROLLBACK
 id | customer_id | ordered_at | status 
----+-------------+------------+--------
(0 rows)
```

The order without items was never saved. This is the all-or-nothing rule at work.

The id 14 is still used up, though. Identity columns do not go back on rollback, so the next order gets id 15. Gaps in ids are normal and nothing to worry about.

> MySQL behaves differently here. After most errors, only the failed statement is undone, the transaction stays open and the next statements still run. You have to decide yourself whether to roll back.

## SAVEPOINT

A savepoint is a marker inside a transaction. `ROLLBACK TO SAVEPOINT` undoes the changes made after the marker and keeps the ones before it. The transaction stays open.

```sql
BEGIN;
UPDATE products SET price = 21.99 WHERE id = 1;
SAVEPOINT before_stock;
UPDATE products SET stock = 0;
```

```text
BEGIN
UPDATE 1
SAVEPOINT
UPDATE 10
```

The second `UPDATE` changed all 10 products instead of one. Go back to the savepoint, run the correct statement, and commit:

```sql
ROLLBACK TO SAVEPOINT before_stock;
UPDATE products SET stock = stock + 20 WHERE id = 9;
COMMIT;
SELECT id, name, price, stock FROM products WHERE id IN (1, 9) ORDER BY id;
```

```text
ROLLBACK
UPDATE 1
COMMIT
 id |     name      | price | stock 
----+---------------+-------+-------
  1 | SQL Basics    | 21.99 |   120
  9 | Monitor Stand | 45.00 |    20
(2 rows)
```

The new price of SQL Basics was kept, the stock of every product except the Monitor Stand is unchanged, and the Monitor Stand got 20 new units. `ROLLBACK TO SAVEPOINT` also clears an error, so you can use a savepoint to recover from a failed statement without losing the whole transaction.

## ACID

You will often see transactions described with the word ACID. In plain words:

- **Atomic**: all statements in a transaction succeed, or none of them do.
- **Consistent**: a transaction cannot leave the data in a state that breaks your rules, such as constraints and foreign keys.
- **Isolated**: transactions running at the same time do not see each other's unfinished changes.
- **Durable**: once `COMMIT` returns, the change is safe, even if the server crashes a second later.

PostgreSQL gives you all four for every transaction. The [PostgreSQL tutorial on transactions](https://www.postgresql.org/docs/current/tutorial-transactions.html) has more details.

Use a transaction whenever a change needs more than one statement. The next chapter shows how to control who can read and change your data.
