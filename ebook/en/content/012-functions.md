# Common Functions

PostgreSQL has hundreds of built-in functions for working with text, numbers, dates and missing values. You can use them anywhere a value is allowed: in the `SELECT` list, in `WHERE`, in `ORDER BY` and in `GROUP BY`. This chapter covers the ones you will use most.

## String functions

`upper`, `lower` and `length` change the case of a text value and count its characters:

```sql
SELECT name, upper(name), lower(name), length(name)
FROM customers
WHERE id <= 3;
```

```text
     name     |    upper     |    lower     | length 
--------------+--------------+--------------+--------
 Alex Doe     | ALEX DOE     | alex doe     |      8
 Maria Garcia | MARIA GARCIA | maria garcia |     12
 Sam Lee      | SAM LEE      | sam lee      |      7
(3 rows)
```

A column made by a function is named after the function. Use `AS` to give it a better name.

`trim` removes spaces from both ends, which helps with values typed into a form. The brackets here only show where the text starts and ends:

```sql
SELECT '[' || trim('  SQL Basics  ') || ']' AS trimmed;
```

```text
   trimmed    
--------------
 [SQL Basics]
(1 row)
```

To take part of a string, use `left`, `right` or `substring`. `split_part` splits a string on a separator and returns one piece:

```sql
SELECT email,
       left(email, 3) AS first_three,
       substring(email FROM 1 FOR 4) AS first_four,
       split_part(email, '@', 1) AS username,
       split_part(email, '@', 2) AS domain
FROM customers
WHERE id <= 2;
```

```text
       email       | first_three | first_four | username |   domain    
-------------------+-------------+------------+----------+-------------
 alex@example.com  | ale         | alex       | alex     | example.com
 maria@example.com | mar         | mari       | maria    | example.com
(2 rows)
```

`replace` swaps every copy of one piece of text for another. Together with `lower`, it can turn product names into URL slugs:

```sql
SELECT name, lower(replace(name, ' ', '-')) AS slug
FROM products
WHERE category = 'Books';
```

```text
          name          |          slug          
------------------------+------------------------
 SQL Basics             | sql-basics
 PostgreSQL in Practice | postgresql-in-practice
(2 rows)
```

### Joining strings: || and concat

The `||` operator joins strings together. If any part is `NULL`, the whole result is `NULL`. Emma Brown has no city, so her label is empty:

```sql
SELECT name || ' (' || city || ')' AS with_pipes,
       concat(name, ' (', city, ')') AS with_concat
FROM customers
WHERE id IN (5, 6);
```

```text
      with_pipes      |     with_concat      
----------------------+----------------------
 Jonas Weber (Berlin) | Jonas Weber (Berlin)
                      | Emma Brown ()
(2 rows)
```

`concat` treats `NULL` as an empty string. Use it, or `COALESCE` (covered below), when a part can be missing.

## Numeric functions

`round` rounds to a number of decimal places, `ceil` rounds up to a whole number, `floor` rounds down, and `abs` removes the minus sign:

```sql
SELECT name, price,
       round(price * 0.9, 2) AS sale_price,
       ceil(price) AS up,
       floor(price) AS down,
       abs(price - 50) AS distance_from_50
FROM products
WHERE category = 'Books';
```

```text
          name          | price | sale_price | up | down | distance_from_50 
------------------------+-------+------------+----+------+------------------
 SQL Basics             | 24.99 |      22.49 | 25 |   24 |            25.01
 PostgreSQL in Practice | 39.00 |      35.10 | 39 |   39 |            11.00
(2 rows)
```

Be careful when you divide two integers. PostgreSQL then does integer division and drops the remainder:

```sql
SELECT 7 / 2 AS integer_division, 7 / 2.0 AS decimal_division, 7 % 2 AS remainder;
```

```text
 integer_division |  decimal_division  | remainder 
------------------+--------------------+-----------
                3 | 3.5000000000000000 |         1
(1 row)
```

If one side is a decimal number, the result is decimal too. The section on casts below shows how to convert a column.

## Date and time functions

`now()` returns the current date and time as a `timestamptz`, and `current_date` returns today's date. Their values change every time you run them:

```sql
SELECT now(), current_date;
```

The examples below use the fixed dates in the shop data so that you get the same output as the book.

### Date arithmetic with intervals

An `interval` is a length of time, such as `'3 days'` or `'1 month'`. You can add it to a date or a timestamp. Subtracting one date from another gives the number of days between them:

```sql
SELECT id,
       ordered_at,
       ordered_at + interval '3 days' AS expected_delivery,
       date '2026-06-30' - ordered_at::date AS days_ago
FROM orders
WHERE id <= 3;
```

```text
 id |       ordered_at       |   expected_delivery    | days_ago 
----+------------------------+------------------------+----------
  1 | 2026-02-03 10:15:00+00 | 2026-02-06 10:15:00+00 |      147
  2 | 2026-02-10 14:02:00+00 | 2026-02-13 14:02:00+00 |      140
  3 | 2026-03-01 09:30:00+00 | 2026-03-04 09:30:00+00 |      121
(3 rows)
```

A common use is a filter on recent rows. This query returns the orders from the last 30 days, so the result depends on the day you run it:

```sql
SELECT id, ordered_at FROM orders WHERE ordered_at > now() - interval '30 days';
```

`age` returns the time between two dates in years, months and days:

```sql
SELECT name, joined_on, age(date '2026-12-01', joined_on) AS member_for
FROM customers
WHERE id IN (1, 8);
```

```text
    name     | joined_on  |   member_for    
-------------+------------+-----------------
 Alex Doe    | 2026-01-05 | 10 mons 27 days
 Lucia Rossi | 2026-06-11 | 5 mons 20 days
(2 rows)
```

With one argument, `age(joined_on)` measures from today.

### extract and date_trunc

`extract` takes one part out of a date or timestamp, such as the year, month, day or hour. `date_trunc` cuts a timestamp down to the start of a day, week, month or year:

```sql
SELECT id,
       ordered_at,
       extract(month FROM ordered_at) AS month,
       extract(hour FROM ordered_at) AS hour,
       date_trunc('month', ordered_at) AS month_start
FROM orders
WHERE id IN (1, 9);
```

```text
 id |       ordered_at       | month | hour |      month_start       
----+------------------------+-------+------+------------------------
  1 | 2026-02-03 10:15:00+00 |     2 |   10 | 2026-02-01 00:00:00+00
  9 | 2026-05-18 19:10:00+00 |     5 |   19 | 2026-05-01 00:00:00+00
(2 rows)
```

`date_trunc` is the usual way to group rows by period. Orders per month:

```sql
SELECT date_trunc('month', ordered_at) AS month, count(*) AS orders
FROM orders
GROUP BY month
ORDER BY month;
```

```text
         month          | orders 
------------------------+--------
 2026-02-01 00:00:00+00 |      2
 2026-03-01 00:00:00+00 |      3
 2026-04-01 00:00:00+00 |      2
 2026-05-01 00:00:00+00 |      2
 2026-06-01 00:00:00+00 |      3
(5 rows)
```

### Formatting with to_char

`to_char` turns a date or number into text in the format you choose. `YYYY` is the year, `MM` the month number, `Mon` and `Month` the month name, `DD` the day, and `HH24:MI` the time:

```sql
SELECT id,
       to_char(ordered_at, 'DD Mon YYYY') AS short_date,
       to_char(ordered_at, 'FMMonth FMDD, YYYY HH24:MI') AS long_date
FROM orders
WHERE id <= 3;
```

```text
 id | short_date  |        long_date        
----+-------------+-------------------------
  1 | 03 Feb 2026 | February 3, 2026 10:15
  2 | 10 Feb 2026 | February 10, 2026 14:02
  3 | 01 Mar 2026 | March 1, 2026 09:30
(3 rows)
```

The `FM` prefix removes the padding spaces that `Month` and `DD` add by default. The [formatting functions](https://www.postgresql.org/docs/current/functions-formatting.html) page lists every pattern.

## Handling NULL

### COALESCE

`COALESCE` takes any number of arguments and returns the first one that is not `NULL`. Use it to show a default value:

```sql
SELECT name, COALESCE(city, 'Unknown') AS city
FROM customers
WHERE id IN (5, 6);
```

```text
    name     |  city   
-------------+---------
 Jonas Weber | Berlin
 Emma Brown  | Unknown
(2 rows)
```

It is also useful after a `LEFT JOIN`, where a customer with no orders gets `NULL` from `sum`. `COALESCE` turns that into 0:

```sql
SELECT c.name, COALESCE(sum(oi.quantity * oi.unit_price), 0) AS total_spent
FROM customers AS c
LEFT JOIN orders AS o ON o.customer_id = c.id
LEFT JOIN order_items AS oi ON oi.order_id = o.id
WHERE c.id IN (1, 8)
GROUP BY c.id, c.name
ORDER BY c.id;
```

```text
    name     | total_spent 
-------------+-------------
 Alex Doe    |      198.48
 Lucia Rossi |           0
(2 rows)
```

> In MySQL, `IFNULL(a, b)` works like `COALESCE(a, b)` with two arguments. PostgreSQL has no `IFNULL`, but `COALESCE` works in both.

### NULLIF

`NULLIF(a, b)` returns `NULL` when `a` equals `b`, and `a` otherwise. Its main use is to avoid dividing by zero. `SELECT 10 / 0` fails with `ERROR:  division by zero`, but dividing by `NULL` gives `NULL`:

```sql
SELECT 10 / NULLIF(0, 0) AS result;
```

```text
 result 
--------
       
(1 row)
```

In a real query this looks like `total / NULLIF(item_count, 0)`.

### IS DISTINCT FROM

A comparison with `NULL` is never true, so `city <> 'London'` skips Emma Brown, whose city is `NULL`. `IS DISTINCT FROM` treats `NULL` as a normal value:

```sql
SELECT name, city FROM customers WHERE city IS DISTINCT FROM 'London';
```

```text
     name     |  city   
--------------+---------
 Maria Garcia | Madrid
 Sam Lee      | Toronto
 Jonas Weber  | Berlin
 Emma Brown   | 
 Kenji Sato   | Tokyo
 Lucia Rossi  | Madrid
(6 rows)
```

## CASE expressions

`CASE` returns a value based on conditions, like an if/else. PostgreSQL checks each `WHEN` in order and uses the first one that is true. `ELSE` is the value when none match. Without `ELSE`, the result is `NULL`:

```sql
SELECT name, price,
       CASE
           WHEN price < 30 THEN 'budget'
           WHEN price < 100 THEN 'standard'
           ELSE 'premium'
       END AS price_band
FROM products
ORDER BY price;
```

```text
            name             | price  | price_band 
-----------------------------+--------+------------
 A5 Notebook                 |   4.50 | budget
 SQL Basics                  |  24.99 | budget
 Desk Lamp                   |  27.00 | budget
 USB-C Hub                   |  34.50 | standard
...
(10 rows)
```

(output shortened)

When you compare one column to fixed values, the short form is easier to read:

```sql
SELECT id, status,
       CASE status WHEN 'pending' THEN 'Not sent yet' WHEN 'cancelled' THEN 'Cancelled' ELSE 'Sent' END AS message
FROM orders
WHERE id IN (6, 8, 10);
```

```text
 id |  status   |   message    
----+-----------+--------------
  6 | cancelled | Cancelled
  8 | shipped   | Sent
 10 | pending   | Not sent yet
(3 rows)
```

## Casts

A cast converts a value from one type to another. PostgreSQL has two ways to write it: the standard `CAST(value AS type)` and the shorter `value::type`. Both do the same thing:

```sql
SELECT CAST('2026-06-01' AS date) AS standard_cast,
       '2026-06-01'::date + 30 AS short_cast,
       24.99::integer AS whole_number,
       7::numeric / 2 AS decimal_division;
```

```text
 standard_cast | short_cast | whole_number |  decimal_division  
---------------+------------+--------------+--------------------
 2026-06-01    | 2026-07-01 |           25 | 3.5000000000000000
(1 row)
```

Adding 30 to a `date` adds 30 days. Casting `24.99` to `integer` rounds it to 25. Casting one side of a division to `numeric` avoids integer division, as in `sum(quantity)::numeric / count(*)`. You already saw `ordered_at::date`, which keeps only the date part of a timestamp.

If a value cannot be converted, PostgreSQL stops with an error:

```sql
SELECT 'abc'::integer;
```

```text
ERROR:  invalid input syntax for type integer: "abc"
LINE 1: SELECT 'abc'::integer;
               ^
```

## Summary

* Text: `upper`, `lower`, `length`, `trim`, `left`, `substring`, `split_part`, `replace`, `||` and `concat`.
* Numbers: `round`, `ceil`, `floor`, `abs`. Integer divided by integer drops the remainder.
* Dates: `now()`, `current_date`, `interval` arithmetic, `age`, `extract`, `date_trunc` and `to_char`.
* `NULL`: `COALESCE` for defaults, `NULLIF` to avoid division by zero, `IS DISTINCT FROM` for comparisons.
* `CASE` for if/else logic, and `::` or `CAST` to change types.

The [functions and operators](https://www.postgresql.org/docs/current/functions.html) chapter of the PostgreSQL documentation has the full list. The next chapter shows how to put one query inside another.
