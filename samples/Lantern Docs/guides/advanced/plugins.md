# Plugins

A plugin is a JavaScript module that exports hooks. Lantern calls them while it builds.

## Writing a plugin

```javascript
// plugins/reading-time.js
export default function readingTime() {
  return {
    name: 'reading-time',
    transformPage(page) {
      const words = page.text.split(/\s+/).length;
      page.meta.readingTime = Math.max(1, Math.round(words / 220));
      return page;
    },
  };
}
```

## Typed plugins

```typescript
import type { Plugin, Page } from 'lantern-cli';

export const wordCount: Plugin = {
  name: 'word-count',
  transformPage(page: Page): Page {
    page.meta.words = page.text.split(/\s+/).length;
    return page;
  },
};
```

## Hooks

1. `configResolved(config)` runs once, after `lantern.yml` is read.
2. `transformPage(page)` runs for every note.
3. `buildFinished(stats)` runs once at the end.

> [!CAUTION]
> Plugins run with the same permissions as Lantern itself. Only install plugins you trust.

Back to [Getting started](../getting-started.md).
