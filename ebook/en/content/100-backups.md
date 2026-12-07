# Backups with pg_dump

A backup is a copy of your database that you can restore after a mistake, a failed disk or a bad deployment. PostgreSQL comes with `pg_dump`, a tool that writes a database to a file. This chapter shows how to back up the `shop` database, restore it, and run backups every day.

## Running pg_dump in Docker

If you run PostgreSQL in a Docker container called `postgres`, as in the "Installing PostgreSQL" chapter, run `pg_dump` inside the container and save the output on your computer:

```bash
docker exec postgres pg_dump -U postgres shop > shop.sql
```

`pg_dump` prints the backup to standard output, and `>` writes it to `shop.sql` on your computer. Running the tool inside the container also means its version matches the server. This matters because `pg_dump` must be the same major version as the server or newer.

If PostgreSQL is installed on your machine instead, run the same command without the Docker part, for example `pg_dump -h localhost -U postgres shop > shop.sql`. The rest of this chapter uses the Docker form.

## What is in the dump

The default format is a plain SQL file. You can open it in any text editor. It has `CREATE TABLE` statements for the tables and `COPY` blocks with the data:

```text
CREATE TABLE public.customers (
    id integer NOT NULL,
    name text NOT NULL,
    email text NOT NULL,
    city text,
    joined_on date DEFAULT CURRENT_DATE NOT NULL
);
...
COPY public.customers (id, name, email, city, joined_on) FROM stdin;
1	Alex Doe	alex@example.com	London	2026-01-05
2	Maria Garcia	maria@example.com	Madrid	2026-01-12
...
```

(output shortened)

The dump also contains `\restrict` and `\unrestrict` lines at the start and end. They are a safety measure: while the file is restored, psql refuses other backslash commands that someone could have added to the file. Restore plain dumps with `psql`.

`pg_dump` takes a consistent snapshot, so you can run it while the application is reading and writing data.

## Restoring with psql

A plain dump does not create the database itself. Create an empty database first, then feed the file to `psql`:

```bash
docker exec postgres createdb -U postgres shop_restore
docker exec -i postgres psql -U postgres -d shop_restore -q -v ON_ERROR_STOP=1 < shop.sql
```

The `-i` flag lets Docker pass the file on standard input. `-q` hides most of the `SET`, `CREATE TABLE` and `COPY` messages, and `-v ON_ERROR_STOP=1` stops at the first error instead of going on with a half-restored database. Check the result:

```bash
docker exec postgres psql -U postgres -d shop_restore -c "SELECT count(*) FROM orders;"
```

```text
 count 
-------
    12
(1 row)
```

If you run the same restore again, it stops because the tables already exist:

```text
ERROR:  relation "customers" already exists
```

Restore a plain dump into an empty database, or drop the database and create it again.

## The custom format and pg_restore

For real backups, the custom format is a better choice. Add `-Fc`:

```bash
docker exec postgres pg_dump -U postgres -Fc shop > shop.dump
```

The file is compressed and is not plain text. You restore it with `pg_restore`, which can restore the whole database or only parts of it:

```bash
docker exec postgres createdb -U postgres shop_restore2
docker exec -i postgres pg_restore -U postgres -d shop_restore2 < shop.dump
```

To restore over an existing database, add `--clean --if-exists`. `pg_restore` then drops each object before it creates it again:

```bash
docker exec -i postgres pg_restore -U postgres -d shop_restore2 --clean --if-exists < shop.dump
```

To see what is inside a custom dump without restoring it, run `pg_restore -l`. It prints the list of tables, sequences and constraints in the file.

## Backing up one table

Use `-t` to dump only one table. This is useful before you run a risky `UPDATE` or `DELETE` on it:

```bash
docker exec postgres pg_dump -U postgres -t customers shop > customers.sql
```

The file has the `customers` table, its data and its constraints. Add `--data-only` if you only want the rows. You can repeat `-t` to include more tables.

## All databases and roles with pg_dumpall

`pg_dump` backs up one database. It does not include roles (users) and their passwords, because those belong to the whole server. `pg_dumpall` dumps every database on the server, plus the roles:

```bash
docker exec postgres pg_dumpall -U postgres > all.sql
```

A common setup is to back up each database with `pg_dump -Fc`, and save the roles once with `--globals-only`:

```bash
docker exec postgres pg_dumpall -U postgres --globals-only > globals.sql
```

The file has `CREATE ROLE` and `ALTER ROLE` statements, including password hashes, so keep it as safe as the data itself. Restore it with `psql` on the new server before you restore the databases. An error that the role "postgres" already exists is expected there.

## Daily backups with cron

A backup you have to remember to run will be forgotten. Save this script as `/usr/local/bin/backup-shop.sh`:

```bash
#!/bin/bash
set -euo pipefail

BACKUP_DIR=/var/backups/postgres
CONTAINER=postgres
DATE=$(date +%F)

mkdir -p "$BACKUP_DIR"
docker exec "$CONTAINER" pg_dump -U postgres -Fc shop > "$BACKUP_DIR/shop-$DATE.dump"

# Delete backups older than 7 days
find "$BACKUP_DIR" -name "shop-*.dump" -mtime +7 -delete
```

The script writes one file per day, such as `shop-2026-12-07.dump`, and deletes files older than seven days. `set -e` stops the script if `pg_dump` fails, so a failed run does not delete old backups. Make it executable:

```bash
chmod +x /usr/local/bin/backup-shop.sh
```

Then open your crontab with `crontab -e` and add a line that runs it every night at 02:00:

```text
0 2 * * * /usr/local/bin/backup-shop.sh >> /var/log/backup-shop.log 2>&1
```

Backups on the same server as the database do not help if that server is lost. Copy them to another machine or to object storage, such as an S3 bucket.

## Test your restores

A backup is only useful if you can restore it. Restore a recent backup into a test database from time to time, and run a few queries to check the data.

Managed databases, such as Amazon RDS, Google Cloud SQL or DigitalOcean Managed Databases, take automatic backups for you and can restore to a point in time. You should still test a restore, and `pg_dump` is still useful to move data between servers or to keep your own copy.

> Coming from MySQL? The MySQL tool is `mysqldump`, for example `mysqldump -u root -p shop > shop.sql`. It works the same way as a plain `pg_dump`.

You can read more in the PostgreSQL documentation for [backup and restore](https://www.postgresql.org/docs/current/backup.html), [pg_dump](https://www.postgresql.org/docs/current/app-pgdump.html), [pg_restore](https://www.postgresql.org/docs/current/app-pgrestore.html) and [pg_dumpall](https://www.postgresql.org/docs/current/app-pg-dumpall.html).

## Summary

- `pg_dump` backs up one database. The plain format is a SQL file that you restore with `psql`.
- The custom format (`-Fc`) is compressed and restored with `pg_restore`, which can also restore parts of a backup.
- `pg_dumpall --globals-only` saves the roles, which `pg_dump` does not include.
- Automate backups with cron, keep copies on another machine, and test your restores.
