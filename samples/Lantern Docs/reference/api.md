# Node API

Lantern can be used from code as well as from the terminal.

## Installation

```bash
npm install lantern-cli
```

## build(options)

Builds a site and resolves with statistics.

```javascript
import { build } from 'lantern-cli';

const stats = await build({ root: './my-notes', out: './site' });
console.log(`${stats.pages} pages in ${stats.duration} ms`);
```

### Options

- `root` — the folder that holds `lantern.yml`.
- `out` — where to write the site.
- `watch` — keep running and rebuild on change.

### Returns

A `BuildStats` object:

```json
{
  "pages": 42,
  "duration": 318,
  "warnings": []
}
```

## search(query, options)

Searches a built site's index.

```python
# The index is plain JSON, so other languages can read it too.
import json

with open("site/search-index.json") as f:
    index = json.load(f)
print(len(index["documents"]), "documents")
```

## Errors

| Name | When |
|------|------|
| `ConfigError` | `lantern.yml` is invalid |
| `PluginError` | A plugin threw while building |
