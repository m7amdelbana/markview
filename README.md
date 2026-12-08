<p align="center">
  <img src="docs/icon.png" width="128" alt="Markview icon">
</p>

<h1 align="center">Markview</h1>

<p align="center">
  A native macOS app for reading Markdown. Open a folder, see every Markdown file in it, and browse them in a clean, GitHub-style reader.
</p>

![Markview in light mode](docs/screenshot-light.png)

![Markview in dark mode](docs/screenshot-dark.png)

## Why

Markdown files are everywhere (READMEs, docs folders, notes) but previewing them usually means
opening an editor or pushing to GitHub. Markview is a small, fast reader: choose a folder and it
shows all of its `.md` files as a tree, rendered the way GitHub renders them.

## Features

- **Folder browser.** Every `.md`, `.markdown` and `.mdx` file under the folder, as a collapsible tree.
  README files come first in each folder. Dependency and build folders (`node_modules`, `build`,
  `dist`, `Pods`, `DerivedData`, …) and hidden folders such as `.git` are skipped.
- **Filter.** Narrow the sidebar by file name, or tick **Contents** to match the text inside files too.
- **GitHub-flavored Markdown.** Headings, tables, task lists, fenced code with syntax highlighting
  (about 55 languages), block quotes, GitHub alerts (`> [!NOTE]`, `> [!TIP]`, …), images, inline
  HTML (sanitized) and YAML front matter (shown folded).
- **Local images.** Relative paths resolve against the file's folder; paths starting with `/` resolve
  against the opened folder, like on GitHub.
- **Links that work.** A link to another Markdown file opens it in Markview (with `#anchors`), a link
  to a heading scrolls to it, and web links open in your browser. Back and Forward follow your trail.
- **Outline.** The current file's headings in an inspector; the section you're reading is highlighted.
- **Live reload.** Edit a file in any editor and the reader refreshes, keeping your scroll position.
  New, renamed and deleted files show up in the sidebar by themselves.
- **Find in page**, zoom, Reveal in Finder, Open in Default Editor and Copy Path.
- **Light and dark** following the system, or chosen in View › Appearance.
- **Recent folders**, and the last folder and file are reopened at launch.
- **Drop a folder** (or a Markdown file) on the window or the Dock icon to open it.
- **Offline.** No network access: the renderer is bundled with the app, and remote images are shown as
  a label instead of being downloaded.

## Install

1. Download `Markview-<version>.zip` from the [latest release](https://github.com/m7amdelbana/markview/releases/latest).
2. Unzip it and move **Markview.app** to your Applications folder.
3. The app is ad-hoc signed, not notarized, so the first time **right-click Markview.app › Open** and
   confirm. (On recent macOS versions you may need System Settings › Privacy & Security › **Open Anyway**.)

Requires macOS 14 Sonoma or later, on Apple silicon or Intel.

## Keyboard shortcuts

| Shortcut | Action |
|---|---|
| ⌘O | Open a folder |
| ↑ / ↓, ← / → | Move through the sidebar, collapse and expand folders |
| ⌘F | Find in page |
| ⌘G / ⇧⌘G | Next / previous match |
| ⌘[ / ⌘] | Back / forward |
| ⌘R | Reload the folder and the file |
| ⌥⌘0 | Show or hide the outline |
| ⌃⌘S | Show or hide the sidebar |
| ⌘= / ⌘- / ⌘0 | Zoom in / out / actual size |
| ⌘E | Open the file in its default editor |
| ⇧⌘R | Reveal in Finder |
| ⌥⌘C | Copy the file's path |

## Build from source

You need the Swift 5.9+ toolchain (Xcode 15+ or the Command Line Tools) on macOS 14 or later.

```bash
git clone https://github.com/m7amdelbana/markview.git
cd markview

# Run it straight from the checkout
swift run

# Or build Markview.app (universal, ad-hoc signed) and a zip for releases
scripts/build-app.sh
open build/Markview.app
```

`scripts/build-app.sh` takes a few environment variables: `VERSION` (default `1.0.0`),
`CONFIGURATION` (`release` or `debug`), `ARCHS` (default `"arm64 x86_64"`) and `OUT` (default `build`).
The icon is drawn by `scripts/make-icon.swift`.

You can also open a folder from the terminal:

```bash
open -a Markview ~/path/to/docs
```

Try it on the sample folder in [`samples/Lantern Docs`](samples/Lantern%20Docs).

## How it works

- SwiftUI app (`NavigationSplitView`, inspector, SF Symbols) built with Swift Package Manager; no Xcode project.
- The reader is a `WKWebView` that loads a bundled page from a private `markview://` scheme. Markdown is
  turned into HTML by [marked](https://github.com/markedjs/marked), cleaned by
  [DOMPurify](https://github.com/cure53/DOMPurify), highlighted by [highlight.js](https://highlightjs.org)
  and styled with [github-markdown-css](https://github.com/sindresorhus/github-markdown-css).
- The folder is watched with FSEvents.

## Security

Markdown files can contain raw HTML, so Markview treats every file as untrusted:

- The rendered HTML is sanitized with DOMPurify before it is shown: `<script>`, event handlers
  (`onclick`, `onerror`, …), `javascript:` links, `<iframe>`, `<object>`, `<embed>`, forms, `<style>`
  and `style` attributes are removed.
- The page has a strict Content-Security-Policy: only Markview's own bundled scripts may run, so even
  if something slipped past the sanitizer, inline scripts would not execute. Frames, plugins, forms and
  network connections are blocked.
- The only JavaScript that runs is Markview's own renderer, which is part of the app bundle.
- Nothing is fetched from the network. Local files are served to the page only if they are images.
- Links never navigate the reader; they're handled by the app (Markdown files open in Markview,
  web links in your browser).
- The app is not sandboxed, so it can read any folder you open, like any editor.

## Credits

Markview bundles these open-source projects, whose licenses are in
[`Resources/Renderer/licenses`](Resources/Renderer/licenses):

- [marked](https://github.com/markedjs/marked) (MIT)
- [DOMPurify](https://github.com/cure53/DOMPurify) (Apache-2.0 or MPL-2.0)
- [highlight.js](https://github.com/highlightjs/highlight.js) (BSD-3-Clause)
- [github-markdown-css](https://github.com/sindresorhus/github-markdown-css) (MIT)

## Author

**Mohamed Elbana**, Software Engineer
[m7amdelbana@gmail.com](mailto:m7amdelbana@gmail.com) · [LinkedIn](https://www.linkedin.com/in/m7amdelbana/)

## License

[MIT](LICENSE) © 2026 Mohamed Elbana
