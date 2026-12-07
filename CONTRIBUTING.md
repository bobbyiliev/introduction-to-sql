# Contributing

## Pull Requests

### Creating a Pull Request

This book has been designed so that people can easily expand it.
To request us to review changes that you create, you will need to create a pull request.
Creating a pull request is described in
 [this tutorial](https://www.digitalocean.com/community/tutorials/how-to-create-a-pull-request-on-github).

### File Location/Types

### [`ebook`](./ebook)

This directory holds all of the translations of the eBook.

### `ebook/{LANG}`
For English:
[`ebook/en`](./ebook/en)

In the `ebook/{LANG}` directory we have the translations of the eBook in particular languages.

If you are adding a new translation, make sure to make a copy of the `./ebook/en` directory and use the language code as the new directory name.

### `ebook/{LANG}/assets`
For English:
[`ebook/en/assets`](./ebook/en/assets)

All the HTML files and cover image for the 'Introduction to SQL' guide are located within the [`assets`](./ebook/en/assets) directory.

### `ebook/{LANG}/content`
For English:
[`ebook/en/content`](./ebook/en/content)

All the Markdown files for the 'Introduction to SQL' guide are located within the [`content`](./ebook/en/content) directory for the specific language.

For example if you are adding a Bulgarian translation copy the `./ebook/en` folder to `./ebook/bg`, translate the `.md` files in the `content` directory and submit a PR.

### `ebook/{LANG}/export`
For English:
[`ebook/en/export`](./ebook/en/export)

The PDF (light and dark theme) and EPUB versions of the 'Introduction to SQL' guide are in the [`export`](./ebook/en/export) directory. They are rebuilt automatically after every merge.

For example if you are adding a Bulgarian translation then `./ebook/bg/export`, will contain pdf version of book in both theme present in Bulgarian.

### Building the eBook

The eBook is built with [Ibis Next](https://github.com/Hi-Folks/ibis-next). See the [Build the eBook](README.md#build-the-ebook) section of the README for the steps.

### Writing chapters

- Every example uses the sample database in [`sample-db.sql`](sample-db.sql). Run each query on a current PostgreSQL version and paste the real output.
- Use `sql` code blocks for queries, `bash` for shell commands, and `text` for output.
- Write in plain English with short sentences, so readers whose first language is not English can follow. Avoid emoji.

## Issue Creation

In the event that you have a issue using the guide or have a suggest for a change but don't want to contribute changes,
 we are more than happy to help.
Make sure that when you create your issue, it follows the format for the type of issue you select
 (it has individual templates for each issue type).

Issue template types include the following:
 - Bug Reporting
 - Feature Requests
 - Help Requests
