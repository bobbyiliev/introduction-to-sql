# Basic Syntax

This chapter is a quick tour of how SQL statements look: the words they are made of, how to quote values and names, and how to add comments. It ends with one short example of each of the four statements you will use most. Run the examples in the `shop` database.

## The parts of a statement

Here is a statement that lists the customers who live in London:

```sql
SELECT name, city FROM customers WHERE city = 'London';
```

```text
    name     |  city  
-------------+--------
 Alex Doe    | London
 Priya Patel | London
(2 rows)
```

It has these parts:

- **Keywords** such as `SELECT`, `FROM` and `WHERE` are words that SQL defines. They tell the database what to do.
- **Identifiers** such as `customers`, `name` and `city` are the names of tables and columns.
- **Values** such as `'London'` are the data you compare with or store.
- The **semicolon** `;` ends the statement.

Spaces and line breaks do not matter, so you can split a long statement over several lines:

```sql
SELECT name, city
FROM customers
WHERE city = 'London';
```

In `psql`, nothing runs until you type the semicolon. If you forget it, the prompt changes to `shop-#` to show that `psql` is waiting for more. Type `;` and press Enter to run the statement.

## Upper and lower case

Keywords and unquoted identifiers are not case sensitive. PostgreSQL turns unquoted names into lower case, so this statement works too:

```sql
select NAME, City from CUSTOMERS where city = 'Berlin';
```

```text
    name     |  city  
-------------+--------
 Jonas Weber | Berlin
(1 row)
```

This book follows a common style: keywords in UPPER CASE, and table and column names in lower case `snake_case`, such as `order_items` or `joined_on`. Values inside quotes are case sensitive: `'london'` does not match `'London'`.

## Quotes

SQL uses two kinds of quotes, and they mean different things.

**Single quotes** mark a string value. To put a single quote inside a string, write it twice:

```sql
SELECT 'Kenji''s order' AS note;
```

```text
     note      
---------------
 Kenji's order
(1 row)
```

**Double quotes** mark an identifier. You need them only for names with spaces, capital letters or other special characters, for example to give a result column a readable name:

```sql
SELECT name AS "Customer Name" FROM customers WHERE city = 'Madrid';
```

```text
 Customer Name 
---------------
 Maria Garcia
 Lucia Rossi
(2 rows)
```

A quoted identifier is case sensitive, so `"Name"` is not the same column as `name`:

```sql
SELECT "Name" FROM customers;
```

```text
ERROR:  column "Name" does not exist
LINE 1: SELECT "Name" FROM customers;
               ^
HINT:  Perhaps you meant to reference the column "customers.name".
```

A common beginner mistake is to put a string in double quotes. PostgreSQL then reads it as a column name:

```sql
SELECT name FROM customers WHERE city = "Berlin";
```

```text
ERROR:  column "Berlin" does not exist
LINE 1: SELECT name FROM customers WHERE city = "Berlin";
                                                ^
```

> In MySQL, identifiers are quoted with backticks, such as `` `order items` ``, and double quotes are accepted for strings by default. In PostgreSQL and standard SQL, always use single quotes for strings.

## Comments

Comments are notes for people. The database ignores them. Two dashes `--` start a comment that runs to the end of the line:

```sql
-- Customers who live in Berlin
SELECT name, email FROM customers WHERE city = 'Berlin';
```

```text
    name     |       email       
-------------+-------------------
 Jonas Weber | jonas@example.com
(1 row)
```

`/*` and `*/` wrap a comment that can span several lines:

```sql
/*
  Products that are out of stock.
  Used by the weekly restock report.
*/
SELECT name, stock FROM products WHERE stock = 0;
```

```text
     name      | stock 
---------------+-------
 Monitor Stand |     0
(1 row)
```

## The four main statements

Most of your work with data uses four statements. Each one has its own chapter, so this section only shows what they look like.

`SELECT` reads data (chapter 5):

```sql
SELECT name, price FROM products WHERE category = 'Books';
```

```text
          name          | price 
------------------------+-------
 SQL Basics             | 24.99
 PostgreSQL in Practice | 39.00
(2 rows)
```

`INSERT` adds new rows (chapter 8):

```sql
INSERT INTO customers (name, email, city)
VALUES ('Nora Kim', 'nora@example.com', 'Seoul');
```

```text
INSERT 0 1
```

`UPDATE` changes existing rows (chapter 9):

```sql
UPDATE customers SET city = 'Busan' WHERE email = 'nora@example.com';
```

```text
UPDATE 1
```

`DELETE` removes rows (chapter 10):

```sql
DELETE FROM customers WHERE email = 'nora@example.com';
```

```text
DELETE 1
```

The number after `UPDATE` and `DELETE` is how many rows changed. Without a `WHERE` clause, `UPDATE` and `DELETE` change every row in the table, so always check the `WHERE` part before you run them. After this example the `shop` data is back to how it was. If you ever change it by mistake, run `sample-db.sql` again to reset it.

## Command categories

SQL statements are often grouped into five categories. The names come up in documentation and job interviews, so they are good to know:

| Category | Stands for | What it does | Examples |
|----------|-----------|--------------|----------|
| DDL | Data Definition Language | Creates and changes database objects | `CREATE TABLE`, `ALTER TABLE`, `DROP TABLE`, `TRUNCATE` |
| DML | Data Manipulation Language | Changes the data in tables | `INSERT`, `UPDATE`, `DELETE` |
| DQL | Data Query Language | Reads data | `SELECT` |
| DCL | Data Control Language | Controls who can do what | `GRANT`, `REVOKE` |
| TCL | Transaction Control Language | Groups changes into transactions | `BEGIN`, `COMMIT`, `ROLLBACK`, `SAVEPOINT` |

Some books put `SELECT` under DML. You met the DDL statements in the previous chapter. DCL and TCL have their own chapters near the end of the book. The [SQL commands reference](https://www.postgresql.org/docs/current/sql-commands.html) lists every statement PostgreSQL supports.

You now know how SQL statements are built. The next chapter looks at `SELECT` in detail.
