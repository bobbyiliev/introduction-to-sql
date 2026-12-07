# SQL Injection

SQL injection is one of the oldest and most common security bugs in applications that use a database. It happens when a program builds a SQL query by gluing user input into the SQL text. If you write code that talks to a database, you need to know how it happens and how to prevent it.

## How it happens

Imagine a page in the shop where a customer types an email address, and the application looks up the matching customer. Here is a Python version that uses the [psycopg](https://www.psycopg.org/) driver and builds the query with string concatenation:

```python
def find_customer_unsafe(cur, email):
    # Do not do this: the input becomes part of the SQL text
    sql = "SELECT id, name, email FROM customers WHERE email = '" + email + "'"
    cur.execute(sql)
    return cur.fetchall()
```

With normal input such as `alex@example.com`, the program sends this query, and it works as expected:

```sql
SELECT id, name, email FROM customers WHERE email = 'alex@example.com';
```

```text
 id |   name   |      email       
----+----------+------------------
  1 | Alex Doe | alex@example.com
(1 row)
```

Now someone types `' OR '1'='1` into the form. The first quote closes the string, and the rest becomes SQL. The program sends this query:

```sql
SELECT id, name, email FROM customers WHERE email = '' OR '1'='1';
```

```text
 id |     name     |       email       
----+--------------+-------------------
  1 | Alex Doe     | alex@example.com
  2 | Maria Garcia | maria@example.com
  3 | Sam Lee      | sam@example.com
  4 | Priya Patel  | priya@example.com
  5 | Jonas Weber  | jonas@example.com
  6 | Emma Brown   | emma@example.com
  7 | Kenji Sato   | kenji@example.com
  8 | Lucia Rossi  | lucia@example.com
(8 rows)
```

The condition `'1'='1'` is true for every row, so the query returns every customer. The person who typed it changed what the query does. On a login form, the same trick can skip the password check. Depending on the driver and the database user, an attacker can also read other tables, change data or delete it.

The same code also breaks for honest users. A valid address with an apostrophe, such as `o'brien@example.com`, produces broken SQL:

```text
ERROR:  syntax error at or near "brien"
LINE 1: ...T id, name, email FROM customers WHERE email = 'o'brien@exam...
                                                             ^
```

The database is not the problem here. The problem is that the program mixes data (the email) with code (the SQL) in one string.

## The fix: parameterized queries

A parameterized query keeps the SQL and the values apart. You write the query with a placeholder, and you pass the values in a separate argument. The driver sends them to PostgreSQL separately, so a value can never change the structure of the query.

In psycopg, the placeholder is `%s`, and the values go in a tuple:

```python
def find_customer(cur, email):
    cur.execute("SELECT id, name, email FROM customers WHERE email = %s", (email,))
    return cur.fetchall()
```

With `alex@example.com` this returns Alex Doe, as before. With `' OR '1'='1` it returns an empty list, because PostgreSQL looks for a customer whose email is literally `' OR '1'='1`, and there is none. The address `o'brien@example.com` also works now: it returns no rows instead of an error.

Note the comma in `(email,)`: it makes a tuple with one item. Also note that `%s` has no quotes around it. The driver handles the quoting.

Every database driver has the same feature. In Node.js with the `pg` package, placeholders are numbered:

```javascript
const result = await client.query('SELECT id, name, email FROM customers WHERE email = $1', [email]);
```

In PHP with PDO, you prepare the query and pass the values to `execute`:

```php
$stmt = $pdo->prepare('SELECT id, name, email FROM customers WHERE email = ?');
$stmt->execute([$email]);
```

## Why escaping by hand is not enough

Some older code tries to fix the problem by escaping quotes in the input before it adds it to the SQL. This is fragile:

- You have to remember to do it in every query. Missing one place is enough for an attack.
- The rules for special characters differ between databases and settings, so a home-made escape function can miss a case.
- Quotes are not the only way in. In a query like `"... WHERE id = " + product_id`, the value is a number with no quotes around it, so input such as `1 OR 1=1` changes the query without a single quote.

Parameterized queries avoid all of this, so use them for every value that comes from outside your code.

Placeholders work for values, but not for table or column names. If a user can choose the sort column, for example, check the input against a fixed list of allowed column names in your code. Never pass the raw input into the SQL.

## Defense in depth

Parameterized queries are the main defense. A few more habits limit the damage if a mistake slips through:

- **Give the application a database user with only the rights it needs.** If the application only reads and writes orders, it should not be able to drop tables or read other databases. The "Users and Permissions" chapter shows how to create such a user with `GRANT`.
- **Use ORMs and query builders, but stay careful with raw SQL.** Tools like SQLAlchemy, Django, Eloquent or Prisma use parameters for you. Most of them also let you write raw SQL, and string concatenation in those raw parts is as dangerous as anywhere else.
- **Validate input.** Check that an email looks like an email, that a quantity is a positive number, and that text has a sensible length. Validation does not replace parameters, but it rejects bad data early.
- **Do not show database errors to users.** Log the full error on the server and show a short, general message on the page.

Only test for SQL injection on applications you own or have written permission to test. The [OWASP SQL Injection Prevention Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/SQL_Injection_Prevention_Cheat_Sheet.html) has more detail, and the [psycopg documentation](https://www.psycopg.org/psycopg3/docs/basic/params.html) explains how parameters work in Python.

## Summary

- SQL injection happens when user input becomes part of the SQL text.
- Use parameterized queries for every value. Do not build queries with string concatenation or escape values by hand.
- Use an allowlist for table and column names that come from user input.
- Limit the damage with a least-privilege database user, input validation and generic error messages.

In the next chapter, you will learn how to back up your database, so you can recover from mistakes and failures.
