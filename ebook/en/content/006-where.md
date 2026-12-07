# WHERE

`WHERE` filters rows. You give it a condition, and the query returns only the rows where that condition is true. You will use the same `WHERE` clause later with `UPDATE` and `DELETE`.

`WHERE` comes after `FROM`:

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

Text values go in single quotes: `'London'`. Double quotes are for names of tables and columns, so `"London"` would mean a column called London. Numbers need no quotes.

## Comparison operators

| Operator | Meaning |
|----------|---------|
| `=` | equal |
| `<>` or `!=` | not equal |
| `<` | less than |
| `>` | greater than |
| `<=` | less than or equal |
| `>=` | greater than or equal |

For example, products that cost more than 50:

```sql
SELECT name, price FROM products WHERE price > 50;
```

```text
            name             | price  
-----------------------------+--------
 Mechanical Keyboard         |  89.90
 Noise-Cancelling Headphones | 149.00
 Ergonomic Chair             | 249.00
 HD Webcam                   |  59.99
(4 rows)
```

The same operators work with text and dates. Dates are written as text in the form `'YYYY-MM-DD'`, for example `joined_on >= '2026-04-01'`.

## AND, OR and NOT

`AND` returns rows where both conditions are true:

```sql
SELECT name, category, price FROM products WHERE category = 'Office' AND price < 30;
```

```text
    name     | category | price 
-------------+----------+-------
 Desk Lamp   | Office   | 27.00
 A5 Notebook | Office   |  4.50
(2 rows)
```

`OR` returns rows where at least one condition is true:

```sql
SELECT name, city FROM customers WHERE city = 'Berlin' OR city = 'Tokyo';
```

```text
    name     |  city  
-------------+--------
 Jonas Weber | Berlin
 Kenji Sato  | Tokyo
(2 rows)
```

`NOT` reverses a condition:

```sql
SELECT name, category FROM products WHERE NOT (category = 'Electronics' OR category = 'Office');
```

```text
          name          | category 
------------------------+----------
 SQL Basics             | Books
 PostgreSQL in Practice | Books
(2 rows)
```

### Use parentheses when you mix AND and OR

`AND` is evaluated before `OR`, the same way `*` comes before `+` in arithmetic. This query looks like it asks for Books or Office products over 100:

```sql
SELECT name, category, price FROM products WHERE category = 'Books' OR category = 'Office' AND price > 100;
```

```text
          name          | category | price  
------------------------+----------+--------
 SQL Basics             | Books    |  24.99
 PostgreSQL in Practice | Books    |  39.00
 Ergonomic Chair        | Office   | 249.00
(3 rows)
```

PostgreSQL read it as "Books, or (Office and over 100)", so the cheap books are in the result. Parentheses make your meaning clear:

```sql
SELECT name, category, price FROM products WHERE (category = 'Books' OR category = 'Office') AND price > 100;
```

```text
      name       | category | price  
-----------------+----------+--------
 Ergonomic Chair | Office   | 249.00
(1 row)
```

Add parentheses every time you mix `AND` and `OR`, even when you know the rules. They make the query easier to read and harder to get wrong.

## IN

`IN` checks a value against a list. It is a shorter way to write several `OR` conditions on the same column:

```sql
SELECT name, city FROM customers WHERE city IN ('Madrid', 'Berlin', 'Tokyo');
```

```text
     name     |  city  
--------------+--------
 Maria Garcia | Madrid
 Jonas Weber  | Berlin
 Kenji Sato   | Tokyo
 Lucia Rossi  | Madrid
(4 rows)
```

`NOT IN` returns the rows that do not match any value in the list.

## BETWEEN

`BETWEEN` checks a range. Both ends are included, so `BETWEEN 25 AND 50` means `price >= 25 AND price <= 50`:

```sql
SELECT name, price FROM products WHERE price BETWEEN 25 AND 50;
```

```text
          name          | price 
------------------------+-------
 PostgreSQL in Practice | 39.00
 USB-C Hub              | 34.50
 Desk Lamp              | 27.00
 Monitor Stand          | 45.00
(4 rows)
```

Be careful with `BETWEEN` on timestamps. `ordered_at BETWEEN '2026-03-01' AND '2026-03-31'` misses orders placed during the day on March 31, because `'2026-03-31'` means midnight at the start of that day. For a time range, use `>=` for the start and `<` for the day after the end:

```sql
SELECT id, ordered_at, status FROM orders WHERE ordered_at >= '2026-03-01' AND ordered_at < '2026-04-01';
```

```text
 id |       ordered_at       |  status   
----+------------------------+-----------
  3 | 2026-03-01 09:30:00+00 | delivered
  4 | 2026-03-12 18:45:00+00 | delivered
  5 | 2026-03-20 11:00:00+00 | delivered
(3 rows)
```

## Pattern matching with LIKE and ILIKE

`LIKE` matches text against a pattern with two wildcards:

* `%` matches any number of characters, including none.
* `_` matches exactly one character.

Products whose name starts with M:

```sql
SELECT name FROM products WHERE name LIKE 'M%';
```

```text
        name         
---------------------
 Mechanical Keyboard
 Monitor Stand
(2 rows)
```

Customers whose email has exactly three characters before the `@`:

```sql
SELECT name, email FROM customers WHERE email LIKE '___@%';
```

```text
  name   |      email      
---------+-----------------
 Sam Lee | sam@example.com
(1 row)
```

`LIKE` is case sensitive in PostgreSQL. `'%Book%'` does not match "A5 Notebook", because of the capital B:

```sql
SELECT name FROM products WHERE name LIKE '%Book%';
```

```text
 name 
------
(0 rows)
```

`ILIKE` works the same way but ignores case:

```sql
SELECT name FROM products WHERE name ILIKE '%book%';
```

```text
    name     
-------------
 A5 Notebook
(1 row)
```

> `ILIKE` is a PostgreSQL extension. In MySQL, `LIKE` is usually case insensitive already, because of the default collation.

A pattern that starts with `%` cannot use a normal index, so it gets slow on large tables. For real search features, look at PostgreSQL [full text search](https://www.postgresql.org/docs/current/textsearch.html).

## IS NULL and IS NOT NULL

Emma Brown has no city. Her `city` is `NULL`. You might try to find her like this:

```sql
SELECT name, city FROM customers WHERE city = NULL;
```

```text
 name | city 
------+------
(0 rows)
```

No rows. `NULL` means "unknown", and comparing anything with an unknown value gives an unknown result, not true. Even `NULL = NULL` is unknown. `WHERE` keeps only rows where the condition is true, so it drops rows where the result is unknown. To test for `NULL`, use `IS NULL`:

```sql
SELECT name, city FROM customers WHERE city IS NULL;
```

```text
    name    | city 
------------+------
 Emma Brown | 
(1 row)
```

`IS NOT NULL` returns the other seven customers. The same rule explains a common surprise: `WHERE city <> 'London'` returns five customers, not six, because Emma's unknown city is not "different from London" either.

## Logical operators at a glance

| Operator | True when |
|----------|-----------|
| `AND` | both conditions are true |
| `OR` | at least one condition is true |
| `NOT` | the condition is false |
| `IN` | the value equals one of the values in a list |
| `BETWEEN` | the value is inside a range, ends included |
| `LIKE` / `ILIKE` | the text matches a pattern |
| `IS NULL` | the value is `NULL` |
| `EXISTS` | a subquery returns at least one row |
| `ANY` | the comparison is true for at least one value from a subquery |
| `ALL` | the comparison is true for every value from a subquery |

`EXISTS`, `ANY` and `ALL` work with subqueries, which chapter 13 covers. The PostgreSQL documentation lists all [comparison operators](https://www.postgresql.org/docs/current/functions-comparison.html) and [pattern matching](https://www.postgresql.org/docs/current/functions-matching.html) options.

## Summary

* `WHERE` keeps the rows where the condition is true.
* Combine conditions with `AND`, `OR` and `NOT`, and use parentheses when you mix them.
* `IN`, `BETWEEN`, `LIKE` and `ILIKE` make common conditions shorter.
* Use `IS NULL` and `IS NOT NULL` to find missing values. `= NULL` never matches.

In the next chapter you will sort results with `ORDER BY` and summarize them with `GROUP BY`.
