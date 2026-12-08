<div align="center">

<img src="docs/icon.png" width="128" alt="Markview icon">

# Markview

**Read a folder of Markdown like a website, right on your Mac.**<br>
Open a folder, see every Markdown file in it as a tree, and read them rendered the way GitHub renders them.

[![Latest release](https://img.shields.io/github/v/release/m7amdelbana/markview?color=5B5BD6&label=release)](https://github.com/m7amdelbana/markview/releases/latest)
[![Build](https://github.com/m7amdelbana/markview/actions/workflows/build.yml/badge.svg)](https://github.com/m7amdelbana/markview/actions/workflows/build.yml)
[![macOS 14+](https://img.shields.io/badge/macOS-14%2B-131316?logo=apple&logoColor=white)](#install)
[![Swift 5.9](https://img.shields.io/badge/Swift-5.9-F05138?logo=swift&logoColor=white)](Package.swift)
[![Offline](https://img.shields.io/badge/network-none-1FA855)](#security)
[![License: MIT](https://img.shields.io/badge/license-MIT-131316)](LICENSE)

[Download](https://github.com/m7amdelbana/markview/releases/latest) · [Quick start](#quick-start) · [Features](#features) · [Shortcuts](#keyboard-shortcuts) · [FAQ](#faq) · [Build from source](#build-from-source) · [Contributing](#contributing)

</div>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshot-dark.png">
  <img src="docs/screenshot-light.png" alt="Markview showing a docs folder as a tree, a rendered README with a table and a note, and an outline of its headings">
</picture>

<p align="center"><sub>The screenshot follows your GitHub theme. Both looks: <a href="docs/screenshot-light.png">light</a> · <a href="docs/screenshot-dark.png">dark</a>.</sub></p>

## Why Markview

Markdown is everywhere: READMEs, `docs/` folders, notes, specs, changelogs. Reading it nicely usually
means opening a code editor and previewing one file at a time beside its source, or pushing to GitHub
first. Finder's Quick Look only shows the raw text.

Markview is just a reader. Point it at a folder and you get the whole set, rendered and linked
together, in a small native app that never goes online.

| | Markview | An editor's preview | GitHub |
|---|:---:|:---:|:---:|
| Whole folder as a browsable tree | ✅ | Mixed in with code | ✅ |
| Links between files open in place | ✅ | Varies | ✅ |
| Works on files you haven't pushed | ✅ | ✅ | ❌ |
| Refreshes as you save | ✅ | ✅ | ❌ |
| Works offline, sends nothing anywhere | ✅ | ✅ | ❌ |
| No editor or project to open first | ✅ | ❌ | ✅ |

## Quick start

1. **Download** `Markview-<version>.zip` from the [latest release](https://github.com/m7amdelbana/markview/releases/latest),
   unzip it and drag **Markview.app** into Applications.
2. **Open it once with right-click › Open** (see [Install](#install) for why).
3. **Press ⌘O and choose a folder.** Pick a file in the sidebar and read.

> [!TIP]
> No folder of docs at hand? Clone this repo and open [`samples/Lantern Docs`](samples/Lantern%20Docs),
> a small made-up project that shows off tables, alerts, code, images and links between files.

## Features

### Browse

- **The whole folder as a tree.** Every `.md`, `.markdown` and `.mdx` file in the folder and its
  subfolders, with each folder's README first.
- **Only what you want to read.** Hidden folders such as `.git` and dependency or build folders
  (`node_modules`, `build`, `dist`, `Pods`, `DerivedData`, `__pycache__`, `venv`) are skipped, and so
  are folders with no Markdown in them.
- **Filter as you type.** Narrow the sidebar by file name, or tick **Contents** to match the text
  inside the files too.
- **Pick up where you left off.** Recent folders are one click away, and the last folder and file
  reopen at launch.

### Read

- **GitHub-flavored Markdown.** Headings, tables, task lists, block quotes, images, inline HTML
  (sanitized) and YAML front matter (shown folded).
- **GitHub alerts.** `> [!NOTE]`, `> [!TIP]`, `> [!IMPORTANT]`, `> [!WARNING]` and `> [!CAUTION]`
  look like they do on GitHub.
- **Code that reads well.** Syntax highlighting for about 55 languages, and a Copy button on every block.
- **Your images.** Relative paths load from the file's folder, and paths starting with `/` load from
  the opened folder, as on GitHub.
- **Light and dark.** Follows the system, or choose one in View › Appearance.

### Move around

- **Links that work.** A link to another Markdown file opens it in Markview (`#anchors` included), a
  link to a heading scrolls to it, and web links open in your browser.
- **Back and Forward** retrace your trail between files.
- **Outline.** The file's headings in a side panel, with the section you're reading highlighted.
- **Find in page** with ⌘F, and zoom for long reading sessions.

### Stay in sync

- **Live reload.** Save a file in any editor and the page refreshes, keeping your scroll position.
- **A living tree.** New, renamed and deleted files show up in the sidebar by themselves.
- **One click to the source.** Open in Default Editor, Reveal in Finder and Copy Path, from the
  toolbar or a file's right-click menu.

### Open folders your way

- ⌘O or **File › Open Folder…**
- Drop a folder or a Markdown file on the window or the Dock icon.
- In Finder, right-click a folder or a Markdown file › **Open With › Markview**.
- From the terminal: `open -a Markview ~/path/to/docs`

## Install

1. Download `Markview-<version>.zip` from the [latest release](https://github.com/m7amdelbana/markview/releases/latest).
2. Unzip it and move **Markview.app** to your Applications folder.
3. The first time, **right-click Markview.app › Open** and confirm. On recent macOS versions you may
   need **System Settings › Privacy & Security › Open Anyway** instead.

Markview is signed ad hoc, not notarized by Apple (that needs a paid developer account), which is why
macOS asks once. If you prefer, [build it yourself](#build-from-source) from the source in this repo.

**Requires** macOS 14 Sonoma or later, on Apple silicon or Intel.

## Keyboard shortcuts

| Shortcut | Action |
|---|---|
| **Files** | |
| ⌘O | Open a folder |
| ⌘R | Reload the folder and the file |
| ⌘E | Open the file in its default editor |
| ⇧⌘R | Reveal in Finder |
| ⌥⌘C | Copy the file's path |
| **Moving around** | |
| ↑ ↓ ← → | Move through the sidebar, collapse and expand folders |
| ⌘[ / ⌘] | Back / Forward |
| ⌘F | Find in page |
| ⌘G / ⇧⌘G | Next / previous match |
| **View** | |
| ⌃⌘S | Show or hide the sidebar |
| ⌥⌘0 | Show or hide the outline |
| ⌘= / ⌘- / ⌘0 | Zoom in / out / actual size |

## FAQ

<details>
<summary><b>Can I edit files in Markview?</b></summary>

No, it's a reader on purpose. Press ⌘E to open the file in your editor; Markview refreshes the moment
you save.
</details>

<details>
<summary><b>Does it send anything over the internet?</b></summary>

No. The renderer is bundled inside the app, there are no analytics or update checks, and remote
images in a document are shown as a label instead of being downloaded. See [Security](#security).
</details>

<details>
<summary><b>Is it safe to open Markdown I didn't write?</b></summary>

Yes. Markdown can contain raw HTML, so every file is treated as untrusted: scripts, event handlers,
frames and forms are removed before the page is shown, and a strict Content-Security-Policy blocks
anything that slips through. Details in [Security](#security).
</details>

<details>
<summary><b>Why does macOS warn me the first time?</b></summary>

Because the app isn't notarized by Apple, which needs a paid developer account. Right-click › Open
once and macOS remembers your choice. You can also build it from source.
</details>

<details>
<summary><b>Does it render Mermaid diagrams or math?</b></summary>

Not yet; those blocks show as code. Ideas and pull requests are welcome.
</details>

<details>
<summary><b>Why doesn't a folder show up in the tree?</b></summary>

Hidden folders, dependency and build folders, and folders with no Markdown files inside them are
left out to keep the tree short.
</details>

## Build from source

You need macOS 14 or later and the Swift 5.9+ toolchain (Xcode 15+ or the Command Line Tools).
There's no Xcode project: it's a Swift package.

```bash
git clone https://github.com/m7amdelbana/markview.git
cd markview

# Run it straight from the checkout
swift run

# Or build Markview.app (universal, ad-hoc signed) and a zip for releases
scripts/build-app.sh
open build/Markview.app
```

`scripts/build-app.sh` reads a few environment variables:

| Variable | Default | Meaning |
|---|---|---|
| `VERSION` | `1.0.0` | Version written into the app and the zip's name |
| `CONFIGURATION` | `release` | `release` or `debug` |
| `ARCHS` | `"arm64 x86_64"` | Architectures to build |
| `OUT` | `build` | Output folder |

### Project layout

```text
Sources/Markview/
  MarkviewApp.swift       app entry, menus and shortcuts
  AppModel.swift          open folder, selection, history, recent folders
  FileScanner.swift       finds the Markdown files and builds the tree
  FolderWatcher.swift     FSEvents: live reload and tree updates
  SidebarView.swift       the tree, filter and file menu
  ContentView.swift       window layout, toolbar, outline and find bar
  ReaderController.swift  the WKWebView and the markview:// scheme
Resources/Renderer/       the bundled page: renderer, styles, vendor libraries
Support/Info.plist        bundle info and the folder / Markdown "Open With" types
scripts/                  build-app.sh, make-icon.swift
samples/Lantern Docs/     a made-up docs folder to try the app on
```

## How it works

- A SwiftUI app (`NavigationSplitView`, an inspector, SF Symbols) built with Swift Package Manager.
- The reader is a `WKWebView` that loads a bundled page from a private `markview://` scheme. Markdown
  becomes HTML with [marked](https://github.com/markedjs/marked), is cleaned by
  [DOMPurify](https://github.com/cure53/DOMPurify), highlighted by [highlight.js](https://highlightjs.org)
  and styled with [github-markdown-css](https://github.com/sindresorhus/github-markdown-css).
- The folder is watched with FSEvents, so changes on disk reach the tree and the page on their own.

## Security

Markdown files can contain raw HTML, so Markview treats every file as untrusted:

- **Sanitized.** The rendered HTML goes through DOMPurify before it's shown: `<script>`, event
  handlers (`onclick`, `onerror`, …), `javascript:` links, `<iframe>`, `<object>`, `<embed>`, forms,
  `<style>` and `style` attributes are removed.
- **Locked down.** A strict Content-Security-Policy lets only Markview's own bundled scripts run, so
  even something that slipped past the sanitizer wouldn't execute. Frames, plugins, forms and network
  connections are blocked.
- **Offline.** Nothing is fetched from the network, and local files are served to the page only if
  they're images.
- **No surprise navigation.** Links never navigate the reader itself; the app handles them (Markdown
  files open in Markview, web links in your browser).
- **Not sandboxed.** Like any editor, Markview can read any folder you open.

Found a security problem? Please email it to [m7amdelbana@gmail.com](mailto:m7amdelbana@gmail.com)
rather than opening a public issue.

## Contributing

Issues and pull requests are welcome.

- **Found a bug?** [Open an issue](https://github.com/m7amdelbana/markview/issues/new) with your macOS
  version and, if you can, a small Markdown file that shows it.
- **Sending a change?** Keep it focused, run `scripts/build-app.sh`, and try it on
  `samples/Lantern Docs` in both light and dark before opening the pull request. CI builds every push
  and pull request on macOS.
- **Ground rules:** Markview stays a reader (no editing), stays offline (no network calls, analytics
  or remote assets), and treats every file as untrusted. A new bundled library brings its license
  into [`Resources/Renderer/licenses`](Resources/Renderer/licenses).

## Credits

Markview bundles these open-source projects; their licenses are in
[`Resources/Renderer/licenses`](Resources/Renderer/licenses).

| Project | Used for | License |
|---|---|---|
| [marked](https://github.com/markedjs/marked) | Markdown to HTML | MIT |
| [DOMPurify](https://github.com/cure53/DOMPurify) | Sanitizing the HTML | Apache-2.0 or MPL-2.0 |
| [highlight.js](https://github.com/highlightjs/highlight.js) | Syntax highlighting | BSD-3-Clause |
| [github-markdown-css](https://github.com/sindresorhus/github-markdown-css) | GitHub's look | MIT |

## Author

<div align="center">

**Mohamed Elbana**<br>
Software Engineer

[![Email](https://img.shields.io/badge/Email-m7amdelbana%40gmail.com-131316?logo=gmail&logoColor=white)](mailto:m7amdelbana@gmail.com)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-m7amdelbana-0A66C2?logo=data:image/svg%2Bxml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCI%2BPHBhdGggZmlsbD0iI2ZmZiIgZD0iTTMuNiA4LjZoMy43VjIwLjRIMy42ek01LjQ1IDIuNmEyLjE1IDIuMTUgMCAxIDEgMCA0LjMgMi4xNSAyLjE1IDAgMCAxIDAtNC4zek05LjYgOC42aDMuNTV2MS42MmguMDVjLjUtLjk0IDEuNy0xLjkzIDMuNS0xLjkzIDMuNzUgMCA0LjQ0IDIuNDcgNC40NCA1LjY4djYuNDNoLTMuN3YtNS43YzAtMS4zNi0uMDMtMy4xMS0xLjktMy4xMS0xLjkgMC0yLjE5IDEuNDgtMi4xOSAzLjAxdjUuOEg5LjZ6Ii8%2BPC9zdmc%2BCg%3D%3D)](https://www.linkedin.com/in/m7amdelbana/)
[![GitHub](https://img.shields.io/badge/GitHub-m7amdelbana-181717?logo=github&logoColor=white)](https://github.com/m7amdelbana)
[![Phone](https://img.shields.io/badge/Phone-%2B20%20114%20933%206618-1FA855?logo=data:image/svg%2Bxml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCI%2BPHBhdGggZmlsbD0iI2ZmZiIgZmlsbC1ydWxlPSJldmVub2RkIiBkPSJNOC41IDEuNWg3YTIuNSAyLjUgMCAwIDEgMi41IDIuNXYxNmEyLjUgMi41IDAgMCAxLTIuNSAyLjVoLTdBMi41IDIuNSAwIDAgMSA2IDIwVjRhMi41IDIuNSAwIDAgMSAyLjUtMi41ek04IDQuNXYxM2g4di0xM3pNMTAuNSAxOS4yaDN2MS40aC0zeiIvPjwvc3ZnPgo%3D)](tel:+201149336618)

If Markview makes your docs nicer to read, a ⭐ helps others find it.

</div>

## License

[MIT](LICENSE) © 2026 Mohamed Elbana: use it, change it and share it, even commercially, as long as
the copyright notice stays. The bundled libraries keep their own licenses (see [Credits](#credits)).
