#!/usr/bin/env python3
"""Check local links in tracked Markdown without opening private or linked files."""

import posixpath
import re
import subprocess
import sys
from pathlib import Path
from urllib.parse import unquote, urlsplit

REQUIRED = {"README.md", "AGENTS.md", "CONTRIBUTING.md", "docs/Status.md", "docs/Decisions.md"}
LINK = re.compile(r"!?\[[^]]*\]\((?:<([^>]+)>|([^\s)]+))(?:\s+[^)]*)?\)")
HEADING = re.compile(r"^\s{0,3}#{1,6}\s+(.+?)\s*#*\s*$")
FENCE = re.compile(r"^\s{0,3}(`{3,}|~{3,})")
INLINE_CODE = re.compile(r"(`+)(.*?)\1")


def outside_fences(source):
    marker = ""
    for number, line in enumerate(source.splitlines(), 1):
        fence = FENCE.match(line)
        if fence:
            run = fence.group(1)
            if not marker:
                marker = run
            elif run[0] == marker[0] and len(run) >= len(marker):
                marker = ""
            continue
        if not marker:
            yield number, line


def anchors(source):
    found, counts = set(), {}
    for _, line in outside_fences(source):
        match = HEADING.match(line)
        if not match:
            continue
        # Code contributes literal text. Strip punctuation before interpreting markup.
        title = INLINE_CODE.sub(lambda code: re.sub(r"[^\w\s-]", "", code[2]), match.group(1))
        title = re.sub(r"\[([^]]+)\]\([^)]*\)", r"\1", title)
        title = re.sub(r"<[^>]+>", "", title)
        slug = re.sub(r"\s+", "-", re.sub(r"[^\w\s-]", "", title.lower()).strip())
        if slug:
            count = counts.get(slug, 0)
            found.add(slug if not count else "%s-%d" % (slug, count))
            counts[slug] = count + 1
    return found


def safe_file(root, name):
    current = root
    for part in name.split("/"):
        if part in ("", ".", ".."):
            return False
        current = current / part
        if current.is_symlink():
            return False
    return current.is_file()


def check(root):
    """Return bounded relative diagnostics and count of Markdown guides inspected."""
    listed = subprocess.run(
        ["git", "ls-files", "-z", "--cached"], cwd=str(root),
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, check=True,
    ).stdout.decode("utf-8").strip("\0").split("\0")
    tracked = set(listed)
    problems = []
    for name in sorted(REQUIRED):
        if name not in tracked or not safe_file(root, name):
            problems.append("%s: required guide missing, linked or untracked" % name)
    documents = {}
    for name in sorted(tracked):
        if not name.endswith(".md"):
            continue
        if not safe_file(root, name):
            problems.append("%s: tracked guide missing or linked" % name)
            continue
        try:
            documents[name] = (root / name).read_text(encoding="utf-8")
        except (OSError, UnicodeError):
            problems.append("%s: tracked guide unreadable" % name)
    slugs = {name: anchors(content) for name, content in documents.items()}
    for source, content in documents.items():
        for number, line in outside_fences(content):
            for match in LINK.finditer(INLINE_CODE.sub("", line)):
                target = match.group(1) or match.group(2)
                try:
                    parsed = urlsplit(target)
                    path = unquote(parsed.path)
                    fragment = unquote(parsed.fragment)
                except (ValueError, UnicodeError):
                    problems.append("%s:%d: malformed link" % (source, number))
                    continue
                if parsed.scheme.lower() == "file":
                    problems.append("%s:%d: unsafe local link" % (source, number))
                    continue
                if parsed.scheme or parsed.netloc:
                    continue
                if path.startswith(("/", "\\")) or "\\" in path:
                    problems.append("%s:%d: unsafe local link" % (source, number))
                    continue
                destination = posixpath.normpath(posixpath.join(posixpath.dirname(source), path)) if path else source
                if destination == ".." or destination.startswith("../"):
                    problems.append("%s:%d: local link escapes repository" % (source, number))
                elif destination not in tracked or not safe_file(root, destination):
                    problems.append("%s:%d: missing or untracked local target" % (source, number))
                elif fragment and destination in slugs and re.fullmatch(r"[a-z0-9_-]+", fragment) and fragment not in slugs[destination]:
                    problems.append("%s:%d: missing heading" % (source, number))
    return problems[:25], len(documents)


def main():
    try:
        problems, count = check(Path.cwd())
    except (OSError, UnicodeError, subprocess.CalledProcessError):
        print("Documentation check unavailable")
        return 1
    for problem in problems:
        print(problem)
    print("Checked %d tracked Markdown guides" % count)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
