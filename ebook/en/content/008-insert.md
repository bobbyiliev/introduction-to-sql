# INSERT

`INSERT` adds new rows to a table. This chapter shows how to insert one row or many, how default values and generated ids work, and how to handle a row that already exists.

The examples change the `shop` data. Run them in order on a fresh copy of the sample database. To start again at any time, run `sample-db.sql` again: it drops the tables and loads the original data.

## Insert one row

Write the table name, the columns you want to fill, and then the values in the same order:

```sql
INSERT INTO customers (name, email, city) VALUES ('Nora Hill', 'nora@example.com', 'Dublin');
```

```text
INSERT 0 1
```

The last number is the number of rows inserted. (The `0` is left over from old PostgreSQL versions and is always zero.)

You did not give an `id` or a `joined_on` date. PostgreSQL filled them in:

```sql
SELECT id, name, email, city FROM customers WHERE email = 'nora@example.com';
```

```text
 id |   name    |      email       |  city  
----+-----------+------------------+--------
  9 | Nora Hill | nora@example.com | Dublin
(1 row)
```

The `id` column is `GENERATED ALWAYS AS IDENTITY`, so PostgreSQL picks the next number. `joined_on` has `DEFAULT current_date`, so it got today's date. If you try to set the id yourself, you get an error:

```sql
INSERT INTO products (id, name, category, price) VALUES (99, 'Mouse Pad', 'Office', 7.50);
```

```text
ERROR:  cannot insert a non-DEFAULT value into column "id"
DETAIL:  Column "id" is an identity column defined as GENERATED ALWAYS.
HINT:  Use OVERRIDING SYSTEM VALUE to override.
```

Let the database generate ids. The numbers can have gaps, for example after a failed insert, and that is normal.

> In MySQL, the same column is written `id INT AUTO_INCREMENT PRIMARY KEY`.

## Always write the column list

You can leave out the column list. Then you must give a value for every column, in the order the table defines them:

```sql
INSERT INTO products VALUES (DEFAULT, 'Laptop Sleeve', 'Electronics', 19.90, 40);
```

```text
INSERT 0 1
```

This works, but it breaks as soon as someone adds or reorders a column, and the reader has to look up the table to know which value goes where. Write the column list every time.

## Insert several rows

Put several groups of values after `VALUES`, separated by commas. One statement with many rows is faster than many statements with one row each:

```sql
INSERT INTO products (name, category, price, stock) VALUES
    ('Mouse Pad', 'Office', 7.50, 200),
    ('SQL Cookbook', 'Books', 44.00, 15),
    ('Phone Stand', 'Office', 12.00, 80);
```

```text
INSERT 0 3
```

## Default values

A column you leave out gets its default value. The `stock` column of `products` has `DEFAULT 0`:

```sql
INSERT INTO products (name, category, price) VALUES ('Whiteboard', 'Office', 35.00);
```

```text
INSERT 0 1
```

```sql
SELECT id, name, stock FROM products WHERE name = 'Whiteboard';
```

```text
 id |    name    | stock 
----+------------+-------
 15 | Whiteboard |     0
(1 row)
```

A column with no default gets `NULL`. If that column is `NOT NULL`, the insert fails. You can also write the keyword `DEFAULT` in place of a value, as in the `Laptop Sleeve` example above.

## Get the new row back with RETURNING

After an insert you often need the new id, for example to add order items to a new order. `RETURNING` gives you columns of the inserted row, so you do not need a second query:

```sql
INSERT INTO orders (customer_id) VALUES (8) RETURNING id, status;
```

```text
 id | status  
----+---------
 13 | pending
(1 row)

INSERT 0 1
```

Lucia Rossi now has her first order. `status` and `ordered_at` came from their defaults. Use the returned id for the order items:

```sql
INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES (13, 10, 1, 59.99);
```

```text
INSERT 0 1
```

`RETURNING` also works with `UPDATE` and `DELETE`, as the next chapters show.

## Insert rows from a query

`INSERT ... SELECT` copies the result of a query into a table. To try it, create a small `newsletter` table:

```sql
CREATE TABLE newsletter (
    email text PRIMARY KEY,
    name  text NOT NULL
);
```

```text
CREATE TABLE
```

Add every customer from London to it:

```sql
INSERT INTO newsletter (email, name)
SELECT email, name FROM customers WHERE city = 'London';
```

```text
INSERT 0 2
```

```sql
SELECT * FROM newsletter;
```

```text
       email       |    name     
-------------------+-------------
 alex@example.com  | Alex Doe
 priya@example.com | Priya Patel
(2 rows)
```

The columns of the `SELECT` must match the column list in number and type. There is no `VALUES` keyword.

## Rows that already exist: ON CONFLICT

The `email` column of `customers` is `UNIQUE`. If you insert an email that is already there, PostgreSQL stops with an error:

```sql
INSERT INTO customers (name, email, city) VALUES ('Alex Doe', 'alex@example.com', 'Paris');
```

```text
ERROR:  duplicate key value violates unique constraint "customers_email_key"
DETAIL:  Key (email)=(alex@example.com) already exists.
```

`ON CONFLICT` tells PostgreSQL what to do instead. `DO NOTHING` skips the row without an error:

```sql
INSERT INTO customers (name, email, city) VALUES ('Alex Doe', 'alex@example.com', 'Paris')
ON CONFLICT (email) DO NOTHING;
```

```text
INSERT 0 0
```

`DO UPDATE` changes the existing row instead. This is often called an "upsert" (update or insert). `EXCLUDED` is the row you tried to insert:

```sql
INSERT INTO customers (name, email, city) VALUES ('Alex Doe', 'alex@example.com', 'Paris')
ON CONFLICT (email) DO UPDATE SET city = EXCLUDED.city
RETURNING id, name, city;
```

```text
 id |   name   | city  
----+----------+-------
  1 | Alex Doe | Paris
(1 row)

INSERT 0 1
```

Alex Doe keeps id 1 and now lives in Paris. `ON CONFLICT` needs a unique constraint or primary key on the columns you name in the parentheses.

> In MySQL, the same idea is `INSERT IGNORE` or `ON DUPLICATE KEY UPDATE`.

## Summary

* `INSERT INTO table (columns) VALUES (...)` adds rows. Always write the column list.
* Leave out identity and default columns, and PostgreSQL fills them in.
* `RETURNING` gives you the new row, including its generated id.
* `INSERT ... SELECT` copies rows from a query.
* `ON CONFLICT DO NOTHING` and `ON CONFLICT DO UPDATE` handle duplicates of a unique value.

In the next chapter you will change existing rows with `UPDATE`.
