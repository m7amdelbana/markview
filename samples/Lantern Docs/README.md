# Lantern

Lantern is a small, friendly command-line tool that turns a folder of notes into a
searchable static site. This folder is a **sample** that ships with Markview so you
can try the app right away.

![How Lantern works](images/architecture.svg)

> [!NOTE]
> Lantern is a made-up project. Everything here exists to show how Markview renders
> GitHub-flavored Markdown.

## Features

| Feature | Description | Status |
|:--------|:------------|:------:|
| Fast builds | Rebuilds only the pages that changed | Stable |
| Full-text search | Ships a tiny search index with every site | Stable |
| Themes | Light and dark themes that follow the system | Beta |
| Plugins | Extend the build with small JavaScript modules | Preview |

## Quick start

```bash
brew install lantern
lantern new my-notes
cd my-notes && lantern serve
```

Then read the [Getting started guide](guides/getting-started.md) or jump straight to the
[configuration reference](guides/configuration.md#options).

## Roadmap

- [x] Incremental builds
- [x] Search index
- [ ] Offline mode for the generated site
- [ ] Plugin marketplace

## Project layout

```text
my-notes/
├── lantern.yml
├── notes/
│   ├── index.md
│   └── ideas.md
└── assets/
```

---

Lantern is released under the MIT License. See the [changelog](CHANGELOG.md) for what's new.
