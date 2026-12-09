<p align="center"><img src="ebook/en/assets/cover.jpg" height="450" width="auto" alt="Introduction to SQL cover"></p>

<div align="center">
    <p>
        <a name="stars"><img src="https://img.shields.io/github/stars/bobbyiliev/introduction-to-sql?style=for-the-badge"></a>
        <a name="forks"><img src="https://img.shields.io/github/forks/bobbyiliev/introduction-to-sql?logoColor=green&style=for-the-badge"></a>
        <a name="contributions"><img src="https://img.shields.io/github/contributors/bobbyiliev/introduction-to-sql?logoColor=green&style=for-the-badge"></a>
        <a name="license"><img src="https://img.shields.io/github/license/bobbyiliev/introduction-to-sql?style=for-the-badge"></a>
    </p>
</div>

# Introduction to SQL

A free, open-source eBook that teaches you SQL with PostgreSQL. You will learn how to create tables, add and change data, and write queries that answer real questions, from a simple `SELECT` to joins, subqueries and window functions.

The book is for anyone who is new to SQL: developers, system administrators, DevOps engineers, data analysts and students. Every chapter uses the same small online shop database, so you can run each example yourself. Every query was checked on PostgreSQL 19, and the book notes where MySQL is different.

**If the book helps you, please give the repository a star.**

## Download

- **PDF**: [light theme](https://github.com/bobbyiliev/introduction-to-sql/raw/main/ebook/en/export/introduction-to-sql-light.pdf) or [dark theme](https://github.com/bobbyiliev/introduction-to-sql/raw/main/ebook/en/export/introduction-to-sql-dark.pdf)
- **EPUB** for e-readers: [introduction-to-sql.epub](https://github.com/bobbyiliev/introduction-to-sql/raw/main/ebook/en/export/introduction-to-sql.epub)
- **Website**: [sql.bobby.sh](https://sql.bobby.sh)

Released versions are on the [releases page](https://github.com/bobbyiliev/introduction-to-sql/releases).

## Sample database

Every chapter uses [`sample-db.sql`](sample-db.sql), a small online shop with customers, products, orders and order items. Chapter 2 shows how to load it. With PostgreSQL installed, it takes two commands:

```bash
createdb shop
psql -d shop -f sample-db.sql
```

Run the file again at any time to reset the data.

## Chapters

- [About the book](ebook/en/content/000-introduction.md)
- [Databases](ebook/en/content/001-databases.md)
- [Installing PostgreSQL](ebook/en/content/002-install-postgresql.md)
- [Tables](ebook/en/content/003-creating-tables.md)
- [Basic Syntax](ebook/en/content/004-basic-syntax.md)
- [SELECT](ebook/en/content/005-select.md)
- [WHERE](ebook/en/content/006-where.md)
- [Sorting and Grouping](ebook/en/content/007-order-and-group-by.md)
- [INSERT](ebook/en/content/008-insert.md)
- [UPDATE](ebook/en/content/009-update.md)
- [DELETE](ebook/en/content/010-delete.md)
- [JOIN](ebook/en/content/011-join.md)
- [Common Functions](ebook/en/content/012-functions.md)
- [Subqueries and CTEs](ebook/en/content/013-sub-queries.md)
- [Combining Queries](ebook/en/content/014-unions.md)
- [Views](ebook/en/content/015-views.md)
- [Window Functions](ebook/en/content/016-window-functions.md)
- [Indexes](ebook/en/content/017-indexes.md)
- [Triggers](ebook/en/content/019-triggers-in-sql.md)
- [Transactions](ebook/en/content/020-TCL-commands.md)
- [Users and Permissions](ebook/en/content/021-DCL-commands.md)
- [SQL Injection](ebook/en/content/022-sql-injection.md)
- [Backups with pg_dump](ebook/en/content/100-backups.md)
- [Live Queries with Materialize](ebook/en/content/101-learn-materialize.md)
- [Conclusion](ebook/en/content/999-conclusion.md)

## Sponsors

Thank you to the sponsors who support this book.

- **[DevOps Daily](https://devops-daily.com/)**: hands-on DevOps tutorials, interactive simulators, quizzes and exercises, and a weekly newsletter. A good next step after this book, with topics like Docker, Kubernetes, Terraform and CI/CD.
- **[Materialize](https://materialize.com/)**: a live data layer that you query with PostgreSQL-style SQL. It keeps the results of your views up to date as the data changes, and the book has a chapter on it.
- **[DigitalOcean](https://m.do.co/c/2a9bba940f39)**: if you need a server or a managed PostgreSQL database for your projects, you can create one on DigitalOcean with this referral link.
- **[DevDojo](https://devdojo.com?ref=bobbyiliev)**: tutorials, courses and a community for web developers.

## Build the eBook

The eBook is built with [Ibis Next](https://github.com/Hi-Folks/ibis-next). You need PHP 8.2 or newer and Composer.

```bash
composer global require hi-folks/ibis-next
cd ebook/en
ibis-next pdf          # PDF, light theme
ibis-next pdf dark     # PDF, dark theme
ibis-next epub         # EPUB
```

The files are saved in `ebook/en/export/`.

Every merge to `main` rebuilds the files. A new release is created by running the "Build eBooks" workflow from the Actions tab.

## About the author

My name is Bobby Iliev, and I have been working as a Linux DevOps Engineer since 2014. I am a Linux lover and a supporter of open source, and I believe in sharing knowledge.

Visit my blog at [bobbyiliev.com](https://bobbyiliev.com), follow me on X [@bobbyiliev\_](https://x.com/bobbyiliev_), or [buy me a coffee](https://www.buymeacoffee.com/bobbyiliev).

## Other eBooks

- [101 Linux Commands](https://github.com/bobbyiliev/101-linux-commands)
- [Introduction to Bash Scripting](https://github.com/bobbyiliev/introduction-to-bash-scripting)
- [Introduction to Git and GitHub](https://github.com/bobbyiliev/introduction-to-git-and-github-ebook)
- [Introduction to Docker](https://github.com/bobbyiliev/introduction-to-docker-ebook)
- [Introduction to Kubernetes](https://github.com/bobbyiliev/introduction-to-kubernetes-ebook)
- [Introduction to Laravel Go](https://github.com/bobbyiliev/introduction-to-laravel-go-ebook)
- [Introduction to Terraform](https://leanpub.com/introduction-to-terraform)
- [Introduction to Linux](https://leanpub.com/introduction-to-linux)

## Contributing

Contributions are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) before you open a pull request.

## Star history

[![Star History Chart](https://api.star-history.com/svg?repos=bobbyiliev/introduction-to-sql&type=date&legend=top-left)](https://www.star-history.com/#bobbyiliev/introduction-to-sql&type=date&legend=top-left)

## License

[MIT](LICENSE)
