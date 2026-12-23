#!/bin/bash
# Builds website/press/agentshade-press-kit.zip from the press page itself, so page and zip cannot disagree.
#   tools/press-kit.sh            build the zip and write its size on the page
#   tools/press-kit.sh --check    exit 1 when the zip is out of date or holds another version (run by ./test.sh)
#   tools/press-kit.sh --text     print the text file that goes into the zip
# In the zip: every file the page offers with a `download` link, and a text file made of every element with
# data-kit. The same input always gives the same bytes (fixed order and dates, no compression: the pictures and
# the video are compressed already).
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION="$(sed -n 's/^VERSION="\(.*\)"/\1/p' build.sh)" exec python3 - "${1:-}" <<'PY'
import io, os, re, sys, zipfile
from html.parser import HTMLParser

PAGE = "website/press/index.html"
ZIP = "website/press/agentshade-press-kit.zip"
FOLDER = "agentshade-press-kit"
SIZE = re.compile(r"(<!-- kit-size:start -->)(.*?)(<!-- kit-size:end -->)")
mode, version = sys.argv[1], os.environ["VERSION"]

def fail(message):
    sys.exit(f"Press kit: {message}")

class Page(HTMLParser):
    """Collects the download links and, per data-kit title, the lines of text."""
    def __init__(self):
        super().__init__()
        self.files, self.sections = [], {}
        self.title = self.tag = self.link = None
        self.line, self.notes = "", []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == "a" and "download" in attrs:
            self.files.append(attrs["href"])
        if "data-kit" in attrs:
            self.title, self.tag, self.line = attrs["data-kit"], tag, ""
            self.notes = []
        elif self.title and tag == "a":
            self.link, self.start = attrs["href"], len(self.line)

    def handle_data(self, data):
        if self.title:
            self.line += data

    def handle_endtag(self, tag):
        if not self.title:
            return
        if tag == "a" and self.link:
            # A list item gets the address behind the words; running text gets it on its own line below.
            if self.tag == "p":
                self.notes.append(f"{self.line[self.start:]}: {self.link}")
            else:
                self.line += f" ({self.link})"
            self.link = None
        if tag in ("li", self.tag):
            text = " ".join(self.line.split())
            if text:
                self.sections.setdefault(self.title, []).append(("" if tag == "p" else "- ") + text)
            self.line = ""
        if tag == self.tag:
            if self.notes:
                self.sections[self.title] += ["", *self.notes]
            self.title = None

with open(PAGE, encoding="utf-8") as f:
    html = f.read()
page = Page()
page.feed(html)

if f"- Version: {version}" not in page.sections.get("Facts", []):
    fail(f"the page does not show version {version}; run: swift tools/badges.swift")
text = "Agentshade press kit\nhttps://agentshade.coachsteff.live/press/\n"
for title, lines in page.sections.items():
    text += f"\n{title}\n\n" + "\n".join(lines) + "\n"
if mode == "--text":
    print(text, end="")
    sys.exit()

members = {"agentshade-press-kit.txt": text.encode()}
for href in page.files:
    path = os.path.normpath(os.path.join(os.path.dirname(PAGE), href))
    if not os.path.isfile(path):
        fail(f"{path} is missing")
    with open(path, "rb") as f:
        members[os.path.basename(path)] = f.read()

buffer = io.BytesIO()
with zipfile.ZipFile(buffer, "w", zipfile.ZIP_STORED) as z:
    for name in sorted(members):
        info = zipfile.ZipInfo(f"{FOLDER}/{name}", (2026, 1, 1, 0, 0, 0))
        info.create_system, info.external_attr = 3, 0o644 << 16
        z.writestr(info, members[name])
new = buffer.getvalue()
size = f"{len(new) / 1e6:.1f} MB"
if not SIZE.search(html):
    fail(f"{PAGE}: kit-size markers not found")

if mode == "--check":
    old = b""
    if os.path.isfile(ZIP):
        with open(ZIP, "rb") as f:
            old = f.read()
    if old != new:
        fail("the zip is missing or out of date; run: tools/press-kit.sh")
    if SIZE.search(html).group(2) != size:
        fail(f"the page does not show the zip's size, {size}; run: tools/press-kit.sh")
    print(f"Press kit in step: version {version}, {len(members)} files, {size}")
elif mode == "":
    with open(ZIP, "wb") as f:
        f.write(new)
    with open(PAGE, "w", encoding="utf-8") as f:
        f.write(SIZE.sub(rf"\g<1>{size}\g<3>", html))
    print(f"Built {ZIP}: version {version}, {len(members)} files, {size}")
else:
    fail(f"unknown option {mode}")
PY
