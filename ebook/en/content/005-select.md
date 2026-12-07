# SELECT

`SELECT` reads data from the database. It is the statement you will write most often, so this chapter covers the parts of it you need every day: choosing columns, naming them, calculating new values and limiting the number of rows.

All examples run against the `shop` database from chapter 2. Connect to it with `psql -d shop` and try each query yourself.

## Select all columns

The `*` means "every column". This query returns every row and every column of the `customers` table:

```sql
SELECT * FROM customers;
```

```text
 id |     name     |       email       |  city   | joined_on  
----+--------------+-------------------+---------+------------
  1 | Alex Doe     | alex@example.com  | London  | 2026-01-05
  2 | Maria Garcia | maria@example.com | Madrid  | 2026-01-12
  3 | Sam Lee      | sam@example.com   | Toronto | 2026-02-01
  4 | Priya Patel  | priya@example.com | London  | 2026-02-14
  5 | Jonas Weber  | jonas@example.com | Berlin  | 2026-03-03
  6 | Emma Brown   | emma@example.com  |         | 2026-04-20
  7 | Kenji Sato   | kenji@example.com | Tokyo   | 2026-05-02
  8 | Lucia Rossi  | lucia@example.com | Madrid  | 2026-06-11
(8 rows)
```

The statement has two parts:

* `SELECT *` says which columns you want.
* `FROM customers` says which table to read from.

Emma Brown's city is empty. That cell holds `NULL`, which means "no value". psql shows `NULL` as an empty cell. You will learn how to search for it in the next chapter.

## Select named columns

Most of the time you only need a few columns. List them after `SELECT`, separated by commas:

```sql
SELECT name, city FROM customers;
```

```text
     name     |  city   
--------------+---------
 Alex Doe     | London
 Maria Garcia | Madrid
 Sam Lee      | Toronto
 Priya Patel  | London
 Jonas Weber  | Berlin
 Emma Brown   | 
 Kenji Sato   | Tokyo
 Lucia Rossi  | Madrid
(8 rows)
```

`SELECT *` is fine when you explore data in psql. In application code, name the columns instead:

* The query reads and sends only the data you need.
* If someone adds a column to the table later, your code does not suddenly receive extra data.
* Anyone who reads the query can see which columns the code depends on.

## Column aliases with AS

`AS` gives a column a different name in the result. The table does not change (output shortened):

```sql
SELECT name, price AS unit_price FROM products;
```

```text
            name             | unit_price 
-----------------------------+------------
 SQL Basics                  |      24.99
 PostgreSQL in Practice      |      39.00
 Mechanical Keyboard         |      89.90
 ...
(10 rows)
```

An alias in lower case `snake_case` needs no quotes. If you want spaces or capital letters in the name, put it in double quotes, for example `AS "Unit Price"`.

## Expressions and arithmetic

A column in the result does not have to come from the table. You can calculate it. This query shows how much stock each product holds in money:

```sql
SELECT name, price, stock, price * stock AS stock_value FROM products;
```

```text
            name             | price  | stock | stock_value 
-----------------------------+--------+-------+-------------
 SQL Basics                  |  24.99 |   120 |     2998.80
 PostgreSQL in Practice      |  39.00 |    45 |     1755.00
 Mechanical Keyboard         |  89.90 |    30 |     2697.00
 USB-C Hub                   |  34.50 |    75 |     2587.50
 Noise-Cancelling Headphones | 149.00 |    12 |     1788.00
 Desk Lamp                   |  27.00 |    60 |     1620.00
 A5 Notebook                 |   4.50 |   500 |     2250.00
 Ergonomic Chair             | 249.00 |     8 |     1992.00
 Monitor Stand               |  45.00 |     0 |        0.00
 HD Webcam                   |  59.99 |    25 |     1499.75
(10 rows)
```

You can use `+`, `-`, `*` and `/`. Without the alias, PostgreSQL names a calculated column `?column?`, so give your expressions a name with `AS`.

## Joining text with ||

The `||` operator joins (concatenates) strings:

```sql
SELECT name || ' <' || email || '>' AS contact FROM customers LIMIT 3;
```

```text
             contact              
----------------------------------
 Alex Doe <alex@example.com>
 Maria Garcia <maria@example.com>
 Sam Lee <sam@example.com>
(3 rows)
```

If one of the parts is `NULL`, the whole result is `NULL`:

```sql
SELECT 'City: ' || NULL AS result;
```

```text
 result 
--------
 
(1 row)
```

Chapter 12 shows `concat()` and `COALESCE`, which help with this.

> In MySQL, `||` means logical OR by default. MySQL uses `CONCAT()` to join strings.

## SELECT without FROM

`FROM` is optional. Without it, PostgreSQL evaluates the expressions and returns one row. This is a quick way to test an expression or a function:

```sql
SELECT 2 + 2;
```

```text
 ?column? 
----------
        4
(1 row)
```

Watch out for integer division. When both numbers are integers, the result is an integer too:

```sql
SELECT 7 / 2 AS whole, 7.0 / 2 AS exact;
```

```text
 whole |       exact        
-------+--------------------
     3 | 3.5000000000000000
(1 row)
```

`SELECT now();` returns the current date and time, for example `2026-12-07 11:00:10.925485+00`. Your output will be different, because it shows the moment you run the query.

## DISTINCT

`DISTINCT` removes duplicate rows from the result. The `products` table has ten products but only three categories:

```sql
SELECT DISTINCT category FROM products ORDER BY category;
```

```text
  category   
-------------
 Books
 Electronics
 Office
(3 rows)
```

`ORDER BY category` sorts the result. Without it, PostgreSQL returns the rows in no particular order. Chapter 7 covers sorting.

With more than one column, `DISTINCT` removes rows where all the listed columns are the same.

## LIMIT and OFFSET

`LIMIT` returns only the first rows of the result. Use it with `ORDER BY`, so that "first" has a clear meaning:

```sql
SELECT name, price FROM products ORDER BY id LIMIT 3;
```

```text
          name          | price 
------------------------+-------
 SQL Basics             | 24.99
 PostgreSQL in Practice | 39.00
 Mechanical Keyboard    | 89.90
(3 rows)
```

`OFFSET` skips rows before it starts returning them. This gives you the second "page" of three products:

```sql
SELECT name, price FROM products ORDER BY id LIMIT 3 OFFSET 3;
```

```text
            name             | price  
-----------------------------+--------
 USB-C Hub                   |  34.50
 Noise-Cancelling Headphones | 149.00
 Desk Lamp                   |  27.00
(3 rows)
```

`LIMIT` is supported by PostgreSQL, MySQL and SQLite. The SQL standard form is `FETCH FIRST`, and PostgreSQL supports it too:

```sql
SELECT name, price FROM products ORDER BY id OFFSET 3 ROWS FETCH FIRST 3 ROWS ONLY;
```

```text
            name             | price  
-----------------------------+--------
 USB-C Hub                   |  34.50
 Noise-Cancelling Headphones | 149.00
 Desk Lamp                   |  27.00
(3 rows)
```

## A first look at COUNT

To count rows, use `COUNT(*)`:

```sql
SELECT COUNT(*) FROM customers;
```

```text
 count 
-------
     8
(1 row)
```

`COUNT` is an aggregate function: it turns many rows into one value. Chapter 7 covers `COUNT`, `SUM`, `AVG`, `MIN` and `MAX`.

## Summary

* `SELECT columns FROM table` reads data. Name the columns instead of using `*` in application code.
* `AS` renames a column in the result.
* You can calculate values with arithmetic and join text with `||`.
* `DISTINCT` removes duplicates, and `LIMIT` and `OFFSET` return part of the result.

So far every query returned all rows of a table. In the next chapter you will use `WHERE` to choose which rows you get back.
