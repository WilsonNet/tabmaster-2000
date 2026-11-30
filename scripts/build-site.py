#!/usr/bin/env python3
"""Generate the TabMaster 2000 static website, documentation, and SEO artifacts into build/site/."""

from __future__ import annotations

import datetime
import html
import json
import re
import shutil
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SITE_SRC = ROOT / "site"
DOCS_SRC = ROOT / "docs"
ASSETS_SRC = ROOT / "assets"
OUT = ROOT / "build" / "site"

BASE_URL = "https://wilsonnet.github.io/tabmaster-2000"
BUILD_DATE = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d")

DOC_PAGES = [
    {
        "slug": "workflow",
        "source": DOCS_SRC / "workflow.md",
        "title": "Practice Workflow & Split Layout",
        "description": "Learn how to dock a slim side-by-side practice window, loop guitar tab riffs, take hands-free rest breaks, and save section tempos.",
    },
    {
        "slug": "shortcuts",
        "source": DOCS_SRC / "shortcuts.md",
        "title": "Keyboard Shortcuts",
        "description": "Complete keyboard reference for hands-free guitar practice: rewind 5s or 1s, step single frames, adjust concert-pitch tempo, and loop sections.",
    },
    {
        "slug": "storage",
        "source": DOCS_SRC / "storage.md",
        "title": "Song Library, Offline Videos & Backups",
        "description": "Where TabMaster 2000 saves your songs, section bookmarks, tempos, and offline videos, plus how to sync your practice library across computers.",
    },
]


def png_dimensions(path: Path) -> tuple[int, int] | None:
    if not path.exists() or path.suffix.lower() != ".png":
        return None
    header = path.read_bytes()[:24]
    if len(header) >= 24 and header[:8] == b"\x89PNG\r\n\x1a\n":
        w, h = struct.unpack(">II", header[16:24])
        return int(w), int(h)
    return None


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
            raw_src = im.group(2).strip()
            dims = png_dimensions(DOCS_SRC / raw_src)
            dim_attrs = f' width="{dims[0]}" height="{dims[1]}"' if dims else ""
            src = "../" + raw_src if raw_src.startswith("media/") else raw_src
            out.append(
                f'<figure class="doc-figure">'
                f'<img src="{html.escape(src, quote=True)}" alt="{alt}"{dim_attrs} loading="lazy" decoding="async" />'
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
    canonical = f'{BASE_URL}/docs/{info["slug"]}.html'
    og_image = f"{BASE_URL}/media/og-card.png"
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

    prev_html = "<div></div>"
    if page_idx > 0:
        prev_p = DOC_PAGES[page_idx - 1]
        prev_html = (
            f'<a class="pager-link" href="{prev_p["slug"]}.html">'
            f'<span class="pager-dir">Previous</span>'
            f'<span class="pager-title">&larr; {html.escape(prev_p["title"])}</span></a>'
        )

    next_html = "<div></div>"
    if page_idx + 1 < len(DOC_PAGES):
        next_p = DOC_PAGES[page_idx + 1]
        next_html = (
            f'<a class="pager-link pager-next" href="{next_p["slug"]}.html">'
            f'<span class="pager-dir">Next</span>'
            f'<span class="pager-title">{html.escape(next_p["title"])} &rarr;</span></a>'
        )

    active_docs = "is-active" if info["slug"] != "shortcuts" else ""
    active_keys = "is-active" if info["slug"] == "shortcuts" else ""

    ld_json = json.dumps(
        {
            "@context": "https://schema.org",
            "@graph": [
                {
                    "@type": "TechArticle",
                    "headline": info["title"],
                    "description": info["description"],
                    "url": canonical,
                    "image": og_image,
                    "dateModified": BUILD_DATE,
                    "isPartOf": {
                        "@type": "SoftwareApplication",
                        "name": "TabMaster 2000",
                        "url": f"{BASE_URL}/",
                    },
                },
                {
                    "@type": "BreadcrumbList",
                    "itemListElement": [
                        {"@type": "ListItem", "position": 1, "name": "TabMaster 2000", "item": f"{BASE_URL}/"},
                        {"@type": "ListItem", "position": 2, "name": "Guides", "item": f"{BASE_URL}/docs/workflow.html"},
                        {"@type": "ListItem", "position": 3, "name": info["title"], "item": canonical},
                    ],
                },
            ],
        },
        indent=2,
    )

    page_title = f'{info["title"]} — TabMaster 2000'
    return f"""<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>{html.escape(page_title)}</title>
  <meta name="description" content="{html.escape(info["description"], quote=True)}" />
  <meta name="robots" content="index, follow" />
  <meta name="theme-color" content="#0e0f12" />
  <link rel="canonical" href="{canonical}" />
  <link rel="icon" type="image/svg+xml" href="../assets/logo.svg" />
  <link rel="icon" type="image/png" href="../assets/logo.png" />
  <link rel="preload" as="font" type="font/woff2" href="../fonts/inter-latin.woff2" crossorigin />
  <link rel="preload" as="font" type="font/woff2" href="../fonts/ibm-plex-mono-500-latin.woff2" crossorigin />
  <meta property="og:site_name" content="TabMaster 2000" />
  <meta property="og:type" content="article" />
  <meta property="og:url" content="{canonical}" />
  <meta property="og:title" content="{html.escape(page_title, quote=True)}" />
  <meta property="og:description" content="{html.escape(info["description"], quote=True)}" />
  <meta property="og:image" content="{og_image}" />
  <meta property="og:image:width" content="1200" />
  <meta property="og:image:height" content="630" />
  <meta name="twitter:card" content="summary_large_image" />
  <meta name="twitter:title" content="{html.escape(page_title, quote=True)}" />
  <meta name="twitter:description" content="{html.escape(info["description"], quote=True)}" />
  <meta name="twitter:image" content="{og_image}" />
  <link rel="stylesheet" href="../styles.css" />
  <script type="application/ld+json">
{ld_json}
  </script>
</head>
<body>
  <header class="masthead">
    <div class="masthead-inner">
      <a class="brand" href="../">
        <img src="../assets/logo.svg" alt="TabMaster 2000 logo" width="28" height="28" decoding="async" />
        <span>TabMaster 2000</span>
      </a>
      <nav class="nav-links" aria-label="Primary">
        <a class="nav-link" href="../#captures">In Action</a>
        <a class="nav-link" href="../#loop-engine">Practice Loop</a>
        <a class="nav-link" href="../#library">Song Library</a>
        <a class="nav-link {active_docs}" href="workflow.html">Guides</a>
        <a class="nav-link {active_keys}" href="shortcuts.html">Shortcuts</a>
      </nav>
      <div class="masthead-actions">
        <a class="btn btn-surface btn-sm" href="https://github.com/WilsonNet/tabmaster-2000">GitHub</a>
        <a class="btn btn-primary btn-sm" href="../#get-started">Get Started</a>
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
      <nav class="breadcrumb" aria-label="Breadcrumb">
        <a href="../">TabMaster 2000</a>
        <span aria-hidden="true">/</span>
        <a href="workflow.html">Guides</a>
        <span aria-hidden="true">/</span>
        <span>{html.escape(info["title"])}</span>
      </nav>
      {article_html}
      <nav class="doc-pager" aria-label="Document pagination">
        {prev_html}
        {next_html}
      </nav>
    </article>
  </main>

  <footer class="site-footer">
    <div class="container footer-inner">
      <span>TabMaster 2000 Guides — Free, open-source guitar tab practice player (<a href="https://github.com/WilsonNet/tabmaster-2000/blob/main/LICENSE">GPL-3.0</a>).</span>
      <div class="footer-links">
        <a href="../">Home</a>
        <a href="workflow.html">Practice Guide</a>
        <a href="shortcuts.html">Shortcuts</a>
        <a href="storage.html">Storage &amp; Backup</a>
      </div>
    </div>
  </footer>

  <script src="../app.js" defer></script>
</body>
</html>
"""


def write_seo_files() -> None:
    # 1. robots.txt
    (OUT / "robots.txt").write_text(
        f"User-agent: *\nAllow: /\n\nSitemap: {BASE_URL}/sitemap.xml\n",
        encoding="utf-8",
    )

    # 2. sitemap.xml
    urls = [
        (f"{BASE_URL}/", "weekly", "1.0"),
        (f"{BASE_URL}/docs/workflow.html", "weekly", "0.9"),
        (f"{BASE_URL}/docs/shortcuts.html", "weekly", "0.9"),
        (f"{BASE_URL}/docs/storage.html", "monthly", "0.8"),
    ]
    url_nodes = "\n".join(
        f"  <url>\n"
        f"    <loc>{loc}</loc>\n"
        f"    <lastmod>{BUILD_DATE}</lastmod>\n"
        f"    <changefreq>{freq}</changefreq>\n"
        f"    <priority>{prio}</priority>\n"
        f"  </url>"
        for loc, freq, prio in urls
    )
    (OUT / "sitemap.xml").write_text(
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        f"{url_nodes}\n"
        "</urlset>\n",
        encoding="utf-8",
    )

    # 3. llms.txt
    (OUT / "llms.txt").write_text(
        f"# TabMaster 2000\n\n"
        f"> Free, GPL-3.0 open-source desktop practice player for guitarists and musicians practicing YouTube tab videos.\n\n"
        f"- Website: {BASE_URL}/\n"
        f"- Practice Guide: {BASE_URL}/docs/workflow.html\n"
        f"- Keyboard Shortcuts: {BASE_URL}/docs/shortcuts.html\n"
        f"- Song Library & Backups: {BASE_URL}/docs/storage.html\n"
        f"- One-Line Install: `curl -fsSL {BASE_URL}/install.sh | sh`\n"
        f"- Releases: https://github.com/WilsonNet/tabmaster-2000/releases/latest\n"
        f"- GitHub Repository: https://github.com/WilsonNet/tabmaster-2000\n\n"
        f"## Core Capabilities\n"
        f"- Pitch-locked slow-down playback from 0.25x to 2.00x speed\n"
        f"- Named A-B section loops with per-bookmark saved tempo\n"
        f"- Breath rest countdown banner that pauses cleanly below the video frame between reps\n"
        f"- Keyboard-driven rewind (5s / 1s / 1 frame) so musicians keep hands on the instrument\n"
        f"- Slim side-by-side layout and full-screen layout with hideable bookmarks\n"
        f"- Local offline video caching and git-friendly JSON song library\n",
        encoding="utf-8",
    )

    # 4. Branded 404.html (noindex, follow)
    (OUT / "404.html").write_text(
        f"""<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Page Not Found — TabMaster 2000</title>
  <meta name="robots" content="noindex, follow" />
  <meta name="theme-color" content="#0e0f12" />
  <link rel="icon" type="image/svg+xml" href="{BASE_URL}/assets/logo.svg" />
  <link rel="stylesheet" href="{BASE_URL}/styles.css" />
</head>
<body>
  <header class="masthead">
    <div class="masthead-inner">
      <a class="brand" href="{BASE_URL}/">
        <img src="{BASE_URL}/assets/logo.svg" alt="TabMaster 2000 logo" width="28" height="28" />
        <span>TabMaster 2000</span>
      </a>
    </div>
  </header>
  <main class="container">
    <div class="not-found-box">
      <h1>Page not found</h1>
      <p>That TabMaster 2000 link does not exist or moved. Jump back to the practice player home or guides below.</p>
      <div class="bench-actions">
        <a class="btn btn-primary" href="{BASE_URL}/">Home</a>
        <a class="btn btn-surface" href="{BASE_URL}/docs/workflow.html">Practice Guide</a>
        <a class="btn btn-surface" href="{BASE_URL}/docs/shortcuts.html">Shortcuts</a>
      </div>
    </div>
  </main>
</body>
</html>
""",
        encoding="utf-8",
    )


def build() -> None:
    if OUT.exists():
        shutil.rmtree(OUT)
    (OUT / "docs").mkdir(parents=True, exist_ok=True)

    # Landing page & static core assets
    shutil.copy2(SITE_SRC / "templates" / "index.html", OUT / "index.html")
    shutil.copy2(SITE_SRC / "styles.css", OUT / "styles.css")
    shutil.copy2(SITE_SRC / "app.js", OUT / "app.js")
    shutil.copy2(ROOT / "install.sh", OUT / "install.sh")
    shutil.copytree(SITE_SRC / "fonts", OUT / "fonts")
    shutil.copytree(ASSETS_SRC, OUT / "assets")
    shutil.copytree(DOCS_SRC / "media", OUT / "media")

    # Docs HTML pages from Markdown sources
    for idx, info in enumerate(DOC_PAGES):
        rendered = render_doc_page(idx)
        (OUT / "docs" / f'{info["slug"]}.html').write_text(rendered, encoding="utf-8")

    # /docs/ index redirect page (noindex so search engines index workflow.html cleanly)
    (OUT / "docs" / "index.html").write_text(
        f'<!doctype html><html lang="en"><head><meta charset="utf-8" />'
        f'<meta name="robots" content="noindex, follow" />'
        f'<meta http-equiv="refresh" content="0; url=workflow.html" />'
        f'<link rel="canonical" href="{BASE_URL}/docs/workflow.html" />'
        f'<link rel="stylesheet" href="../styles.css" />'
        f"<title>Redirecting to TabMaster 2000 Guides</title></head>"
        f'<body style="padding:24px"><p>Opening <a href="workflow.html">Practice Workflow &amp; Split Layout</a>...</p></body></html>',
        encoding="utf-8",
    )

    write_seo_files()
    (OUT / ".nojekyll").write_text("", encoding="utf-8")
    print(f"Built static site and SEO bundle into {OUT}")


if __name__ == "__main__":
    build()
