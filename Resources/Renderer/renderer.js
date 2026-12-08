// Markview renderer.
//
// This script is part of the app bundle and is the only script that runs in the
// reader. It turns Markdown into HTML with marked, cleans that HTML with
// DOMPurify (no scripts, event handlers, frames, forms or styles survive), and
// the page's Content-Security-Policy refuses inline and foreign scripts as a
// second line of defence. Images and links are rewritten so nothing reaches the
// network: local images are served by the app, remote ones become a label.
(function () {
  'use strict';

  const content = document.getElementById('content');
  const state = { baseDir: '', rootDir: '', headings: [], activeId: null };

  function post(message) {
    try {
      window.webkit.messageHandlers.markview.postMessage(message);
    } catch (_) {
      /* not running inside Markview */
    }
  }

  hljs.configure({ ignoreUnescapedHTML: true });

  const PURIFY_CONFIG = {
    USE_PROFILES: { html: true },
    FORBID_TAGS: [
      'style', 'form', 'button', 'textarea', 'select', 'option', 'iframe', 'frame',
      'frameset', 'object', 'embed', 'link', 'meta', 'base', 'audio', 'video',
      'source', 'track', 'dialog', 'portal', 'template',
    ],
    FORBID_ATTR: ['style', 'srcset', 'action', 'formaction', 'autofocus', 'ping', 'target'],
    ALLOW_DATA_ATTR: false,
    RETURN_DOM_FRAGMENT: true,
  };

  const HAS_SCHEME = /^[a-z][a-z0-9+.-]*:/i;
  const ALERTS = {
    NOTE: 'Note',
    TIP: 'Tip',
    IMPORTANT: 'Important',
    WARNING: 'Warning',
    CAUTION: 'Caution',
  };

  // ---------------------------------------------------------------- helpers

  function splitFrontMatter(source) {
    const match = /^---[ \t]*\r?\n([\s\S]*?)\r?\n(?:---|\.\.\.)[ \t]*(?:\r?\n|$)/.exec(source);
    if (!match) return { frontMatter: null, body: source };
    return { frontMatter: match[1], body: source.slice(match[0].length) };
  }

  function directoryURL(path) {
    const url = new URL('file:///');
    url.pathname = path.endsWith('/') ? path : path + '/';
    return url;
  }

  // Resolves a relative image path the way GitHub does: against the file's
  // folder, or against the opened folder when it starts with "/".
  function localImageURL(src) {
    if (!src || HAS_SCHEME.test(src) || src.startsWith('//')) return null;
    try {
      const rooted = src.startsWith('/');
      const base = directoryURL(rooted ? (state.rootDir || '/') : state.baseDir);
      const resolved = new URL(rooted ? src.slice(1) : src, base);
      return 'markview://local' + resolved.pathname;
    } catch (_) {
      return null;
    }
  }

  function slugify(text) {
    return text
      .trim()
      .toLowerCase()
      .replace(/[^\p{L}\p{M}\p{N}\p{Pc} -]/gu, '')
      .replace(/ /g, '-');
  }

  function element(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text !== undefined) node.textContent = text;
    return node;
  }

  // ----------------------------------------------------------- transforms

  function fixInputs(root) {
    root.querySelectorAll('input').forEach((input) => {
      if ((input.getAttribute('type') || '').toLowerCase() !== 'checkbox') {
        input.remove();
        return;
      }
      input.disabled = true;
      input.classList.add('task-list-item-checkbox');
      const item = input.closest('li');
      if (item) {
        item.classList.add('task-list-item');
        const list = item.parentElement;
        if (list) list.classList.add('contains-task-list');
      }
    });
  }

  function fixImages(root) {
    root.querySelectorAll('img').forEach((img) => {
      const src = img.getAttribute('src') || '';
      if (src.startsWith('data:image/')) return;
      const local = localImageURL(src);
      if (local) {
        img.setAttribute('src', local);
        img.setAttribute('loading', 'lazy');
        img.addEventListener('error', () => {
          const missing = element('span', 'mv-remote-image', img.getAttribute('alt') || 'Image');
          missing.title = 'Image not found: ' + src;
          img.replaceWith(missing);
        }, { once: true });
        return;
      }
      // Remote (or unknown) images are never fetched.
      const label = element('span', 'mv-remote-image', img.getAttribute('alt') || 'Image');
      label.title = 'Remote image not loaded: ' + src;
      img.replaceWith(label);
    });
  }

  function fixLinks(root) {
    root.querySelectorAll('a[href]').forEach((link) => {
      const href = link.getAttribute('href');
      if (/^(https?|mailto|tel):/i.test(href)) link.title = link.title || href;
    });
  }

  function fixAlerts(root) {
    root.querySelectorAll('blockquote').forEach((quote) => {
      const first = quote.firstElementChild;
      if (!first || first.tagName !== 'P' || !first.firstChild) return;
      const textNode = first.firstChild;
      if (textNode.nodeType !== Node.TEXT_NODE) return;
      const match = /^\s*\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\][ \t]*\n?/i.exec(textNode.nodeValue);
      if (!match) return;
      const kind = match[1].toUpperCase();
      textNode.nodeValue = textNode.nodeValue.slice(match[0].length);
      if (first.firstChild && first.firstChild.tagName === 'BR') first.firstChild.remove();
      if (!first.textContent.trim() && !first.querySelector('img')) first.remove();
      const alert = element('div', 'markdown-alert markdown-alert-' + kind.toLowerCase());
      alert.appendChild(element('p', 'markdown-alert-title', ALERTS[kind]));
      while (quote.firstChild) alert.appendChild(quote.firstChild);
      quote.replaceWith(alert);
    });
  }

  function highlightCode(root) {
    root.querySelectorAll('pre > code').forEach((code) => {
      const match = /(?:^|\s)language-([\w+#.-]+)/.exec(code.className);
      const language = match ? match[1].toLowerCase() : null;
      if (language && hljs.getLanguage(language)) {
        try {
          hljs.highlightElement(code);
        } catch (_) {
          /* leave it plain */
        }
      }
      const pre = code.parentElement;
      pre.classList.add('mv-code');
      const copy = element('button', 'mv-copy', 'Copy');
      copy.type = 'button';
      copy.setAttribute('aria-label', 'Copy code');
      pre.appendChild(copy);
    });
  }

  function assignHeadingIds(root) {
    const used = new Map();
    const headings = [];
    root.querySelectorAll('h1, h2, h3, h4, h5, h6').forEach((heading) => {
      const title = heading.textContent.trim();
      if (!heading.id) {
        const base = slugify(title) || 'section';
        const count = used.get(base) || 0;
        used.set(base, count + 1);
        heading.id = count ? base + '-' + count : base;
      }
      headings.push({ id: heading.id, level: Number(heading.tagName[1]), title: title || 'Untitled' });
    });
    return headings;
  }

  function frontMatterBlock(text) {
    const details = element('details', 'mv-frontmatter');
    details.appendChild(element('summary', null, 'Front matter'));
    const pre = element('pre');
    const code = element('code', 'language-yaml', text);
    pre.appendChild(code);
    details.appendChild(pre);
    return details;
  }

  // -------------------------------------------------------------- render

  function render(payload) {
    state.baseDir = payload.baseDir || '';
    state.rootDir = payload.rootDir || '';
    const previousScroll = window.scrollY;

    const { frontMatter, body } = splitFrontMatter(String(payload.markdown || ''));
    const html = marked.parse(body, { gfm: true, breaks: false, async: false });
    const fragment = DOMPurify.sanitize(html, PURIFY_CONFIG);

    if (frontMatter !== null) fragment.prepend(frontMatterBlock(frontMatter));
    fixInputs(fragment);
    fixImages(fragment);
    fixLinks(fragment);
    fixAlerts(fragment);
    highlightCode(fragment);

    if (!fragment.textContent.trim() && !fragment.querySelector('img, hr, table')) {
      fragment.appendChild(element('p', 'mv-empty', 'This file is empty.'));
    }

    content.replaceChildren(fragment);
    state.headings = assignHeadingIds(content);
    state.activeId = null;
    post({ type: 'outline', items: state.headings });

    if (payload.anchor) {
      scrollToAnchor(payload.anchor);
    } else if (payload.preserveScroll) {
      window.scrollTo(0, previousScroll);
    } else {
      window.scrollTo(0, 0);
    }
    updateActiveHeading();
    return true;
  }

  function findAnchorTarget(anchor) {
    let id = anchor;
    try {
      id = decodeURIComponent(anchor);
    } catch (_) {
      /* keep as is */
    }
    return (
      document.getElementById(id) ||
      document.getElementById(id.toLowerCase()) ||
      document.getElementById(id.replace(/^user-content-/, '')) ||
      document.querySelector('[name="' + CSS.escape(id) + '"]')
    );
  }

  function scrollToAnchor(anchor) {
    const target = findAnchorTarget(anchor);
    if (!target) return false;
    target.scrollIntoView({ block: 'start' });
    return true;
  }

  // ------------------------------------------------------ active heading

  function updateActiveHeading() {
    let active = null;
    for (const heading of state.headings) {
      const node = document.getElementById(heading.id);
      if (!node) continue;
      if (node.getBoundingClientRect().top <= 96) active = heading.id;
      else break;
    }
    if (!active && state.headings.length) active = state.headings[0].id;
    if (active !== state.activeId) {
      state.activeId = active;
      post({ type: 'activeHeading', id: active });
    }
  }

  let scrollScheduled = false;
  window.addEventListener('scroll', () => {
    if (scrollScheduled) return;
    scrollScheduled = true;
    requestAnimationFrame(() => {
      scrollScheduled = false;
      updateActiveHeading();
    });
  }, { passive: true });

  // -------------------------------------------------------------- clicks

  document.addEventListener('click', (event) => {
    const copy = event.target.closest('.mv-copy');
    if (copy) {
      event.preventDefault();
      const code = copy.parentElement.querySelector('code');
      post({ type: 'copy', text: code ? code.textContent : '' });
      copy.textContent = 'Copied';
      setTimeout(() => { copy.textContent = 'Copy'; }, 1200);
      return;
    }

    const link = event.target.closest('a[href]');
    if (!link) return;
    event.preventDefault();
    const href = link.getAttribute('href').trim();
    if (!href) return;
    if (href.startsWith('#')) {
      scrollToAnchor(href.slice(1));
      return;
    }
    if (/^(https?|mailto|tel):/i.test(href)) {
      post({ type: 'external', url: href });
      return;
    }
    if (HAS_SCHEME.test(href) || href.startsWith('//')) return;
    post({ type: 'link', href: href });
  }, true);

  // Dragging a link or image out of the page is not useful here.
  document.addEventListener('dragstart', (event) => event.preventDefault());

  window.MarkviewRenderer = Object.freeze({ render, scrollToAnchor });
  post({ type: 'ready' });
})();
