# Databases

Before you write any SQL, it helps to know what a database is and how it stores data. This chapter covers the few terms the rest of the book uses all the time.

## What a database is

A database is an organized collection of data that a program can store, search and change. A database management system (DBMS) is the software that does this work for you. It keeps the data on disk, lets many users work with it at the same time, and protects it from mistakes and crashes.

You work with databases every day without seeing them. An online shop keeps its customers, products and orders in a database. So does a bank, a chat app and a to-do list app.

## Relational databases

Most databases in use today are **relational** databases. A relational database stores data in **tables**, and the tables are related to each other through shared values.

A table looks a lot like a spreadsheet:

- A **column** has a name and a data type, for example `email` holds text and `joined_on` holds a date. Every value in a column has the same type.
- A **row** is one record, for example one customer. Some books call it a record or a tuple.
- Each row usually has an `id` column with a unique value, so you can point to exactly one row.

The difference from a spreadsheet is that the database enforces rules. You can say that a column must never be empty, that an email must be unique, or that every order must belong to an existing customer. The database then refuses data that breaks those rules.

## What SQL is

SQL (Structured Query Language) is the language you use to talk to a relational database. You use it to create tables, add rows, change and delete data, and above all to ask questions such as "which customers live in London?" or "how much did each product earn last month?".

SQL is a standard, so the same language works in many database systems. Each system adds its own extras, but the core you learn in this book is the same everywhere.

## Why this book uses PostgreSQL

The examples in this book use PostgreSQL 19. PostgreSQL (often called Postgres) is:

- Free and open source, with no paid edition.
- One of the most widely used databases in the world, from small side projects to very large companies.
- Close to the SQL standard, so what you learn here carries over to other systems.

Most of what you learn works the same way in MySQL, SQLite, SQL Server and others. Where PostgreSQL differs from MySQL in a way you are likely to meet, the book adds a short note.

## The sample database

Every chapter uses the same small online shop, stored in a database called `shop`. It has four tables:

- `customers`: the people who buy from the shop.
- `products`: the things the shop sells, with a category, price and stock count.
- `orders`: one row per order, with the customer and the order status.
- `order_items`: the products in each order, with the quantity and the price paid.

This is how the `customers` table looks when you read it with `psql`, the PostgreSQL command-line client:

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

The table has five columns and eight rows. Emma Brown has no city, so that value is empty. In SQL an unknown or missing value is called `NULL`. You will see more of it in later chapters.

The `orders` table does not repeat the customer's name. It stores `customer_id`, the `id` of a row in `customers`. This link between tables is what makes the database "relational".

In the next chapter you install PostgreSQL and load the `shop` database so you can run these queries yourself.
