#!/usr/bin/env python3
"""Generate the TabMaster 2000 static website and documentation into build/site/."""

from __future__ import annotations

import html
import re
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SITE_SRC = ROOT / "site"
DOCS_SRC = ROOT / "docs"
ASSETS_SRC = ROOT / "assets"
OUT = ROOT / "build" / "site"

DOC_PAGES = [
    {
        "slug": "workflow",
        "source": DOCS_SRC / "workflow.md",
        "title": "Practice Workflow & Split Layout",
        "description": "Configure the 540x900 1/3-split studio layout, inward Library drawer, hideable Bookmarks panel, and progressive-speed breath loop.",
    },
    {
        "slug": "shortcuts",
        "source": DOCS_SRC / "shortcuts.md",
        "title": "Keyboard Shortcuts",
        "description": "Complete keyboard reference for global Vim navigation, curated mpv seeking/speed controls, and bookmark breath looping.",
    },
    {
        "slug": "storage",
        "source": DOCS_SRC / "storage.md",
        "title": "Storage & POSIX XDG Layout",
        "description": "Understand XDG config and cache paths, environment variable overrides, dotfiles git tracking, and library.json schema.",
    },
]


def slugify(text: str) -> str:
    clean = re.sub(r"`([^`]+)`", r"\1", text)
    clean = re.sub(r"[^a-zA-Z0-9\s-]", "", clean).strip().lower()
    return re.sub(r"[\s-]+", "-", clean) or "section"


def rewrite_href(href: str) -> str:
    if href.startswith(("http://", "https://", "#")):
        return href
    if href == "../examples/library.json":
        return "https://github.com/WilsonNet/tabmaster-2000/blob/main/examples/library.json"
    if href.endswith(".md"):
        return href[:-3] + ".html"
    return href


def render_inline(text: str, is_key_cell: bool = False) -> str:
    tokens: list[str] = []

    def stash_code(match: re.Match[str]) -> str:
        inner = html.escape(match.group(1))
        idx = len(tokens)
        tag = f"<kbd>{inner}</kbd>" if is_key_cell else f"<code>{inner}</code>"
        tokens.append(tag)
        return f"\x00CODE{idx}\x00"

    def stash_link(match: re.Match[str]) -> str:
        label = render_inline(match.group(1), is_key_cell=False)
        href = html.escape(rewrite_href(match.group(2)), quote=True)
        idx = len(tokens)
        tokens.append(f'<a href="{href}">{label}</a>')
        return f"\x00LINK{idx}\x00"

    text = re.sub(r"`([^`]+)`", stash_code, text)
    text = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", stash_link, text)
    escaped = html.escape(text)
    escaped = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", escaped)
    escaped = re.sub(r"\*([^*]+)\*", r"<em>\1</em>", escaped)

    for idx in range(len(tokens) - 1, -1, -1):
        val = tokens[idx]
        escaped = escaped.replace(f"\x00CODE{idx}\x00", val)
        escaped = escaped.replace(f"\x00LINK{idx}\x00", val)
    return escaped


def split_table_row(line: str) -> list[str]:
    stripped = line.strip()
    if stripped.startswith("|"):
        stripped = stripped[1:]
    if stripped.endswith("|"):
        stripped = stripped[:-1]
    return [cell.strip() for cell in stripped.split("|")]


def markdown_to_html(md_text: str) -> tuple[str, list[tuple[str, str]]]:
    lines = md_text.splitlines()
    out: list[str] = []
    toc: list[tuple[str, str]] = []
    i = 0
    n = len(lines)
    code_counter = 0

    while i < n:
        line = lines[i]
        stripped = line.strip()

        if not stripped:
            i += 1
            continue

        if stripped == "---":
            out.append("<hr />")
            i += 1
            continue

        # Fenced code block
        if stripped.startswith("```"):
            lang = stripped[3:].strip() or "text"
            code_lines: list[str] = []
            i += 1
            while i < n and not lines[i].strip().startswith("```"):
                code_lines.append(lines[i])
                i += 1
            i += 1
            code_counter += 1
            cid = f"doc-code-{code_counter}"
            code_html = html.escape("\n".join(code_lines))
            out.append(
                f'<div class="code-block">'
                f'<div class="code-block-bar"><span>{html.escape(lang)}</span>'
                f'<button class="copy-btn" type="button" data-copy-target="{cid}">'
                f'<span class="copy-label">Copy</span></button></div>'
                f'<pre><code id="{cid}">{code_html}</code></pre></div>'
            )
            continue

        # Headings
        hm = re.match(r"^(#{1,3})\s+(.*)$", line)
        if hm:
            level = len(hm.group(1))
            raw_title = hm.group(2).strip()
            hid = slugify(raw_title)
            if level == 2:
                toc.append((hid, re.sub(r"`([^`]+)`", r"\1", raw_title)))
            out.append(f'<h{level} id="{hid}">{render_inline(raw_title)}</h{level}>')
            i += 1
            continue

        # Standalone image ![alt](src)
        im = re.match(r"^!\[([^\]]*)\]\(([^)]+)\)\s*$", stripped)
        if im:
            alt = html.escape(im.group(1), quote=True)
            src = im.group(2).strip()
            if src.startswith("media/"):
                src = "../" + src
            out.append(
                f'<figure class="doc-figure">'
                f'<img src="{html.escape(src, quote=True)}" alt="{alt}" loading="lazy" />'
                f"<figcaption>{alt}</figcaption>"
                f"</figure>"
            )
            i += 1
            continue

        # Table
        if stripped.startswith("|") and i + 1 < n and re.match(r"^\|[\s|:-]+\|$", lines[i + 1].strip()):
            headers = split_table_row(line)
            is_key_col0 = len(headers) > 0 and headers[0].lower() in ("key", "keys", "shortcut")
            i += 2
            rows: list[list[str]] = []
            while i < n and lines[i].strip().startswith("|"):
                rows.append(split_table_row(lines[i]))
                i += 1
            thead = "".join(f"<th>{render_inline(h)}</th>" for h in headers)
            tbody_rows = []
            for row in rows:
                cells = "".join(
                    f"<td>{render_inline(cell, is_key_cell=(idx == 0 and is_key_col0))}</td>"
                    for idx, cell in enumerate(row)
                )
                tbody_rows.append(f"<tr>{cells}</tr>")
            out.append(
                f'<div class="table-wrap"><table>'
                f"<thead><tr>{thead}</tr></thead>"
                f"<tbody>{''.join(tbody_rows)}</tbody>"
                f"</table></div>"
            )
            continue

        # Ordered or unordered list (supports nested sub-bullets)
        if re.match(r"^(\s*)([-*]|\d+\.)\s+", line):
            is_ol = bool(re.match(r"^\s*\d+\.\s+", line))
            tag = "ol" if is_ol else "ul"
            items: list[tuple[str, list[str]]] = []
            while i < n:
                cur = lines[i]
                if not cur.strip():
                    if i + 1 < n and re.match(r"^(\s*)([-*]|\d+\.)\s+", lines[i + 1]):
                        i += 1
                        continue
                    break
                top_m = re.match(r"^(\s*)([-*]|\d+\.)\s+(.*)$", cur)
                if top_m:
                    indent = len(top_m.group(1))
                    if indent >= 2 and items:
                        items[-1][1].append(render_inline(top_m.group(3)))
                    else:
                        items.append((render_inline(top_m.group(3)), []))
                    i += 1
                elif cur.startswith("   ") and items:
                    items[-1] = (items[-1][0] + " " + render_inline(cur.strip()), items[-1][1])
                    i += 1
                else:
                    break
            li_parts: list[str] = []
            for main_txt, sub_list in items:
                if sub_list:
                    sub_html = "<ul>" + "".join(f"<li>{s}</li>" for s in sub_list) + "</ul>"
                    li_parts.append(f"<li>{main_txt}{sub_html}</li>")
                else:
                    li_parts.append(f"<li>{main_txt}</li>")
            out.append(f"<{tag}>{''.join(li_parts)}</{tag}>")
            continue

        # Paragraph
        para_lines = [stripped]
        i += 1
        while i < n:
            nxt = lines[i].strip()
            if (
                not nxt
                or nxt == "---"
                or nxt.startswith(("```", "#", "|", "!["))
                or re.match(r"^([-*]|\d+\.)\s+", nxt)
            ):
                break
            para_lines.append(nxt)
            i += 1
        out.append(f"<p>{render_inline(' '.join(para_lines))}</p>")

    return "\n".join(out), toc


def render_doc_page(page_idx: int) -> str:
    info = DOC_PAGES[page_idx]
    md_text = info["source"].read_text(encoding="utf-8")
    article_html, toc = markdown_to_html(md_text)

    nav_links = []
    for p in DOC_PAGES:
        cls = "is-current" if p["slug"] == info["slug"] else ""
        nav_links.append(
            f'<li><a class="{cls}" href="{p["slug"]}.html">{html.escape(p["title"])}</a></li>'
        )

    toc_links = [
        f'<li><a href="#{html.escape(hid, quote=True)}">{html.escape(label)}</a></li>'
        for hid, label in toc
    ]

    prev_html = '<div></div>'
    if page_idx > 0:
        prev_p = DOC_PAGES[page_idx - 1]
        prev_html = (
            f'<a class="pager-link" href="{prev_p["slug"]}.html">'
            f'<span class="pager-dir">Previous</span>'
            f'<span class="pager-title">&larr; {html.escape(prev_p["title"])}</span></a>'
        )

    next_html = '<div></div>'
    if page_idx + 1 < len(DOC_PAGES):
        next_p = DOC_PAGES[page_idx + 1]
        next_html = (
            f'<a class="pager-link pager-next" href="{next_p["slug"]}.html">'
            f'<span class="pager-dir">Next</span>'
            f'<span class="pager-title">{html.escape(next_p["title"])} &rarr;</span></a>'
        )

    active_docs = "is-active" if info["slug"] != "shortcuts" else ""
    active_keys = "is-active" if info["slug"] == "shortcuts" else ""

    return f"""<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>{html.escape(info["title"])} — TabMaster 2000 Docs</title>
  <meta name="description" content="{html.escape(info["description"], quote=True)}" />
  <link rel="icon" type="image/png" href="../assets/logo.png" />
  <link rel="stylesheet" href="../styles.css" />
</head>
<body>
  <header class="masthead">
    <div class="masthead-inner">
      <a class="brand" href="../index.html">
        <img src="../assets/logo.svg" alt="TabMaster 2000 logo" width="28" height="28" />
        <span>TabMaster 2000</span>
      </a>
      <nav class="nav-links" aria-label="Primary">
        <a class="nav-link" href="../index.html#captures">Captures</a>
        <a class="nav-link" href="../index.html#loop-engine">Loop Engine</a>
        <a class="nav-link" href="../index.html#storage">Storage</a>
        <a class="nav-link {active_docs}" href="workflow.html">Docs</a>
        <a class="nav-link {active_keys}" href="shortcuts.html">Shortcuts</a>
      </nav>
      <div class="masthead-actions">
        <a class="btn btn-surface btn-sm" href="https://github.com/WilsonNet/tabmaster-2000">GitHub</a>
        <a class="btn btn-primary btn-sm" href="../index.html#install">Build &amp; Run</a>
      </div>
    </div>
  </header>

  <main class="docs-shell">
    <aside class="docs-sidebar" aria-label="Documentation Navigation">
      <p class="docs-nav-title">GUIDES</p>
      <ul class="docs-nav-list">
        {''.join(nav_links)}
      </ul>
      <p class="docs-nav-title">ON THIS PAGE</p>
      <ul class="docs-nav-list docs-toc-list">
        {''.join(toc_links)}
      </ul>
    </aside>

    <article class="docs-article">
      {article_html}
      <nav class="doc-pager" aria-label="Document pagination">
        {prev_html}
        {next_html}
      </nav>
    </article>
  </main>

  <footer class="site-footer">
    <div class="container footer-inner">
      <span>TabMaster 2000 Documentation — Built from single-source Markdown in <code>docs/</code>.</span>
      <div class="footer-links">
        <a href="../index.html">Overview</a>
        <a href="workflow.html">Workflow</a>
        <a href="shortcuts.html">Shortcuts</a>
        <a href="storage.html">Storage</a>
      </div>
    </div>
  </footer>

  <script src="../app.js"></script>
</body>
</html>
"""


def build() -> None:
    if OUT.exists():
        shutil.rmtree(OUT)
    (OUT / "docs").mkdir(parents=True, exist_ok=True)

    # Landing page & static core assets
    shutil.copy2(SITE_SRC / "templates" / "index.html", OUT / "index.html")
    shutil.copy2(SITE_SRC / "styles.css", OUT / "styles.css")
    shutil.copy2(SITE_SRC / "app.js", OUT / "app.js")
    shutil.copytree(SITE_SRC / "fonts", OUT / "fonts")
    shutil.copytree(ASSETS_SRC, OUT / "assets")
    shutil.copytree(DOCS_SRC / "media", OUT / "media")

    # Docs HTML pages from Markdown sources
    for idx, info in enumerate(DOC_PAGES):
        rendered = render_doc_page(idx)
        (OUT / "docs" / f'{info["slug"]}.html').write_text(rendered, encoding="utf-8")

    # /docs/ index redirect page
    (OUT / "docs" / "index.html").write_text(
        '<!doctype html><html lang="en"><head><meta charset="utf-8" />'
        '<meta http-equiv="refresh" content="0; url=workflow.html" />'
        '<link rel="canonical" href="workflow.html" />'
        '<link rel="stylesheet" href="../styles.css" />'
        "<title>Redirecting to TabMaster 2000 Docs</title></head>"
        '<body style="padding:24px"><p>Opening <a href="workflow.html">Practice Workflow &amp; Split Layout</a>...</p></body></html>',
        encoding="utf-8",
    )

    (OUT / ".nojekyll").write_text("", encoding="utf-8")
    print(f"Built static site into {OUT}")


if __name__ == "__main__":
    build()
