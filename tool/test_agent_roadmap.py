"""Check the live TV roadmap using its existing Markdown conventions."""

import re
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from urllib.parse import unquote, urlsplit


def prose(path):
    fence = None
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        # A tab in the first four columns reaches the indentation for code.
        if line.expandtabs(4).startswith("    "):
            continue
        if fence:
            if re.fullmatch(rf" {{0,3}}{fence}{fence[0]}*[ \t]*", line):
                fence = None
        elif match := re.fullmatch(r" {0,3}(?:(`{3,})[^`]*|(~{3,}).*)", line):
            fence = match[1] or match[2]
            opening = number
        else:
            yield number, line
    if fence:
        raise AssertionError(f"{path.name}:{opening} unclosed code fence")


class RoadmapTests(unittest.TestCase):
    def check_links(self, path):
        count = 0
        for number, line in prose(path):
            # Keep brackets around code labels, e.g. [`PLAN.md`](./PLAN.md).
            # Each delimiter must consume the entire run of backticks.
            line = re.sub(r"(?<!`)(`+)(?!`).*?(?<!`)\1(?!`)", "code", line)
            for target in re.findall(r"\[[^\]]*\]\(([^()\s]+)\)", line):
                url = urlsplit(target)
                if url.scheme or url.netloc or not url.path or url.path.startswith("/"):
                    continue
                count += 1
                dest = path.parent / unquote(url.path)
                exists = dest.is_dir() if url.path.endswith("/") else dest.is_file()
                self.assertTrue(exists, f"{path.name}:{number} missing {target}")
        return count

    def check_tasks(self, plan, progress):
        tasks = [m[1] for _, line in prose(plan)
                 if (m := re.match(r"\s*\* \*\*Task (M\d+\.\d+) ", line))]
        rows = []
        for number, line in prose(progress):
            if m := re.match(r"\| \*\*(M\d+):", line):
                fields = line.split("|")
                self.assertGreater(len(fields), 3, f"{progress.name}:{number}")
                task = fields[3].strip()
                self.assertRegex(task, rf"^`{m[1]}\.\d+`$", f"{progress.name}:{number}")
                rows.append(task.strip("`"))
        self.assertTrue(tasks, "No task declarations in PLAN.md")
        self.assertCountEqual(tasks, rows)
        self.assertEqual(len(tasks), len(set(tasks)), "Duplicate task ID")

    def test_live_roadmap(self):
        docs = Path(__file__).resolve().parents[1] / "docs/tv"
        plan, progress = docs / "PLAN.md", docs / "PROGRESS.md"
        self.check_tasks(plan, progress)
        for path in [docs / "INDEX.md", plan, progress, *(docs / "progress").glob("*.md")]:
            with self.subTest(document=path.name):
                count = self.check_links(path)
                if path.parent == docs:
                    self.assertGreater(count, 0, "No relative links found")

    def test_link_examples(self):
        with TemporaryDirectory() as folder:
            path = Path(folder) / "example.md"
            path.write_text("""[`file`](./example.md#heading) [site](https://example.org)
[section](#heading) `[code](missing.md)`
    [indented](missing.md)
~~~md
[example](missing.md)
~~~
""")
            self.assertEqual(self.check_links(path), 1)
            path.write_text("[broken](./missing.md)")
            with self.assertRaisesRegex(AssertionError, "missing.md"):
                self.check_links(path)

    def test_indented_markers_do_not_open_or_close_fences(self):
        with TemporaryDirectory() as folder:
            path = Path(folder) / "example.md"
            for indent in ("    ", "\t", "  \t"):
                with self.subTest(indent=indent):
                    path.write_text(f"[self](example.md)\n\n{indent}~~~\n\n[broken](missing.md)")
                    with self.assertRaisesRegex(AssertionError, "missing.md"):
                        self.check_links(path)
                    path.write_text(f"   ~~~\n{indent}~~~\n[code](missing.md)\n   ~~~\n[self](example.md)")
                    self.assertEqual(self.check_links(path), 1)

    def test_inline_backticks_and_unclosed_fences(self):
        with TemporaryDirectory() as folder:
            path = Path(folder) / "example.md"
            path.write_text("[self](example.md)\n```example```\n[broken](missing.md)")
            with self.assertRaisesRegex(AssertionError, "missing.md"):
                self.check_links(path)
            for marker in ("```", "~~~"):
                with self.subTest(marker=marker):
                    path.write_text(f"[self](example.md)\n{marker}md\n[hidden](missing.md)")
                    with self.assertRaisesRegex(AssertionError, "example.md:2 unclosed"):
                        self.check_links(path)

    def test_code_spans_match_only_whole_backtick_runs(self):
        with TemporaryDirectory() as folder:
            path = Path(folder) / "example.md"
            path.write_text("``a``` b`` [broken](missing.md) `tail`")
            with self.assertRaisesRegex(AssertionError, "missing.md"):
                self.check_links(path)
            path.write_text("``a``` [code](missing.md) b`` [self](example.md) `tail`")
            self.assertEqual(self.check_links(path), 1)

    def test_task_examples(self):
        with TemporaryDirectory() as folder:
            plan, progress = Path(folder) / "PLAN.md", Path(folder) / "PROGRESS.md"
            task = "  * **Task M1.1 — Title**\n"
            row = "| **M1: Title** | — | `M1.1` | Title |\n"
            for a, b in [("", ""), (task, ""), ("", row), (task, row * 2),
                         (task * 2, row * 2), (task, row.replace("M1.1", "M1.2")),
                         (task, row.replace("M1:", "M2:"))]:
                plan.write_text(a)
                progress.write_text(b)
                with self.subTest(plan=a, progress=b), self.assertRaises(AssertionError):
                    self.check_tasks(plan, progress)
