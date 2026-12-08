# Getting started

This guide walks you through installing Lantern and publishing your first site.

## Install

Lantern runs on macOS, Linux and Windows.

```bash
# macOS
brew install lantern

# Any platform with Node.js 20+
npm install --global lantern-cli
```

Check that it works:

```console
$ lantern --version
lantern 2.1.0
```

## Create a site

```bash
lantern new my-notes
```

This creates a `lantern.yml` file next to a `notes/` folder. Open it in your editor and set a
title:

```yaml
title: My Notes
baseUrl: /
theme: auto
```

## Write your first note

Notes are plain Markdown files. Lantern reads the first heading as the page title:

```markdown
# Weekly review

- Finished the *search* prototype
- Next: themes
```

## Build and preview

```bash
lantern build   # writes the site to ./site
lantern serve   # rebuilds as you edit
```

> [!TIP]
> `lantern serve --open` opens the preview in your browser as soon as it's ready.

## Next steps

- Tune the build in [Configuration](configuration.md).
- Add behaviour with [plugins](advanced/plugins.md).
- See every command in the [CLI reference](../reference/cli.md).
