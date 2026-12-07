# Tables

Tables hold all the data in a relational database. In this chapter you create tables, add rules that keep the data correct, connect tables with keys, and change or remove tables later.

## A database to practice in

Use a separate database for the examples in this chapter, so the `shop` data stays as it is. In `psql`, run:

```sql
CREATE DATABASE demo;
```

```text
CREATE DATABASE
```

Then connect to it:

```sql
\c demo
```

```text
You are now connected to database "demo" as user "postgres".
```

## Data types

Every column has a data type. The type decides what values the column accepts and how PostgreSQL compares and sorts them. These types cover most needs:

| Type | Holds | Example value |
|------|-------|---------------|
| `integer` | Whole numbers up to about 2.1 billion | `42` |
| `bigint` | Larger whole numbers | `9000000000` |
| `numeric(p, s)` | Exact decimal numbers, `p` digits with `s` after the point. Use it for money | `149.00` |
| `text` | Text of any length | `'Alex Doe'` |
| `varchar(n)` | Text of at most `n` characters | `'UK'` |
| `boolean` | `true` or `false` | `true` |
| `date` | A calendar date | `'2026-06-01'` |
| `timestamptz` | A date and time, with time zone | `'2026-06-01 10:15:00+00'` |

In PostgreSQL, `text` and `varchar(n)` are equally fast. Use `text` unless you want the database to enforce a maximum length. Avoid `real` and `double precision` for money, because they store approximate values. The [data types documentation](https://www.postgresql.org/docs/current/datatype.html) lists all the others.

## Creating a table

`CREATE TABLE` takes the table name and a list of columns, each with its type:

```sql
CREATE TABLE suppliers (
    id      integer,
    name    text,
    email   varchar(255),
    country text,
    active  boolean
);
```

```text
CREATE TABLE
```

Check that the table exists with `\dt`:

```sql
\dt
```

```text
            List of tables
 Schema |   Name    | Type  |  Owner   
--------+-----------+-------+----------
 public | suppliers | table | postgres
(1 row)
```

This table works, but it accepts anything: a supplier with no name, two suppliers with the same `id`, or a duplicate email. Drop it so you can create a better version:

```sql
DROP TABLE suppliers;
```

```text
DROP TABLE
```

## Constraints

Constraints are rules that the database checks on every change. If a row breaks a rule, PostgreSQL rejects it with an error. Here is the same table with constraints:

```sql
CREATE TABLE suppliers (
    id         integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name       text NOT NULL,
    email      varchar(255) UNIQUE,
    country    text NOT NULL DEFAULT 'UK',
    rating     integer CHECK (rating BETWEEN 1 AND 5),
    active     boolean NOT NULL DEFAULT true,
    created_at timestamptz NOT NULL DEFAULT now()
);
```

```text
CREATE TABLE
```

- `GENERATED ALWAYS AS IDENTITY`: PostgreSQL fills in `id` with the next number (1, 2, 3, ...).
- `PRIMARY KEY`: `id` identifies each row. It must be unique and cannot be empty.
- `NOT NULL`: the column must have a value.
- `UNIQUE`: no two rows can have the same value. `NULL` values do not count as duplicates.
- `DEFAULT`: the value to use when an insert does not give one.
- `CHECK`: a condition every row must meet.

Add a supplier. The `INSERT` statement has its own chapter later. For now, note that it leaves out `id`, `country`, `active` and `created_at`:

```sql
INSERT INTO suppliers (name, email, rating)
VALUES ('Paper Mill Ltd', 'sales@papermill.example.com', 4);
```

```text
INSERT 0 1
```

```sql
SELECT id, name, country, rating, active FROM suppliers;
```

```text
 id |      name      | country | rating | active 
----+----------------+---------+--------+--------
  1 | Paper Mill Ltd | UK      |      4 | t
(1 row)
```

PostgreSQL generated the `id` and used the defaults. Now try to break the rules. A supplier without a name:

```sql
INSERT INTO suppliers (email) VALUES ('info@example.com');
```

```text
ERROR:  null value in column "name" of relation "suppliers" violates not-null constraint
DETAIL:  Failing row contains (2, null, info@example.com, UK, null, t, 2026-12-07 11:05:47.305611+00).
```

An email that is already used:

```sql
INSERT INTO suppliers (name, email) VALUES ('Copy Cat', 'sales@papermill.example.com');
```

```text
ERROR:  duplicate key value violates unique constraint "suppliers_email_key"
DETAIL:  Key (email)=(sales@papermill.example.com) already exists.
```

A rating outside 1 to 5:

```sql
INSERT INTO suppliers (name, rating) VALUES ('Bad Rating Inc', 9);
```

```text
ERROR:  new row for relation "suppliers" violates check constraint "suppliers_rating_check"
DETAIL:  Failing row contains (4, Bad Rating Inc, null, UK, 9, t, 2026-12-07 11:05:47.305815+00).
```

With `GENERATED ALWAYS`, you cannot set `id` yourself either:

```sql
INSERT INTO suppliers (id, name) VALUES (100, 'Manual Id');
```

```text
ERROR:  cannot insert a non-DEFAULT value into column "id"
DETAIL:  Column "id" is an identity column defined as GENERATED ALWAYS.
HINT:  Use OVERRIDING SYSTEM VALUE to override.
```

> In MySQL, you write `id INT AUTO_INCREMENT PRIMARY KEY` instead. Older PostgreSQL code uses `serial`. Identity columns are the standard SQL way and the one to use in new tables.

## Keys

Keys are the columns that identify rows and link tables together.

### Primary key

A **primary key** is the column, or set of columns, that identifies each row. Its values are unique and never `NULL`, and a table has at most one primary key. A generated number such as `suppliers.id` is a good choice, because it never changes, even when a supplier changes its name or email.

### Unique (candidate) keys

Other columns can also identify a row. In `customers`, no two people share an email, so `email` could have been the primary key. Columns like this are called **candidate keys**. You pick one as the primary key and mark the others `UNIQUE`, as `suppliers.email` is above.

### Foreign key

A **foreign key** is a column that points to the primary key of another table. The database only accepts values that exist in the other table. Create a `deliveries` table where each delivery belongs to a supplier:

```sql
CREATE TABLE deliveries (
    id           integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    supplier_id  integer NOT NULL REFERENCES suppliers (id),
    delivered_on date NOT NULL,
    boxes        integer NOT NULL CHECK (boxes > 0)
);
```

```text
CREATE TABLE
```

A delivery from supplier 1 works. A delivery from supplier 42, which does not exist, fails:

```sql
INSERT INTO deliveries (supplier_id, delivered_on, boxes) VALUES (1, '2026-06-01', 12);
```

```text
INSERT 0 1
```

```sql
INSERT INTO deliveries (supplier_id, delivered_on, boxes) VALUES (42, '2026-06-02', 3);
```

```text
ERROR:  insert or update on table "deliveries" violates foreign key constraint "deliveries_supplier_id_fkey"
DETAIL:  Key (supplier_id)=(42) is not present in table "suppliers".
```

A table can have many foreign keys. This rule is called referential integrity: every reference points to a row that exists.

### Composite key

A key can span more than one column. In the `shop` database, `order_items` uses `PRIMARY KEY (order_id, product_id)`. The same product can appear in many orders, and an order can have many products, but each product appears only once per order.

### Keys in the shop database

`sample-db.sql` uses all of these ideas. Connect to `shop` and look at the `orders` table:

```sql
\c shop
\d orders
```

```text
You are now connected to database "shop" as user "postgres".
                                    Table "public.orders"
   Column    |           Type           | Collation | Nullable |           Default            
-------------+--------------------------+-----------+----------+------------------------------
 id          | integer                  |           | not null | generated always as identity
 customer_id | integer                  |           | not null | 
 ordered_at  | timestamp with time zone |           | not null | now()
 status      | text                     |           | not null | 'pending'::text
Indexes:
    "orders_pkey" PRIMARY KEY, btree (id)
Check constraints:
    "orders_status_check" CHECK (status = ANY (ARRAY['pending'::text, 'shipped'::text, 'delivered'::text, 'cancelled'::text]))
Foreign-key constraints:
    "orders_customer_id_fkey" FOREIGN KEY (customer_id) REFERENCES customers(id)
Referenced by:
    TABLE "order_items" CONSTRAINT "order_items_order_id_fkey" FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE
```

You can see the identity primary key, the `CHECK` that limits `status` to four values, the foreign key to `customers`, and the foreign key from `order_items` that points back to `orders`. Go back to the practice database before you continue:

```sql
\c demo
```

```text
You are now connected to database "demo" as user "postgres".
```

PostgreSQL creates an index for every primary key and unique constraint, as the `Indexes:` section shows. Indexes make lookups fast, and they have their own chapter later in the book.

## Changing a table

`ALTER TABLE` changes an existing table without losing its data. Add a column, rename one, change a type, and drop a column:

```sql
ALTER TABLE suppliers ADD COLUMN phone text;
ALTER TABLE suppliers RENAME COLUMN country TO country_code;
ALTER TABLE suppliers ALTER COLUMN name TYPE varchar(100);
ALTER TABLE suppliers DROP COLUMN phone;
```

Each statement prints `ALTER TABLE`. Dropping a column deletes its data for good. Changing a type works only when the existing values fit the new type. Check the result:

```sql
\d suppliers
```

```text
                                   Table "public.suppliers"
    Column    |           Type           | Collation | Nullable |           Default            
--------------+--------------------------+-----------+----------+------------------------------
 id           | integer                  |           | not null | generated always as identity
 name         | character varying(100)   |           | not null | 
 email        | character varying(255)   |           |          | 
 country_code | text                     |           | not null | 'UK'::text
 rating       | integer                  |           |          | 
 active       | boolean                  |           | not null | true
 created_at   | timestamp with time zone |           | not null | now()
Indexes:
    "suppliers_pkey" PRIMARY KEY, btree (id)
    "suppliers_email_key" UNIQUE CONSTRAINT, btree (email)
Check constraints:
    "suppliers_rating_check" CHECK (rating >= 1 AND rating <= 5)
Referenced by:
    TABLE "deliveries" CONSTRAINT "deliveries_supplier_id_fkey" FOREIGN KEY (supplier_id) REFERENCES suppliers(id)
```

To rename the whole table:

```sql
ALTER TABLE suppliers RENAME TO vendors;
```

```text
ALTER TABLE
```

## Creating a table from a query

`CREATE TABLE ... AS` creates a new table from the result of a query, with the same columns and a copy of the rows. It does not copy constraints or defaults.

```sql
CREATE TABLE vendors_copy AS SELECT * FROM vendors;
```

```text
SELECT 1
```

`SELECT 1` means that one row was copied.

## Emptying and removing tables

`TRUNCATE` deletes all rows from a table but keeps the table:

```sql
TRUNCATE deliveries;
```

```text
TRUNCATE TABLE
```

`DROP TABLE` removes the table and all its data. PostgreSQL does not let you drop a table that another table's foreign key points to:

```sql
DROP TABLE vendors;
```

```text
ERROR:  cannot drop table vendors because other objects depend on it
DETAIL:  constraint deliveries_supplier_id_fkey on table deliveries depends on table vendors
HINT:  Use DROP ... CASCADE to drop the dependent objects too.
```

Drop the table that holds the foreign key first:

```sql
DROP TABLE deliveries;
DROP TABLE vendors;
```

`IF EXISTS` avoids an error when the table is already gone, which is useful in scripts such as `sample-db.sql`:

```sql
DROP TABLE IF EXISTS vendors;
```

```text
NOTICE:  table "vendors" does not exist, skipping
DROP TABLE
```

There is no undo for `TRUNCATE` and `DROP TABLE` once they are committed, so check the table name before you press Enter.

## Summary

- `CREATE TABLE` defines columns and their types. Use `GENERATED ALWAYS AS IDENTITY` for generated ids.
- Constraints (`PRIMARY KEY`, `NOT NULL`, `UNIQUE`, `DEFAULT`, `CHECK`, `REFERENCES`) let the database reject bad data.
- A primary key identifies a row, a foreign key points to a row in another table, and a composite key uses more than one column.
- `ALTER TABLE` changes a table, `TRUNCATE` empties it, and `DROP TABLE` removes it.

For every option, see the [CREATE TABLE](https://www.postgresql.org/docs/current/sql-createtable.html) and [constraints](https://www.postgresql.org/docs/current/ddl-constraints.html) documentation. The next chapter looks at the general shape of SQL statements.
