# Conclusion

You have reached the end of the book. You now know enough SQL to work with PostgreSQL and most other relational databases.

## What you learned

- How relational databases store data in tables, and how to install PostgreSQL and load the `shop` sample database.
- How to create tables with data types, primary keys, foreign keys and constraints, and the basic rules of SQL syntax.
- How to read data with `SELECT`, filter it with `WHERE`, sort it with `ORDER BY`, and summarize it with `GROUP BY` and `HAVING`.
- How to change data with `INSERT`, `UPDATE` and `DELETE`.
- How to combine tables with joins, use common functions for text, numbers and dates, and write subqueries, CTEs and `UNION` queries.
- How to save queries as views, rank and compare rows with window functions, and speed up queries with indexes.
- How to react to changes with triggers, group changes in transactions, and control access with users and permissions.
- How to protect an application from SQL injection, and how to back up and restore a database with `pg_dump`.
- How Materialize keeps the results of views up to date as the data in PostgreSQL changes.

## Next steps

- **Practice on your own data.** Load a CSV file you care about, such as your expenses or data from your job, and write queries that answer real questions about it. Use [dbdiagram.io](https://dbdiagram.io/) to sketch tables and relations before you create them.
- **Read the PostgreSQL documentation.** The [PostgreSQL docs](https://www.postgresql.org/docs/current/) are clear and complete. The tutorial and the SQL command reference are good places to start.
- **Learn an ORM.** Most applications talk to the database through an ORM or query builder, such as Eloquent, Django, SQLAlchemy or Prisma. Knowing SQL helps you understand the queries it writes and fix the slow ones.
- **Try live queries.** If you skipped it, go back to the "Live Queries with Materialize" chapter and see how views can stay up to date without a refresh.
- **Practice DevOps skills.** [DevOps Daily](https://devops-daily.com/) has hands-on tutorials, exercises and quizzes on Docker, Kubernetes, Terraform and CI/CD.

If you found this book useful, star the project on [GitHub](https://github.com/bobbyiliev/introduction-to-sql). If you find a mistake or have an idea for a better example, open an issue or a pull request.

## Other eBooks

Some other open-source eBooks that you might find useful:

- [101 Linux Commands](https://github.com/bobbyiliev/101-linux-commands)
- [Introduction to Bash Scripting](https://github.com/bobbyiliev/introduction-to-bash-scripting)
- [Introduction to Git and GitHub](https://github.com/bobbyiliev/introduction-to-git-and-github-ebook)
- [Introduction to Docker](https://github.com/bobbyiliev/introduction-to-docker-ebook)
- [Introduction to Kubernetes](https://github.com/bobbyiliev/introduction-to-kubernetes-ebook)
- [Introduction to Laravel Go](https://github.com/bobbyiliev/introduction-to-laravel-go-ebook)
