# Sorting and Grouping

A table has no fixed order. If you do not ask for an order, PostgreSQL returns rows in whatever order is fastest for it, and that order can change. This chapter shows how to sort results with `ORDER BY` and how to summarize many rows with aggregate functions and `GROUP BY`.

## ORDER BY

`ORDER BY` sorts the result by one or more columns. The default direction is ascending (`ASC`), from small to large and from A to Z (output shortened):

```sql
SELECT name, price FROM products ORDER BY price;
```

```text
            name             | price  
-----------------------------+--------
 A5 Notebook                 |   4.50
 SQL Basics                  |  24.99
 Desk Lamp                   |  27.00
 USB-C Hub                   |  34.50
 ...
 Ergonomic Chair             | 249.00
(10 rows)
```

Add `DESC` for descending order. Together with `LIMIT`, this gives you a "top 3" list:

```sql
SELECT name, price FROM products ORDER BY price DESC LIMIT 3;
```

```text
            name             | price  
-----------------------------+--------
 Ergonomic Chair             | 249.00
 Noise-Cancelling Headphones | 149.00
 Mechanical Keyboard         |  89.90
(3 rows)
```

### Sorting by several columns

List several columns, separated by commas. PostgreSQL sorts by the first column, and uses the next one only when the first is equal. Each column has its own direction:

```sql
SELECT name, category, price FROM products ORDER BY category, price DESC;
```

```text
            name             |  category   | price  
-----------------------------+-------------+--------
 PostgreSQL in Practice      | Books       |  39.00
 SQL Basics                  | Books       |  24.99
 Noise-Cancelling Headphones | Electronics | 149.00
 Mechanical Keyboard         | Electronics |  89.90
 HD Webcam                   | Electronics |  59.99
 USB-C Hub                   | Electronics |  34.50
 Ergonomic Chair             | Office      | 249.00
 Monitor Stand               | Office      |  45.00
 Desk Lamp                   | Office      |  27.00
 A5 Notebook                 | Office      |   4.50
(10 rows)
```

If two rows can have the same value, add a second column (for example `name` or `id`) so the order is always the same. This matters when you page through results with `LIMIT` and `OFFSET`.

### NULLS FIRST and NULLS LAST

In PostgreSQL, `NULL` sorts as if it were larger than any other value. It comes last in ascending order and first in descending order. Emma Brown has no city, so she is last here:

```sql
SELECT name, city FROM customers ORDER BY city, name;
```

```text
     name     |  city   
--------------+---------
 Jonas Weber  | Berlin
 Alex Doe     | London
 Priya Patel  | London
 Lucia Rossi  | Madrid
 Maria Garcia | Madrid
 Kenji Sato   | Tokyo
 Sam Lee      | Toronto
 Emma Brown   | 
(8 rows)
```

`NULLS FIRST` or `NULLS LAST` after a column changes this (output shortened):

```sql
SELECT name, city FROM customers ORDER BY city NULLS FIRST, name;
```

```text
     name     |  city   
--------------+---------
 Emma Brown   | 
 Jonas Weber  | Berlin
 Alex Doe     | London
 ...
(8 rows)
```

> MySQL sorts `NULL` first in ascending order and does not support `NULLS FIRST` or `NULLS LAST`.

## Aggregate functions

An aggregate function takes many rows and returns one value. The five you will use most are:

| Function | Returns |
|----------|---------|
| `COUNT(*)` | the number of rows |
| `SUM(x)` | the total of `x` |
| `AVG(x)` | the average of `x` |
| `MIN(x)` | the smallest `x` |
| `MAX(x)` | the largest `x` |

```sql
SELECT COUNT(*) AS products,
       SUM(stock) AS units,
       MIN(price) AS cheapest,
       MAX(price) AS most_expensive,
       ROUND(AVG(price), 2) AS average_price
FROM products;
```

```text
 products | units | cheapest | most_expensive | average_price 
----------+-------+----------+----------------+---------------
       10 |   875 |     4.50 |         249.00 |         72.29
(1 row)
```

Without `ROUND`, `AVG` returns many decimal places (`72.2880000000000000`). `ROUND(value, 2)` keeps two.

You can aggregate an expression too. The total revenue of all order items is quantity times unit price, added up:

```sql
SELECT SUM(quantity * unit_price) AS revenue FROM order_items;
```

```text
 revenue 
---------
 1247.75
(1 row)
```

### Aggregates and NULL

Aggregate functions skip `NULL` values. `COUNT(*)` counts rows, but `COUNT(column)` counts only the rows where that column is not `NULL`. `COUNT(DISTINCT column)` counts the different values:

```sql
SELECT COUNT(*) AS customers, COUNT(city) AS with_city, COUNT(DISTINCT city) AS cities FROM customers;
```

```text
 customers | with_city | cities 
-----------+-----------+--------
         8 |         7 |      5
(1 row)
```

## GROUP BY

`GROUP BY` splits the rows into groups that share the same value, and runs the aggregate functions once per group. How many products are in each category:

```sql
SELECT category, COUNT(*) AS products FROM products GROUP BY category ORDER BY category;
```

```text
  category   | products 
-------------+----------
 Books       |        2
 Electronics |        4
 Office      |        4
(3 rows)
```

The total of each order, from `order_items` (output shortened):

```sql
SELECT order_id, SUM(quantity * unit_price) AS order_total
FROM order_items
GROUP BY order_id
ORDER BY order_id;
```

```text
 order_id | order_total 
----------+-------------
        1 |       38.49
        2 |       89.90
        3 |       66.00
        4 |      149.00
 ...
       12 |       93.99
(12 rows)
```

Every column in `SELECT` must either be in `GROUP BY` or be inside an aggregate function. Otherwise PostgreSQL does not know which value to show for the group:

```sql
SELECT category, name, COUNT(*) FROM products GROUP BY category;
```

```text
ERROR:  column "products.name" must appear in the GROUP BY clause or be used in an aggregate function
LINE 1: SELECT category, name, COUNT(*) FROM products GROUP BY categ...
                         ^
```

## HAVING vs WHERE

`WHERE` filters rows before they are grouped. `HAVING` filters groups after the aggregates are calculated. Orders with a total over 100:

```sql
SELECT order_id, SUM(quantity * unit_price) AS order_total
FROM order_items
GROUP BY order_id
HAVING SUM(quantity * unit_price) > 100
ORDER BY order_total DESC;
```

```text
 order_id | order_total 
----------+-------------
        6 |      249.00
       11 |      171.50
        4 |      149.00
        8 |      124.40
(4 rows)
```

You cannot use an aggregate in `WHERE`, because `WHERE` runs before the groups exist:

```sql
SELECT status, COUNT(*) FROM orders WHERE COUNT(*) > 2 GROUP BY status;
```

```text
ERROR:  aggregate functions are not allowed in WHERE
LINE 1: SELECT status, COUNT(*) FROM orders WHERE COUNT(*) > 2 GROUP...
                                                  ^
```

Many queries use both. This one ignores cancelled orders (`WHERE`), counts orders per customer, and keeps customers with more than one order (`HAVING`):

```sql
SELECT customer_id, COUNT(*) AS orders
FROM orders
WHERE status <> 'cancelled'
GROUP BY customer_id
HAVING COUNT(*) > 1
ORDER BY customer_id;
```

```text
 customer_id | orders 
-------------+--------
           1 |      3
           2 |      2
           3 |      2
           4 |      2
(4 rows)
```

To show customer names instead of ids, you need a `JOIN`, which chapter 11 covers.

## The order a query runs in

You write `SELECT` first, but PostgreSQL works through a query in this order:

1. `FROM`: pick the table.
2. `WHERE`: keep the matching rows.
3. `GROUP BY`: put the rows into groups.
4. `HAVING`: keep the matching groups.
5. `SELECT`: calculate the output columns and aliases.
6. `ORDER BY`: sort the result.
7. `LIMIT` / `OFFSET`: return part of the result.

This explains the rules in this chapter. `WHERE` cannot use aggregates, because groups do not exist yet. `HAVING` cannot use the alias `order_total`, because aliases are created later in `SELECT`, so you repeat the expression. `ORDER BY` runs after `SELECT`, so it can use the alias.

## Summary

* `ORDER BY` sorts with `ASC` or `DESC`, by one or more columns, and `NULLS FIRST` or `NULLS LAST` controls where `NULL` goes.
* `COUNT`, `SUM`, `AVG`, `MIN` and `MAX` turn many rows into one value. Use `ROUND` to tidy up averages.
* `GROUP BY` runs aggregates once per group. `WHERE` filters rows, `HAVING` filters groups.

You now know how to read and summarize data. The next chapters show how to change it, starting with `INSERT`.
