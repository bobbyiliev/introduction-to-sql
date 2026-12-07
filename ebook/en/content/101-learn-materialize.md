# Live Queries with Materialize

In the "Views" chapter, you saw that a PostgreSQL materialized view stores the result of a query, but the result goes stale until you run `REFRESH MATERIALIZED VIEW`. This chapter shows Materialize, a database that keeps the results of materialized views up to date on its own as the data changes. You will connect it to the `shop` database and watch a view update after an `INSERT` in PostgreSQL.

## What Materialize is

[Materialize](https://materialize.com/) speaks the PostgreSQL wire protocol and SQL, so you connect to it with `psql` and write the same `SELECT`, `JOIN` and `GROUP BY` queries you learned in this book.

The difference is in how it handles views. When you create a materialized view, Materialize computes the result once and then updates it incrementally. When a new order item arrives, it adds that one row to the affected total instead of running the whole query again. Reading the view gives you a result that is current within about a second.

Materialize can read data from PostgreSQL, MySQL, SQL Server, Kafka and other systems. A common setup is to keep PostgreSQL as the main database for the application and let Materialize read its changes. This is called change data capture (CDC): PostgreSQL streams every insert, update and delete to Materialize through logical replication.

This chapter uses the free Materialize Emulator, a Docker image for trying Materialize on your own computer. It is for learning and testing only. It keeps no data after a restart.

## Prepare PostgreSQL

The examples assume fresh sample data. Earlier chapters changed the `shop` database, so load `sample-db.sql` again before you start, as shown in the "Installing PostgreSQL" chapter.

Materialize reads changes from the PostgreSQL write-ahead log (WAL), the log where PostgreSQL records every change. For that, the `wal_level` setting must be `logical`. If you run PostgreSQL in a Docker container called `postgres`, as in the "Installing PostgreSQL" chapter, change the setting and restart the container:

```bash
docker exec postgres psql -U postgres -c "ALTER SYSTEM SET wal_level = logical;"
docker restart postgres
```

When you start a new container, you can also pass the setting on the command line: `docker run ... postgres:19 -c wal_level=logical`. In psql, `SHOW wal_level;` should now return `logical`.

Next, connect to the `shop` database as `postgres` and run these statements:

```sql
CREATE ROLE materialize WITH LOGIN REPLICATION PASSWORD 'change-me';
GRANT SELECT ON products, orders, order_items TO materialize;

ALTER TABLE products REPLICA IDENTITY FULL;
ALTER TABLE orders REPLICA IDENTITY FULL;
ALTER TABLE order_items REPLICA IDENTITY FULL;

CREATE PUBLICATION mz_source FOR TABLE products, orders, order_items;
```

Here is what each part does:

- `CREATE ROLE ... REPLICATION` creates a user that is allowed to read the replication stream. `GRANT SELECT` lets it read the tables for the first copy of the data. Use your own password.
- `REPLICA IDENTITY FULL` makes PostgreSQL write the whole old row to the WAL when a row is updated or deleted. Materialize needs it to know exactly which row changed.
- `CREATE PUBLICATION` lists the tables whose changes PostgreSQL should publish.

## Start the Materialize Emulator

Both containers must be able to reach each other. Create a Docker network, attach your PostgreSQL container to it, and start the emulator on the same network:

```bash
docker network create shop-net
docker network connect shop-net postgres
docker run -d --name materialize --network shop-net \
  -p 127.0.0.1:6874:6874 -p 127.0.0.1:6875:6875 \
  materialize/materialized:latest
```

Port 6875 is for SQL connections, and port 6874 serves the Materialize Console, a web interface at `http://localhost:6874`. The [emulator page](https://materialize.com/docs/get-started/install-materialize-emulator/) in the docs has the current version and options. After a few seconds, connect with psql:

```bash
psql postgres://materialize@localhost:6875/materialize
```

If you do not have psql on your computer, use the one in the PostgreSQL container: `docker exec -it postgres psql postgres://materialize@materialize:6875/materialize`. Run the rest of the SQL in this chapter in this Materialize session, unless the text says PostgreSQL.

## Connect Materialize to PostgreSQL

First, store the password in a secret, and create a connection that describes how to reach PostgreSQL. Inside the Docker network, the host name is the container name, `postgres`:

```sql
CREATE SECRET pg_password AS 'change-me';

CREATE CONNECTION pg_shop TO POSTGRES (
    HOST 'postgres',
    PORT 5432,
    USER 'materialize',
    PASSWORD SECRET pg_password,
    DATABASE 'shop'
);
```

Then create a source that reads the publication, and one table for each PostgreSQL table you want to use:

```sql
CREATE SOURCE shop_source
    FROM POSTGRES CONNECTION pg_shop (PUBLICATION 'mz_source');

CREATE TABLE products FROM SOURCE shop_source (REFERENCE public.products);
CREATE TABLE orders FROM SOURCE shop_source (REFERENCE public.orders);
CREATE TABLE order_items FROM SOURCE shop_source (REFERENCE public.order_items);
```

Materialize copies the current rows from PostgreSQL and then follows every change. The tables are read-only in Materialize: you keep writing to PostgreSQL. Check that the data has arrived:

```sql
SELECT count(*) FROM orders;
```

```text
 count 
-------
    12
(1 row)
```

## A materialized view that stays up to date

Create the same view as in the "Views" chapter, with the revenue per product category:

```sql
CREATE MATERIALIZED VIEW category_sales AS
SELECT p.category,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items AS oi
JOIN products AS p ON p.id = oi.product_id
GROUP BY p.category;
```

```sql
SELECT * FROM category_sales ORDER BY category;
```

```text
  category   | revenue 
-------------+---------
 Books       |  202.95
 Electronics |   615.8
 Office      |     429
(3 rows)
```

The numbers are the same as in PostgreSQL. Materialize leaves out trailing zeros, so `615.80` shows as `615.8`.

Now open a second terminal and connect to PostgreSQL, not Materialize. Add an HD Webcam to Sam Lee's pending order 10, as in the "Views" chapter:

```sql
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (10, 10, 1, 59.99);
```

```text
INSERT 0 1
```

Go back to the Materialize session and run the same query again:

```sql
SELECT * FROM category_sales ORDER BY category;
```

```text
  category   | revenue 
-------------+---------
 Books       |  202.95
 Electronics |  675.79
 Office      |     429
(3 rows)
```

The Electronics revenue went from 615.80 to 675.79 without a `REFRESH`. The change reached Materialize through replication, usually in about a second, and Materialize updated only the Electronics total.

## Watching changes with SUBSCRIBE

Instead of running a query again and again, you can ask Materialize to send you every change as it happens. In psql, wrap `SUBSCRIBE` in `COPY ... TO STDOUT`:

```sql
COPY (SUBSCRIBE category_sales) TO STDOUT;
```

Materialize first prints the current rows and then waits. In PostgreSQL, add a Desk Lamp (Office, 27.00) to the same order:

```sql
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (10, 6, 1, 27.00);
```

The Materialize session now shows the first three rows from the start, plus two new lines for the change:

```text
1796641524996	1	Office	429
1796641524996	1	Books	202.95
1796641524996	1	Electronics	675.79
1796641529000	-1	Office	429
1796641529000	1	Office	456
```

The first column is a Materialize timestamp, so you will see other numbers. The second column says whether a row was added (`1`) or removed (`-1`). The last two lines mean: the old Office row with 429 is gone, and a new row with 456 replaces it. An application can use `SUBSCRIBE` to update a dashboard or send alerts without polling. Press `Ctrl+C` to stop.

## Clean up

PostgreSQL keeps WAL for Materialize in a replication slot until Materialize reads it. If you remove the emulator and leave the slot, the WAL keeps growing on the PostgreSQL disk. Drop the source in Materialize first. This also drops the slot:

```sql
DROP SOURCE shop_source CASCADE;
```

```text
NOTICE:  drop cascades to 4 other objects
DETAIL:  drop cascades to MATERIALIZED VIEW "materialize.public.category_sales"
drop cascades to TABLE "materialize.public.products"
drop cascades to TABLE "materialize.public.orders"
drop cascades to TABLE "materialize.public.order_items"
DROP SOURCE
```

Then remove the container with `docker rm -f materialize`, and drop the publication in PostgreSQL with `DROP PUBLICATION mz_source;`. If you already removed the container, list the slots in PostgreSQL with `SELECT slot_name FROM pg_replication_slots;` and drop the one whose name starts with `materialize` with `SELECT pg_drop_replication_slot('slot_name_here');`. Run `sample-db.sql` again if you want to reset the `shop` data.

## Learn more

The [Materialize documentation](https://materialize.com/docs/) covers the [PostgreSQL source](https://materialize.com/docs/sql/create-source/postgres-v2/), [materialized views](https://materialize.com/docs/sql/create-materialized-view/) and [SUBSCRIBE](https://materialize.com/docs/sql/subscribe/) in detail, including how to set up managed PostgreSQL services such as Amazon RDS. To run Materialize beyond your own computer, the [get started page](https://materialize.com/get-started/) lists the options, including a free trial of Materialize Cloud.

## Summary

- Materialize uses PostgreSQL-compatible SQL and keeps materialized views up to date incrementally, with no `REFRESH`.
- It can follow a PostgreSQL database through logical replication: set `wal_level = logical`, create a publication, then create a source and tables in Materialize.
- `SUBSCRIBE` sends every change to a view as it happens.
- Drop the source before you remove Materialize, so PostgreSQL does not keep WAL for a slot nobody reads.
