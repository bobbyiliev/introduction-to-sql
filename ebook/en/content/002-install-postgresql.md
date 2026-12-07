# Installing PostgreSQL

To run the examples in this book you need a PostgreSQL server and `psql`, the command-line client. This chapter shows how to install both, how to move around in `psql`, and how to load the `shop` sample database.

## Option 1: Docker (recommended)

Docker runs PostgreSQL in a container, so nothing else is installed on your computer and you can remove it with one command when you are done. It works the same on Linux, macOS and Windows. If you do not have Docker yet, install it from [docs.docker.com/get-started/get-docker](https://docs.docker.com/get-started/get-docker/).

Start a PostgreSQL 19 container called `postgres`. Pick your own password:

```bash
docker run --name postgres -e POSTGRES_PASSWORD=mysecretpassword -p 5432:5432 -d postgres:19
```

- `--name postgres` gives the container a name you use in the other commands.
- `-e POSTGRES_PASSWORD=...` sets the password for the `postgres` superuser.
- `-p 5432:5432` makes the server available on port 5432 of your computer, so GUI tools can connect.
- `-d` runs the container in the background.

The data lives inside the container. If you want it to survive `docker rm`, add a named volume with `-v pgdata:/var/lib/postgresql`. The [image page on Docker Hub](https://hub.docker.com/_/postgres) lists all the options.

Open `psql` inside the container:

```bash
docker exec -it postgres psql -U postgres
```

```text
psql (19.0 (Debian 19.0-2.pgdg13+1))
Type "help" for help.

postgres=#
```

The prompt `postgres=#` shows the database you are connected to. To stop and start the container later, run `docker stop postgres` and `docker start postgres`.

## Option 2: Install PostgreSQL on your computer

If you prefer a native install, use one of these options. The official [download page](https://www.postgresql.org/download/) has instructions for every system.

### Ubuntu and Debian

```bash
sudo apt update
sudo apt install postgresql
```

This installs the PostgreSQL version that your release ships, which can be a few versions behind. For the newest version, add the PostgreSQL apt repository as described at [postgresql.org/download/linux/ubuntu](https://www.postgresql.org/download/linux/ubuntu/) and then install `postgresql-19`.

The server starts on its own. It creates a `postgres` superuser that you reach through the `postgres` system account. To use the database tools as your own Linux user, create a matching superuser role once:

```bash
sudo -u postgres createuser --superuser $USER
```

### macOS

With [Homebrew](https://brew.sh/):

```bash
brew install postgresql@19
brew services start postgresql@19
```

Versioned Homebrew formulas are not added to your `PATH`. Homebrew prints the line to add at the end of the install. On Apple Silicon it looks like this:

```bash
echo 'export PATH="/opt/homebrew/opt/postgresql@19/bin:$PATH"' >> ~/.zshrc
```

Homebrew creates a superuser with the same name as your macOS user, so `psql postgres` connects without a password. Another option is [Postgres.app](https://postgresapp.com/), a regular Mac app with a start and stop button.

### Windows

Download the EDB installer from [postgresql.org/download/windows](https://www.postgresql.org/download/windows/). It installs the server, `psql` and pgAdmin, and asks you to choose a password for the `postgres` user. After the install, open "SQL Shell (psql)" from the Start menu.

## psql basics

`psql` understands two kinds of input:

- **SQL statements**, such as `SELECT * FROM customers;`. A statement ends with a semicolon `;`. If you press Enter without one, the prompt changes from `shop=#` to `shop-#` and `psql` waits for the rest of the statement.
- **Meta-commands**, which start with a backslash and are handled by `psql` itself. They do not need a semicolon.

These are the meta-commands you will use most:

| Command | What it does |
|---------|--------------|
| `\l` | List all databases |
| `\c shop` | Connect to the database `shop` |
| `\dt` | List the tables in the current database |
| `\d customers` | Show the columns, keys and constraints of a table |
| `\?` | Show help for all meta-commands |
| `\h SELECT` | Show the syntax of an SQL statement |
| `\q` | Quit `psql` |

For example, to switch to the `shop` database you will create in the next section:

```sql
\c shop
```

```text
You are now connected to database "shop" as user "postgres".
```

The [psql documentation](https://www.postgresql.org/docs/current/app-psql.html) lists every meta-command.

> In MySQL, the client is called `mysql`, and you use SQL commands instead of meta-commands: `SHOW DATABASES;`, `USE shop;`, `SHOW TABLES;` and `DESCRIBE customers;`.

## Load the sample database

All chapters from chapter 5 onward use the `shop` database. Download the file with the tables and data:

```bash
curl -O https://raw.githubusercontent.com/bobbyiliev/introduction-to-sql/main/sample-db.sql
```

### With Docker

Create the database and load the file into it. Run these commands in the folder where you saved `sample-db.sql`:

```bash
docker exec -i postgres createdb -U postgres shop
docker exec -i postgres psql -U postgres -d shop < sample-db.sql
```

```text
NOTICE:  table "order_items" does not exist, skipping
NOTICE:  table "orders" does not exist, skipping
NOTICE:  table "products" does not exist, skipping
NOTICE:  table "customers" does not exist, skipping
DROP TABLE
CREATE TABLE
CREATE TABLE
CREATE TABLE
CREATE TABLE
INSERT 0 8
INSERT 0 10
INSERT 0 12
INSERT 0 20
```

The file starts by dropping the tables in case they already exist. The first time, there is nothing to drop, so PostgreSQL prints the `NOTICE` lines. They are not errors.

Then connect to the new database:

```bash
docker exec -it postgres psql -U postgres -d shop
```

### With a native install

```bash
createdb shop
psql -d shop -f sample-db.sql
psql -d shop
```

On Windows, add `-U postgres` to each command and enter your password when asked.

### Check the tables

Inside `psql`, list the tables:

```sql
\dt
```

```text
             List of tables
 Schema |    Name     | Type  |  Owner   
--------+-------------+-------+----------
 public | customers   | table | postgres
 public | order_items | table | postgres
 public | orders      | table | postgres
 public | products    | table | postgres
(4 rows)
```

You can run `sample-db.sql` again at any time. It drops the four tables and creates them again, so it resets the data after the chapters that change it.

## Passwords and connection strings

Tools that connect over the network, such as `psql` on your computer talking to the Docker container, need the host, port, user, password and database. You can pass all of them in one connection string:

```bash
psql "postgresql://postgres:mysecretpassword@localhost:5432/shop"
```

To avoid typing the password, set the `PGPASSWORD` environment variable, or store it in a [`~/.pgpass` file](https://www.postgresql.org/docs/current/libpq-pgpass.html) that only you can read.

## GUI clients

If you prefer a graphical tool, these work well with PostgreSQL. Connect with host `localhost`, port `5432`, user `postgres`, your password and database `shop`.

- [pgAdmin](https://www.pgadmin.org/): the official PostgreSQL admin tool, free.
- [DBeaver](https://dbeaver.io/): a free client for many databases.
- [TablePlus](https://tableplus.com/): a native app for macOS, Windows and Linux that you can try for free.

For a production database that someone else keeps running, backed up and updated, you can use a managed service such as [DigitalOcean Managed PostgreSQL](https://www.digitalocean.com/products/managed-databases-postgresql).

You now have PostgreSQL running and the `shop` database loaded. In the next chapter you create your own tables.
