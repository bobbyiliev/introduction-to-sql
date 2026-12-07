# Indexes

An index helps PostgreSQL find rows without reading the whole table. On small tables you will not notice a difference, but on tables with millions of rows, the right index can turn a slow query into a fast one.

## What an index is

Think of the index at the back of a book. To find every page that mentions "JOIN", you do not read the book from start to end. You look up "JOIN" in the index, which is sorted, and go straight to the pages it lists.

A database index works the same way. It is a separate, sorted structure that stores the values of one or more columns and points to the rows that hold them. The default index type in PostgreSQL is a B-tree, which works for `=`, `<`, `>`, `BETWEEN` and sorting.

Without an index, PostgreSQL reads every row of the table and checks each one. This is called a sequential scan.

## Indexes you already have

PostgreSQL creates an index for every primary key and every `UNIQUE` constraint, because it needs a fast way to check that a new value is not already there. Look at the `customers` table with `\d`:

```sql
\d customers
```

```text
                         Table "public.customers"
  Column   |  Type   | Collation | Nullable |           Default            
-----------+---------+-----------+----------+------------------------------
 id        | integer |           | not null | generated always as identity
 name      | text    |           | not null | 
 email     | text    |           | not null | 
 city      | text    |           |          | 
 joined_on | date    |           | not null | CURRENT_DATE
Indexes:
    "customers_pkey" PRIMARY KEY, btree (id)
    "customers_email_key" UNIQUE CONSTRAINT, btree (email)
Referenced by:
    TABLE "orders" CONSTRAINT "orders_customer_id_fkey" FOREIGN KEY (customer_id) REFERENCES customers(id)
```

The `Indexes:` section lists two B-tree indexes: one for the primary key `id` and one for the unique `email` column.

A foreign key does not get an index automatically. The `orders.customer_id` column references `customers`, but it has no index.

> In MySQL, InnoDB creates an index for each foreign key on its own. In PostgreSQL you create it yourself.

## Creating an index

You often look up the orders of one customer, so `orders.customer_id` is a good column to index:

```sql
CREATE INDEX orders_customer_id_idx ON orders (customer_id);
```

```text
CREATE INDEX
```

A common naming style is `table_column_idx`. If you leave out the name, PostgreSQL picks one for you.

## Seeing the plan with EXPLAIN

`EXPLAIN` shows the plan PostgreSQL picked for a query, without running it:

```sql
EXPLAIN SELECT * FROM orders WHERE customer_id = 3;
```

```text
                      QUERY PLAN                       
-------------------------------------------------------
 Seq Scan on orders  (cost=0.00..1.15 rows=1 width=48)
   Filter: (customer_id = 3)
(2 rows)
```

`Seq Scan` means PostgreSQL still reads the whole table, even though the index exists. This is the right choice. The `orders` table has only 12 rows and fits in one data page. Reading that page is faster than looking in the index first. PostgreSQL estimates the cost of each plan and picks the cheapest one.

To see an index make a difference, you need more rows. Create a practice table with one million orders with `generate_series`, which returns a series of numbers. Each of the 10,000 customers gets 100 orders:

```sql
CREATE TABLE big_orders AS
SELECT n AS id,
       (n - 1) / 100 + 1 AS customer_id,
       timestamptz '2026-01-01' + n * interval '1 minute' AS ordered_at
FROM generate_series(1, 1000000) AS n;
```

```text
SELECT 1000000
```

Then collect statistics about the new table. PostgreSQL uses them to estimate the cost of each plan:

```sql
ANALYZE big_orders;
```

```text
ANALYZE
```

## EXPLAIN ANALYZE

`EXPLAIN ANALYZE` runs the query and shows the plan together with the real time each step took:

```sql
EXPLAIN ANALYZE SELECT * FROM big_orders WHERE customer_id = 4200;
```

```text
                                                         QUERY PLAN                                                          
-----------------------------------------------------------------------------------------------------------------------------
 Gather  (cost=1000.00..11658.33 rows=100 width=16) (actual time=3.440..8.117 rows=100.00 loops=1)
   Workers Planned: 2
   Workers Launched: 2
   Buffers: shared hit=5440
   ->  Parallel Seq Scan on big_orders  (cost=0.00..10648.33 rows=42 width=16) (actual time=3.892..6.346 rows=33.33 loops=3)
         Filter: (customer_id = 4200)
         Rows Removed by Filter: 333300
         Buffers: shared hit=5440
 Planning:
   Buffers: shared hit=35
 Planning Time: 0.080 ms
 Execution Time: 8.138 ms
(12 rows)
```

PostgreSQL scanned the whole table with three processes in parallel (`Gather` collects their results). It read 5,440 pages of data (`Buffers`) and threw away 999,900 rows to find 100. The very first run after you create the table can show more pages. Now add an index and run the same query:

```sql
CREATE INDEX big_orders_customer_id_idx ON big_orders (customer_id);
EXPLAIN ANALYZE SELECT * FROM big_orders WHERE customer_id = 4200;
```

```text
CREATE INDEX
                                                                   QUERY PLAN                                                                   
------------------------------------------------------------------------------------------------------------------------------------------------
 Index Scan using big_orders_customer_id_idx on big_orders  (cost=0.42..10.18 rows=100 width=16) (actual time=0.006..0.010 rows=100.00 loops=1)
   Index Cond: (customer_id = 4200)
   Index Searches: 1
   Buffers: shared hit=5
 Planning:
   Buffers: shared hit=70
 Planning Time: 0.116 ms
 Execution Time: 0.027 ms
(8 rows)
```

The plan is now an `Index Scan`. PostgreSQL read 5 pages instead of 5,440, and the query took 0.027 ms instead of 8 ms. Your times and numbers will be different, but the gap will be similar, and it grows as the table grows.

Be careful with `EXPLAIN ANALYZE` on `INSERT`, `UPDATE` or `DELETE`. It really runs the statement and changes the data.

## Multi-column indexes

An index can cover more than one column. If you often filter orders by customer and by date, one index can serve both:

```sql
CREATE INDEX orders_customer_id_ordered_at_idx ON orders (customer_id, ordered_at);
```

```text
CREATE INDEX
```

The order of the columns matters. The index is sorted by `customer_id` first, then by `ordered_at` inside each customer, like a phone book sorted by last name, then first name. It helps queries that filter on `customer_id`, or on `customer_id` and `ordered_at` together. It helps much less with a query that filters only on `ordered_at`, the same way a phone book does not help you find everyone with the first name "Maria". Put the columns you filter with `=` first.

This index also makes `orders_customer_id_idx` unnecessary, because it can answer the same lookups by `customer_id`.

## The cost of indexes

Indexes are not free:

- **Slower writes.** Every `INSERT`, every `DELETE`, and every `UPDATE` of an indexed column must also update each index on the table.
- **Disk space.** An index is stored next to the table and takes space of its own.

Compare the size of the practice table and its index:

```sql
SELECT pg_size_pretty(pg_relation_size('big_orders')) AS table_size,
       pg_size_pretty(pg_relation_size('big_orders_customer_id_idx')) AS index_size;
```

```text
 table_size | index_size 
------------+------------
 43 MB      | 6712 kB
(1 row)
```

Add an index when a real query needs it: columns you often use in `WHERE`, in `JOIN` conditions (foreign keys are a good start) or in `ORDER BY`. Check with `EXPLAIN ANALYZE` that it helps. A column with only a few different values, like `status` with four, rarely gains from an index of its own. In psql, `\di` lists all indexes in the database.

## Dropping an index

Remove an index you do not need with `DROP INDEX`. The table and its data stay as they are:

```sql
DROP INDEX orders_customer_id_idx;
```

```text
DROP INDEX
```

When you are done with the practice table, drop it too with `DROP TABLE big_orders;`.

The PostgreSQL documentation has chapters on [indexes](https://www.postgresql.org/docs/current/indexes.html) and on [using EXPLAIN](https://www.postgresql.org/docs/current/using-explain.html). Next, you will learn how triggers run code when rows change.
