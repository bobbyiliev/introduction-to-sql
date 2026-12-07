# Users and Permissions

So far you have connected as `postgres`, a superuser who can do anything. Real applications and people should not. This chapter shows how to create users in PostgreSQL and give each one only the access it needs, with `GRANT` and `REVOKE`.

## Roles

PostgreSQL has one concept for users and groups: the role. A role that can log in works as a user. A role that cannot log in works as a group that holds permissions for other roles.

> In MySQL, a user is a name plus a host, like `'alex'@'localhost'`. In PostgreSQL, a role is a name only. Which hosts can connect is set in the `pg_hba.conf` file.

## Creating a user

The main example in this chapter is a read-only user for reports. It should read the shop data, but never change it. Create a role that can log in:

```sql
CREATE ROLE reporting LOGIN PASSWORD 'change-me';
```

```text
CREATE ROLE
```

`CREATE USER` is a shortcut for the same thing. `CREATE USER reporting PASSWORD 'change-me';` creates a role with `LOGIN` already set.

A password typed in a SQL statement can end up in your psql history and in server logs. In psql, `\password reporting` asks for the new password twice and sends it to the server already hashed, so the plain password does not appear anywhere.

## Permission denied

A new role starts with almost no permissions. Connect as `reporting`:

```bash
psql -h localhost -U reporting -d shop
```

With `-h localhost`, psql connects over the network and asks for the password. Without it, many installations check your operating system user name instead, and the login fails.

Then try to read a table:

```sql
SELECT name, city FROM customers LIMIT 3;
```

```text
ERROR:  permission denied for table customers
```

The user can connect to the database, but it cannot read any table yet.

## GRANT

`GRANT` gives a role a privilege on an object. The privileges you use most on tables are `SELECT`, `INSERT`, `UPDATE` and `DELETE`. `ALL PRIVILEGES` gives all of them. Connected as `postgres` again, give `reporting` read access to the four shop tables:

```sql
GRANT SELECT ON customers, products, orders, order_items TO reporting;
```

```text
GRANT
```

Now `reporting` can read:

```sql
SELECT name, city FROM customers LIMIT 3;
```

```text
     name     |  city   
--------------+---------
 Alex Doe     | London
 Maria Garcia | Madrid
 Sam Lee      | Toronto
(3 rows)
```

But it still cannot change anything:

```sql
UPDATE products SET price = 0 WHERE id = 1;
```

```text
ERROR:  permission denied for table products
```

To give access to every table in a schema at once, use `GRANT SELECT ON ALL TABLES IN SCHEMA public TO reporting;`. This only covers tables that exist now. For tables you create later, see `ALTER DEFAULT PRIVILEGES` in the [GRANT documentation](https://www.postgresql.org/docs/current/sql-grant.html).

`\dp` shows the privileges on a table:

```sql
\dp customers
```

```text
                                   Access privileges
 Schema |   Name    | Type  |     Access privileges      | Column privileges | Policies 
--------+-----------+-------+----------------------------+-------------------+----------
 public | customers | table | postgres=arwdDxtm/postgres+|                   | 
        |           |       | reporting=r/postgres       |                   | 
(1 row)
```

`reporting=r/postgres` means `reporting` has `r` (read, which is `SELECT`), granted by `postgres`. The owner `postgres` has all privileges: `a` is `INSERT`, `w` is `UPDATE`, `d` is `DELETE`, and the other letters are less common ones.

## REVOKE and column privileges

`REVOKE` takes a privilege away. The reports do not need customer emails, so remove read access to `customers`, and grant it again for only the columns the reports need:

```sql
REVOKE SELECT ON customers FROM reporting;
GRANT SELECT (id, name, city, joined_on) ON customers TO reporting;
```

```text
REVOKE
GRANT
```

As `reporting`, the email column is now off limits:

```sql
SELECT name, email FROM customers LIMIT 3;
```

```text
ERROR:  permission denied for table customers
```

A query without `email`, like `SELECT name, city FROM customers`, still works.

## GRANT USAGE ON SCHEMA

Tables live in schemas. To use anything in a schema, a role needs `USAGE` on the schema too. Every role has it on the `public` schema by default, which is why the grants above were enough. Other schemas are closed until you open them.

Put the report queries in their own schema, as views:

```sql
CREATE SCHEMA reports;

CREATE VIEW reports.monthly_revenue AS
SELECT date_trunc('month', o.ordered_at)::date AS month,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM orders AS o
JOIN order_items AS oi ON oi.order_id = o.id
WHERE o.status <> 'cancelled'
GROUP BY 1;

GRANT SELECT ON reports.monthly_revenue TO reporting;
```

```text
CREATE SCHEMA
CREATE VIEW
GRANT
```

As `reporting`, reading the view still fails:

```sql
SELECT * FROM reports.monthly_revenue ORDER BY month;
```

```text
ERROR:  permission denied for schema reports
LINE 1: SELECT * FROM reports.monthly_revenue ORDER BY month;
                      ^
```

Grant `USAGE` on the schema as `postgres`:

```sql
GRANT USAGE ON SCHEMA reports TO reporting;
```

```text
GRANT
```

Now the same query as `reporting` returns the revenue for each month.

## Group roles

When several people need the same access, grant it to a group role once, and add people to the group. Here the support team can read and update orders, but not delete them:

```sql
CREATE ROLE support NOLOGIN;
GRANT SELECT, UPDATE ON orders TO support;
CREATE USER support_agent PASSWORD 'change-me' IN ROLE support;
```

```text
CREATE ROLE
GRANT
CREATE ROLE
```

`IN ROLE support` makes the new user a member of `support`, so `support_agent` can now read and update orders, but a `DELETE` fails with `permission denied`. For an existing user, use `GRANT support TO support_agent;`.

`\du` now shows all the roles:

```sql
\du
```

```text
                               List of roles
   Role name   |                         Attributes                         
---------------+------------------------------------------------------------
 postgres      | Superuser, Create role, Create DB, Replication, Bypass RLS
 reporting     | 
 support       | Cannot login
 support_agent | 
```

`\drg` shows which roles are members of which groups.

PostgreSQL also has built-in group roles. For example, a member of `pg_read_all_data` can read every table in every schema.

## ALTER ROLE

`ALTER ROLE` changes a role's password or attributes:

```sql
ALTER ROLE reporting PASSWORD 'a-much-longer-passphrase';
ALTER ROLE reporting CONNECTION LIMIT 2;
```

```text
ALTER ROLE
ALTER ROLE
```

`ALTER ROLE reporting NOLOGIN;` blocks a user from logging in without deleting it.

## DROP ROLE

PostgreSQL will not drop a role that still has privileges or owns objects (output shortened):

```sql
DROP ROLE reporting;
```

```text
ERROR:  role "reporting" cannot be dropped because some objects depend on it
DETAIL:  privileges for column id of table customers
privileges for column name of table customers
...
privileges for schema reports
privileges for view reports.monthly_revenue
```

`DROP OWNED BY` removes all privileges of the role, and drops the objects it owns, in the current database. Then the role can go:

```sql
DROP OWNED BY reporting;
DROP ROLE reporting;
```

```text
DROP OWNED
DROP ROLE
```

## The principle of least privilege

Give each role only the access it needs for its job, and nothing more:

- Do not let applications connect as `postgres` or any other superuser. Create one role per application.
- Give read-only users `SELECT` only, and only on the tables or columns they need.
- Use group roles so you manage access in one place.
- Use strong, different passwords, and remove roles that nobody uses anymore.

If a password leaks or the application has a bug, a role with few privileges limits the damage. The next chapter shows another way attackers reach your data: SQL injection.
