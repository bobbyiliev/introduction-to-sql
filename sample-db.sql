-- Sample database for the "Introduction to SQL" eBook.
-- A small online shop with customers, products, orders and order items.
--
-- Load it into a database called shop:
--   createdb shop
--   psql -d shop -f sample-db.sql
--
-- Run the file again at any time to reset the data.

DROP TABLE IF EXISTS order_items, orders, products, customers CASCADE;

CREATE TABLE customers (
    id        integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name      text NOT NULL,
    email     text NOT NULL UNIQUE,
    city      text,
    joined_on date NOT NULL DEFAULT current_date
);

CREATE TABLE products (
    id       integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name     text NOT NULL,
    category text NOT NULL,
    price    numeric(10, 2) NOT NULL CHECK (price >= 0),
    stock    integer NOT NULL DEFAULT 0
);

CREATE TABLE orders (
    id          integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id integer NOT NULL REFERENCES customers (id),
    ordered_at  timestamptz NOT NULL DEFAULT now(),
    status      text NOT NULL DEFAULT 'pending'
                CHECK (status IN ('pending', 'shipped', 'delivered', 'cancelled'))
);

CREATE TABLE order_items (
    order_id   integer NOT NULL REFERENCES orders (id) ON DELETE CASCADE,
    product_id integer NOT NULL REFERENCES products (id),
    quantity   integer NOT NULL CHECK (quantity > 0),
    unit_price numeric(10, 2) NOT NULL,
    PRIMARY KEY (order_id, product_id)
);

INSERT INTO customers (name, email, city, joined_on) VALUES
    ('Alex Doe',     'alex@example.com',  'London',  '2026-01-05'),
    ('Maria Garcia', 'maria@example.com', 'Madrid',  '2026-01-12'),
    ('Sam Lee',      'sam@example.com',   'Toronto', '2026-02-01'),
    ('Priya Patel',  'priya@example.com', 'London',  '2026-02-14'),
    ('Jonas Weber',  'jonas@example.com', 'Berlin',  '2026-03-03'),
    ('Emma Brown',   'emma@example.com',  NULL,      '2026-04-20'),
    ('Kenji Sato',   'kenji@example.com', 'Tokyo',   '2026-05-02'),
    ('Lucia Rossi',  'lucia@example.com', 'Madrid',  '2026-06-11');

INSERT INTO products (name, category, price, stock) VALUES
    ('SQL Basics',                  'Books',        24.99, 120),
    ('PostgreSQL in Practice',      'Books',        39.00,  45),
    ('Mechanical Keyboard',         'Electronics',  89.90,  30),
    ('USB-C Hub',                   'Electronics',  34.50,  75),
    ('Noise-Cancelling Headphones', 'Electronics', 149.00,  12),
    ('Desk Lamp',                   'Office',       27.00,  60),
    ('A5 Notebook',                 'Office',        4.50, 500),
    ('Ergonomic Chair',             'Office',      249.00,   8),
    ('Monitor Stand',               'Office',       45.00,   0),
    ('HD Webcam',                   'Electronics',  59.99,  25);

INSERT INTO orders (customer_id, ordered_at, status) VALUES
    (1, '2026-02-03 10:15:00+00', 'delivered'),
    (2, '2026-02-10 14:02:00+00', 'delivered'),
    (1, '2026-03-01 09:30:00+00', 'delivered'),
    (3, '2026-03-12 18:45:00+00', 'delivered'),
    (4, '2026-03-20 11:00:00+00', 'delivered'),
    (5, '2026-04-02 16:20:00+00', 'cancelled'),
    (2, '2026-04-15 08:05:00+00', 'delivered'),
    (6, '2026-05-01 12:40:00+00', 'shipped'),
    (7, '2026-05-18 19:10:00+00', 'delivered'),
    (3, '2026-06-03 13:25:00+00', 'pending'),
    (4, '2026-06-09 10:50:00+00', 'shipped'),
    (1, '2026-06-20 17:35:00+00', 'pending');

INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
    (1,  1,  1,  24.99), (1,  7, 3,   4.50),
    (2,  3,  1,  89.90),
    (3,  2,  1,  39.00), (3,  6, 1,  27.00),
    (4,  5,  1, 149.00),
    (5,  1,  2,  24.99), (5,  4, 1,  34.50),
    (6,  8,  1, 249.00),
    (7,  7, 10,   4.50), (7,  6, 1,  27.00),
    (8,  3,  1,  89.90), (8,  4, 1,  34.50),
    (9,  2,  1,  39.00), (9,  1, 1,  24.99),
    (10, 9,  1,  45.00),
    (11, 5,  1, 149.00), (11, 7, 5,   4.50),
    (12, 4,  2,  34.50), (12, 1, 1,  24.99);
