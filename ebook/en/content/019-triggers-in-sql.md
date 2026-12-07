# Triggers

A trigger runs code automatically when rows in a table are inserted, updated or deleted. You can use triggers to keep related data in sync, to clean up values before they are saved, or to keep a history of changes.

## How triggers work in PostgreSQL

A trigger in PostgreSQL has two parts:

1. A **trigger function** that holds the code. You write it with `CREATE FUNCTION ... RETURNS trigger`, usually in PL/pgSQL, the procedural language that comes with PostgreSQL.
2. The **trigger** itself, created with `CREATE TRIGGER`. It says which table and which event (`INSERT`, `UPDATE` or `DELETE`) run the function, and when: `BEFORE` or `AFTER` the change.

Inside the function, two special variables hold the row:

- `NEW` is the new version of the row, for `INSERT` and `UPDATE`.
- `OLD` is the old version of the row, for `UPDATE` and `DELETE`.

`FOR EACH ROW` runs the function once for every row the statement changes. There is also `FOR EACH STATEMENT`, which runs once per statement, no matter how many rows it changes.

> In MySQL, you write the trigger code directly inside `CREATE TRIGGER`. PostgreSQL always calls a separate function, so several triggers can share one function.

## Example: lower the stock when a product is ordered

When a row is added to `order_items`, the shop should lower the `stock` of that product. First, create the trigger function:

```sql
CREATE FUNCTION reduce_stock()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE products
    SET stock = stock - NEW.quantity
    WHERE id = NEW.product_id;
    RETURN NEW;
END;
$$;
```

```text
CREATE FUNCTION
```

The `$$` signs mark the start and end of the function body, so you do not need to escape quotes inside it. `NEW.quantity` and `NEW.product_id` are the values of the row being inserted.

Next, connect the function to the table:

```sql
CREATE TRIGGER order_items_reduce_stock
AFTER INSERT ON order_items
FOR EACH ROW
EXECUTE FUNCTION reduce_stock();
```

```text
CREATE TRIGGER
```

The Desk Lamp has 60 in stock. Alex Doe adds two lamps to his pending order 12. This changes the data, so run `sample-db.sql` again when you want to reset it.

```sql
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (12, 6, 2, 27.00);
```

```text
INSERT 0 1
```

```sql
SELECT name, stock FROM products WHERE id = 6;
```

```text
   name    | stock 
-----------+-------
 Desk Lamp |    58
(1 row)
```

You did not touch `products`, but the trigger did.

## BEFORE triggers: change the row before it is saved

A `BEFORE` trigger runs before the row is written, so it can change `NEW`. Whatever the function returns is what PostgreSQL saves. If it returns `NULL`, the row is skipped. This trigger stores every email in lower case:

```sql
CREATE FUNCTION lowercase_email()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.email := lower(NEW.email);
    RETURN NEW;
END;
$$;

CREATE TRIGGER customers_lowercase_email
BEFORE INSERT OR UPDATE ON customers
FOR EACH ROW
EXECUTE FUNCTION lowercase_email();
```

```text
CREATE FUNCTION
CREATE TRIGGER
```

```sql
UPDATE customers
SET email = 'Lucia.Rossi@Example.com'
WHERE id = 8
RETURNING name, email;
```

```text
    name     |          email          
-------------+-------------------------
 Lucia Rossi | lucia.rossi@example.com
(1 row)

UPDATE 1
```

## Example: log price changes with OLD and NEW

An `AFTER UPDATE` trigger can compare the old and new row and record what changed. Create a table for the log:

```sql
CREATE TABLE price_changes (
    id         integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id integer NOT NULL REFERENCES products (id),
    old_price  numeric(10, 2) NOT NULL,
    new_price  numeric(10, 2) NOT NULL,
    changed_at timestamptz NOT NULL DEFAULT now()
);
```

```text
CREATE TABLE
```

The function adds a row to the log only when the price is different:

```sql
CREATE FUNCTION log_price_change()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.price <> OLD.price THEN
        INSERT INTO price_changes (product_id, old_price, new_price)
        VALUES (OLD.id, OLD.price, NEW.price);
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER products_log_price_change
AFTER UPDATE ON products
FOR EACH ROW
EXECUTE FUNCTION log_price_change();
```

```text
CREATE FUNCTION
CREATE TRIGGER
```

Now lower the price of all books by 10% and add stock to the Monitor Stand:

```sql
UPDATE products SET price = price * 0.9 WHERE category = 'Books';
UPDATE products SET stock = stock + 10 WHERE id = 9;
SELECT product_id, old_price, new_price FROM price_changes;
```

```text
UPDATE 2
UPDATE 1
 product_id | old_price | new_price 
------------+-----------+-----------
          1 |     24.99 |     22.49
          2 |     39.00 |     35.10
(2 rows)
```

The stock update did not add a row, because the price did not change.

## Listing triggers

In psql, `\d products` shows the triggers of a table at the end of its description (output shortened):

```sql
\d products
```

```text
...
Triggers:
    products_log_price_change AFTER UPDATE ON products FOR EACH ROW EXECUTE FUNCTION log_price_change()
```

To list the triggers of all tables, query the `information_schema.triggers` view.

## Dropping a trigger

`DROP TRIGGER` needs the name of the trigger and its table. The function stays until you drop it as well:

```sql
DROP TRIGGER customers_lowercase_email ON customers;
DROP FUNCTION lowercase_email();
```

```text
DROP TRIGGER
DROP FUNCTION
```

## When not to use triggers

Triggers are hidden. Someone who reads `INSERT INTO order_items` in your application code has no idea that it also changes `products`. One trigger can also fire another: the stock trigger above updates `products`, which runs the price log trigger too. This makes bugs hard to find.

Use triggers for small jobs that must always happen, whatever program changes the data, like an audit log. Keep business rules in your application code when you can, and use constraints like `CHECK` and `NOT NULL` for simple rules about valid data.

You can read more in the PostgreSQL documentation for [CREATE TRIGGER](https://www.postgresql.org/docs/current/sql-createtrigger.html) and [trigger functions in PL/pgSQL](https://www.postgresql.org/docs/current/plpgsql-trigger.html). The next chapter covers transactions, which make a group of changes succeed or fail together.
