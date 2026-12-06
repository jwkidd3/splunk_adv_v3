#!/usr/bin/env python3
"""Render labs/*.md to self-contained HTML in labs/html/. Needs pandoc.

    python3 tools/build_labs.py

Edit the Markdown, not the HTML.
"""

import glob
import html
import os
import re
import subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LABS = os.path.join(ROOT, "labs")
OUT = os.path.join(LABS, "html")

CSS = """
body{font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,sans-serif;
     max-width:880px;margin:0 auto;padding:2em 1.2em;line-height:1.6;color:#222}
h1{border-bottom:3px solid #1b4f9c;padding-bottom:.3em}
h2{color:#1b4f9c;margin-top:2em;border-bottom:1px solid #ddd}
pre{background:#1f2933;color:#f5f7fa;padding:.8em 1em;border-radius:6px;overflow-x:auto}
code{font-family:Menlo,Consolas,monospace;font-size:.9em}
:not(pre)>code{background:#eef1f5;padding:.1em .3em;border-radius:3px}
table{border-collapse:collapse}th,td{border:1px solid #ccc;padding:.35em .7em;text-align:left}
blockquote{border-left:4px solid #1b4f9c;background:#f3f7fd;margin:1em 0;padding:.2em 1em}
details{border:1px solid #ddd;border-radius:6px;padding:.5em 1em}
summary{cursor:pointer;font-weight:600}
nav{font-size:.9em}
"""

PAGE = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title}</title>
<style>{css}</style>
</head>
<body>
<nav><a href="index.html">All labs</a></nav>
{body}
</body>
</html>
"""


def write(name, title, body):
    with open(os.path.join(OUT, name), "w", encoding="utf-8") as f:
        f.write(PAGE.format(title=html.escape(title), css=CSS, body=body))


def main():
    os.makedirs(OUT, exist_ok=True)
    links = []
    for path in sorted(glob.glob(os.path.join(LABS, "*.md"))):
        body = subprocess.run(
            ["pandoc", "--from=gfm", "--to=html5", "--no-highlight", path],
            check=True, capture_output=True, text=True).stdout
        body = re.sub(r'href="(lab\d+[\w]*)\.md"', r'href="\1.html"', body)
        with open(path, encoding="utf-8") as f:
            title = f.readline().lstrip("# ").strip()
        name = os.path.basename(path)[:-3] + ".html"
        write(name, title, body)
        links.append(f'<li><a href="{name}">{html.escape(title)}</a></li>')
    write("index.html", "Labs", "<h1>Labs</h1>\n<ul>\n" + "\n".join(links) + "\n</ul>")
    print(f"{len(links)} labs written to {OUT}")


if __name__ == "__main__":
    main()
