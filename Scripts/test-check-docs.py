#!/usr/bin/env python3
"""Synthetic regressions for local documentation safety and navigation."""

import importlib.util
import os
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

SPEC = importlib.util.spec_from_file_location("check_docs", Path(__file__).with_name("check-docs.py"))
checker = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(checker)


class GuideTests(unittest.TestCase):
    def setUp(self):
        # A caller running from a Git hook can export its real index and worktree.
        clean = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
        clean.update(GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull)
        environment = patch.dict(os.environ, clean, clear=True)
        environment.start()
        self.addCleanup(environment.stop)
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        subprocess.run(["git", "init", "-q"], cwd=str(self.root), check=True)
        for name in checker.REQUIRED:
            p = self.root / name
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text("# Guide\n", encoding="utf-8")
        self.stage()

    def stage(self):
        subprocess.run(["git", "add", "-A"], cwd=str(self.root), check=True)

    def test_valid_links_images_anchors_and_examples(self):
        (self.root / "docs/Decision Notes.md").write_text("# Why This\n# Why This\n", encoding="utf-8")
        (self.root / "docs/example.png").write_bytes(b"fake image")
        (self.root / "README.md").write_text(
            "# Guide\n[decision](docs/Decision%20Notes.md#why-this-1)\n"
            "![preview](docs/example.png)\n[external](https://example.com)\n"
            "`[example](missing.md)`\n~~~md\n[example](missing.md)\n~~~\n"
        )
        self.stage()
        self.assertEqual(checker.check(self.root)[0], [])

    def test_code_in_heading_contributes_text_without_linking_examples(self):
        guide = self.root / "README.md"
        source = (
            "## Run `verify-widgets.sh`\n"
            "[run](#run-verify-widgetssh)\n"
            "## ``<Widget>`` options\n"
            "[options](#widget-options)\n"
            "Example: `[example](missing.md)`\n"
        )
        guide.write_text(source, encoding="utf-8")
        self.assertEqual(checker.check(self.root)[0], [])
        guide.write_text(source + "[wrong](#run)\n", encoding="utf-8")
        self.assertEqual(checker.check(self.root)[0], ["README.md:6: missing heading"])

    def test_missing_required_and_missing_target(self):
        (self.root / "README.md").write_text("# Guide\n[old](missing.md)\n")
        (self.root / "docs/Decisions.md").unlink()
        self.assertTrue(any("required guide" in x for x in checker.check(self.root)[0]))
        self.assertTrue(any("missing or untracked" in x for x in checker.check(self.root)[0]))

    def test_ignored_untracked_target_is_not_valid(self):
        (self.root / ".gitignore").write_text("private.md\n")
        (self.root / "private.md").write_text("# Private\n")
        (self.root / "README.md").write_text("# Guide\n[private](private.md)\n")
        self.stage()
        self.assertTrue(any("untracked" in x for x in checker.check(self.root)[0]))

    def test_escape_symlink_and_bad_anchor(self):
        (self.root / "README.md").write_text(
            "# Guide\n[escape](../outside.md)\n[linked](docs/linked.md)\n[missing](CONTRIBUTING.md#absent)\n"
        )
        (self.root / "docs/linked.md").symlink_to(self.root / "README.md")
        self.stage()
        errors, _ = checker.check(self.root)
        self.assertTrue(any("escapes" in x for x in errors))
        self.assertTrue(any("linked" in x for x in errors))
        self.assertTrue(any("missing heading" in x for x in errors))

    def test_unreadable_guide_and_root_link(self):
        (self.root / "README.md").write_bytes(b"\xff")
        self.assertTrue(any("unreadable" in x for x in checker.check(self.root)[0]))
        for link in ("/outside.md", "file:///outside.md", "%2Foutside.md"):
            with self.subTest(link=link):
                (self.root / "README.md").write_text("[root](%s)\n" % link)
                self.assertTrue(any("unsafe" in x for x in checker.check(self.root)[0]))


if __name__ == "__main__":
    unittest.main()
