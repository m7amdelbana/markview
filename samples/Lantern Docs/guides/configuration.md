---
title: Configuration
order: 2
---

# Configuration

Lantern reads `lantern.yml` from the root of your site.

## Options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `title` | string | `"Notes"` | Shown in the header and the browser tab |
| `baseUrl` | string | `/` | Path the site is served from |
| `theme` | `light` \| `dark` \| `auto` | `auto` | Colour theme of the generated site |
| `search` | boolean | `true` | Build a full-text search index |
| `exclude` | list | `[]` | Glob patterns to skip |

## A complete example

```yaml
title: Team Handbook
baseUrl: /handbook/
theme: auto
search: true
exclude:
  - drafts/**
  - "*.tmp.md"
plugins:
  - ./plugins/reading-time.js
```

## Environment variables

| Variable | Effect |
|----------|--------|
| `LANTERN_OUT` | Overrides the output folder |
| `LANTERN_NO_COLOR` | Disables coloured terminal output |

> [!WARNING]
> Environment variables win over `lantern.yml`. Unset them when a build behaves unexpectedly.

> [!IMPORTANT]
> Paths in `exclude` are relative to the site root, not to the configuration file.
