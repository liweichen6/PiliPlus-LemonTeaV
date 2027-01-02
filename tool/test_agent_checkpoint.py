"""Exercise checkpoint publication with disposable coordinator state."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

import tv_checkpoint as cp


ROOT = Path(__file__).resolve().parents[1]
COMMAND = [sys.executable, "-B", ROOT / "tool/tv_checkpoint.py"]
HEADER = "| Task | Agent / session | Harness | Branch | Worktree | PR | State | Updated (ET) |\n"
ROW = "| `A` | owner | harness | branch | tree | PR | ready | yesterday |\n"


class CheckpointTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()
        self.state = self.root / ".agents/state"
        self.state.mkdir(parents=True)
        self.env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
        subprocess.run(["git", "init", "-q", "-b", "main"], cwd=self.root, env=self.env, check=True)
        self.board = self.state / "TASKS.md"
        self.board.write_text("# Board\nKeep prose\n" + HEADER + "|---" * 8 + "|\n" + ROW +
                              "\n## Devices\nKeep device evidence\n")
        self.summary = self.state / "HANDOFF.md"
        self.summary.write_text("# Live\n\nUpdated yesterday\n\n" + ROW +
                                "\n- **Devices**: asleep\n- **Next step**: old\n" +
                                cp.MARKER + "\n## Auto Cutoff Snapshot (yesterday)\n- Info\n\n" +
                                ROW + cp.END + "\n- Review findings\n")
        (self.state / "DEVICE_LOCK").write_text("Busy")

    def cli(self, *args, ok=True):
        result = subprocess.run([*COMMAND, *args], cwd=self.root, env=self.env, capture_output=True)
        self.assertEqual(result.returncode == 0, ok, result.stderr)

    def hook(self, event, root=None):
        payload = dict(cwd=str(root or self.root), hook_event_name=event)
        result = subprocess.run([ROOT / ".agents/hooks/codex_session.sh"], cwd=self.root,
                                env=self.env, input=json.dumps(payload), text=True,
                                capture_output=True, check=True)
        return json.loads(result.stdout)

    def test_concurrent_updates_and_completion(self):
        processes = [subprocess.Popen([*COMMAND, "update", "--row", task, "worker", "Codex",
                                       "branch", "tree", "#1", "ready", "--note", "review " + task],
                                      cwd=self.root, env=self.env) for task in ("B", "C")]
        self.assertEqual([p.wait() for p in processes], [0, 0])
        self.cli("update", "--row", "A", "owner", "Codex", "branch", "tree", "#2", "merged",
                 "--next", "Check results")
        for text in cp.current(self.state):
            for task in "ABC":
                self.assertEqual(text.count("| " + task + " |"), 1)
            self.assertNotIn(ROW, text)
        for value in ("review B", "review C", "Review findings", "asleep", "Check results"):
            self.assertIn(value, self.summary.read_text())
        self.assertNotIn(cp.MARKER, self.summary.read_text())
        for task in "ABC":
            self.cli("update", "--remove", task, "--devices", "idle")
        self.assertIn("**Devices**: idle", self.summary.read_text())
        self.assertIn(HEADER, self.board.read_text())
        self.assertIn("Keep prose", self.board.read_text())
        self.assertIn("Keep device evidence", self.board.read_text())
        self.assertNotIn("|", self.summary.read_text())
        self.assertEqual((self.state / "DEVICE_LOCK").read_text(), "Busy")

    def interrupt(self):
        args = type("Edit", (), dict(row=None, remove="A", next="Recovered", note=None, devices=None))
        def fail(path, text):
            if path == self.summary:
                raise OSError("interrupted")
            atomic(path, text)
        atomic = cp.atomic
        with cp.checkpoint(self.state), patch.object(cp, "atomic", fail), self.assertRaises(OSError):
            cp.update(self.state, args)
        self.assertNotIn(ROW, self.board.read_text())
        self.assertIn(ROW, self.summary.read_text())

    def test_failed_branch_lookup_withholds_split_state_until_retry(self):
        self.interrupt()
        before = cp.current(self.state)
        git = self.root / "git"
        git.write_text("#!/bin/sh\nexit 1\n")
        git.chmod(0o755)
        with patch.dict(self.env, PATH=str(self.root) + os.pathsep + self.env["PATH"]):
            message = self.hook("SessionStart")["hookSpecificOutput"]["additionalContext"]
        self.assertIn("recover", message)
        self.assertNotIn(ROW, message)
        self.assertNotIn("Keep prose", message)
        self.assertEqual(cp.current(self.state), before)
        context = self.hook("SessionStart")["hookSpecificOutput"]["additionalContext"]
        self.assertIn("Recovered", context)
        self.assertNotIn(ROW, context)

    def test_note_preserves_evidence_table_on_empty_board(self):
        evidence = ("| Sample | B | C | D | E | F | G | H |\n" + "|---" * 8 + "|\n"
                    "| first | 2 | 3 | 4 | 5 | 6 | 7 | 8 |\n")
        self.board.write_text(self.board.read_text().replace(ROW, ""))
        self.summary.write_text("Updated yesterday\n\n" + evidence)
        self.cli("update", "--note", "Keep measurements")
        self.assertIn(evidence, self.summary.read_text())
        self.cli("update", "--row", "Sample", "worker", "Codex", "branch", "tree", "#1", "ready")
        self.cli("update", "--remove", "Sample")
        self.assertIn(evidence, self.summary.read_text())
        self.assertIn("Keep measurements", self.summary.read_text())

    def test_workers_leave_interrupted_publication_to_main(self):
        self.interrupt()
        before = cp.current(self.state)
        pending = (self.state / cp.RECORD).read_bytes()
        worker = self.root / "worker"
        worker.mkdir()
        (worker / ".git").write_text("gitdir: ../.git/worktrees/worker\n")
        (worker / ".agents").symlink_to(self.state.parent)

        def branch(name):
            subprocess.run(["git", "symbolic-ref", "HEAD", "refs/heads/" + name],
                           cwd=self.root, env=self.env, check=True)

        branch("other")
        for root in (worker, self.root):
            with self.subTest(checkout=root.name):
                self.assertFalse(self.hook("SessionStart", root))
                self.assertFalse(self.hook("Interrupt", root))
                self.assertEqual(cp.current(self.state), before)
                self.assertEqual((self.state / cp.RECORD).read_bytes(), pending)
        branch("main")
        context = self.hook("SessionStart")["hookSpecificOutput"]["additionalContext"]
        self.assertIn("Recovered", context)
        self.assertNotIn(ROW, context)

    def test_field_like_notes_survive_device_and_next_updates(self):
        original = self.summary.read_text().replace("**Next step**: old", "**Next step** old")
        for present in (False, True):
            with self.subTest(devices=present):
                header = "- **Devices**:\n  - Earlier device details\n" if present else ""
                self.summary.write_text(original.replace("- **Devices**: asleep\n", header)
                                        + "- **Devices** tested earlier\n")
                review = "**Devices** tested asleep during review"
                self.cli("update", "--note", review)
                self.cli("update", "--devices", "busy")
                self.assertIn(review, self.summary.read_text())
                self.cli("update", "--note", "**Next step**: review evidence")
                self.cli("update", "--devices", "idle", "--next", "Retry")
                text = self.summary.read_text()
                for line in (review, "**Next step**: review evidence", "- **Devices** tested earlier",
                             "- **Devices**: idle", "- **Next step**: Retry"):
                    self.assertIn(line, text)
                self.assertNotIn("**Next step** old", text)
                if present:
                    self.assertIn("Earlier device details", text)

    def test_start_recovers_before_reading(self):
        self.interrupt()
        context = self.hook("SessionStart")["hookSpecificOutput"]["additionalContext"]
        self.assertIn("Recovered", context)
        self.assertNotIn(ROW, context)
        self.cli("recover")
        self.assertIn("Review findings", self.summary.read_text())

    def test_legacy_snapshot_keeps_contiguous_evidence_and_trailing_notes(self):
        evidence = "| Measurement | Result |\n|---|---|\n| Startup | passed |\n- Later review\n"
        original = self.summary.read_text().replace(cp.END + "\n", evidence)
        board = self.board.read_text()
        history = original.split(cp.MARKER)[1]
        for operation in ("update", "Interrupt"):
            with self.subTest(operation=operation):
                self.board.write_text(board)
                self.summary.write_text(original)
                if operation == "update":
                    self.cli("update", "--note", "Checkpoint")
                else:
                    self.hook("Interrupt")
                self.hook("Interrupt")
                self.cli("update", "--remove", "A")
                text = self.summary.read_text()
                self.assertIn("Historical", text)
                self.assertEqual(text.count(history), 1)
                self.assertNotIn(cp.MARKER, text)
                self.assertNotIn(cp.END, text)

    def test_historical_fields_remain_outside_live_updates(self):
        original = self.summary.read_text().replace("- **Devices**: asleep\n", "")
        original = original.replace(cp.END, "- **Devices**: former owner\nUpdated historically") + "\n"
        history = original.split(cp.MARKER)[1]
        self.summary.write_text(original)
        self.cli("update", "--devices", "busy", "--note", "First note")
        self.hook("Interrupt")
        self.cli("update", "--devices", "idle", "--next", "Check", "--note", "Second note")
        live, heading, tail = self.summary.read_text().partition(cp.HISTORY)
        self.assertTrue(heading)
        self.assertEqual(tail, history)
        for value in ("First note", "Second note", "**Devices**: idle", "**Next step**: Check"):
            self.assertIn(value, live)

    def test_task_id_named_task_is_not_a_header(self):
        self.cli("update", "--row", "Task", "worker", "Codex", "branch", "tree", "#1", "ready")
        self.cli("update", "--note", "Check again")
        self.cli("update", "--remove", "Task")
        self.assertIn(HEADER, self.board.read_text())
        self.assertIn("Check again", self.summary.read_text())

    def test_ambiguous_snapshot_markers_leave_evidence_untouched(self):
        original = self.summary.read_text()
        for extra in (cp.MARKER, cp.END):
            self.summary.write_text(original.replace(cp.MARKER, cp.MARKER + "\nEvidence\n" + extra))
            before = cp.current(self.state)
            self.cli("update", "--note", "Do not guess", ok=False)
            self.assertEqual(cp.current(self.state), before)
            self.assertFalse((self.state / cp.RECORD).exists())

    def test_cutoff_recovers_then_preserves_later_evidence(self):
        self.interrupt()
        self.hook("Interrupt")
        self.assertIn("Recovered", self.summary.read_text())
        with self.summary.open("a") as out:
            out.write("- Later evidence\n")
        self.hook("Interrupt")
        self.assertEqual(self.summary.read_text().count(cp.MARKER), 1)
        self.cli("update", "--note", "Done")
        for value in ("Review findings", "Later evidence", "Done"):
            self.assertIn(value, self.summary.read_text())

    def test_recovery_refuses_conflicting_edit(self):
        self.interrupt()
        self.summary.write_text("New manual evidence")
        self.cli("recover", ok=False)
        self.assertEqual(self.summary.read_text(), "New manual evidence")

    def test_ambiguous_task_rows_stop_before_publication(self):
        other = ROW.replace("`A`", "`B`")
        malformed = other.replace("| owner ", "")
        board, summary = cp.current(self.state)
        for tasks, handoff in ((other, ROW + other), (other, other + ROW),
                               (other, other * 2), (other, malformed),
                               (malformed, other), (other, "")):
            with self.subTest(tasks=tasks, handoff=handoff):
                self.board.write_text(board.replace(ROW, tasks))
                self.summary.write_text(summary.replace(ROW, handoff, 1))
                before = cp.current(self.state)
                self.cli("update", "--note", "Preserve evidence", ok=False)
                self.assertEqual(cp.current(self.state), before)
                self.assertFalse((self.state / cp.RECORD).exists())

    def test_blank_separated_task_rows_stop_before_removal(self):
        separated = ROW + "  \n\n" + ROW.replace("`A`", "`B`")
        board, summary = cp.current(self.state)
        for tasks, handoff in ((ROW, separated), (separated, ROW), (separated, separated)):
            with self.subTest(tasks=tasks, handoff=handoff):
                self.board.write_text(board.replace(ROW, tasks))
                self.summary.write_text(summary.replace(ROW, handoff, 1))
                before = cp.current(self.state)
                self.cli("update", "--remove", "A", ok=False)
                self.assertEqual(cp.current(self.state), before)
                self.assertFalse((self.state / cp.RECORD).exists())

    def test_rendered_fields_round_trip_beside_evidence(self):
        evidence = "\n| Sample | Result |\n|---|---|\n| Check | passed |\n"
        for path in (self.board, self.summary):
            path.write_text(path.read_text().replace(ROW, ROW + evidence, 1))
        self.cli("update", "--remove", "A", "--note", "**Devices**: evidence",
                 "--devices", "idle", "--next", "Check")
        self.cli("update", "--row", "Task", "worker", "Codex", "branch", "tree", "#1", "ready")
        self.cli("update", "--remove", "Task", "--devices", "busy", "--next", "Review")
        for text in cp.current(self.state):
            self.assertEqual(text.count(evidence), 1)
        summary = self.summary.read_text()
        self.assertIn("- Note: **Devices**: evidence", summary)
        self.assertIn("- **Devices**: busy", summary)
        self.assertIn("- **Next step**: Review", summary)

    def test_task_evidence_headers_do_not_select_the_managed_board(self):
        short = "| Task | Result |\n|---|---|\n| A | passed |\n"
        wide = HEADER.replace("State", "Measurement") + "|---" * 8 + "|\n" + ROW
        self.board.write_text(short + "\n" + self.board.read_text() + "\n" + wide)
        self.cli("update", "--remove", "A")
        self.cli("update", "--row", "B", "worker", "Codex", "branch", "tree", "#1", "ready")
        board = self.board.read_text()
        self.assertTrue(board.startswith(short))
        self.assertTrue(board.endswith(wide))
        self.assertEqual(list(cp.board(board)[1]), ["B"])

    def test_board_requires_eight_separator_cells(self):
        self.board.write_text(self.board.read_text().replace("|---" * 8, "|---" * 7))
        before = cp.current(self.state)
        self.cli("update", "--note", "Reject malformed board", ok=False)
        self.assertEqual(cp.current(self.state), before)
        self.assertFalse((self.state / cp.RECORD).exists())

    def test_invalid_update_leaves_files_alone(self):
        before = cp.current(self.state)
        self.cli("update", "--note", "bad\ntext", ok=False)
        self.cli("update", "--remove", "missing", ok=False)
        for marker in (cp.MARKER, cp.END, cp.HISTORY):
            self.cli("update", "--note", marker, ok=False)
            self.cli("update", "--row", "B", "worker", "Codex", "branch", "tree", "#1", marker, ok=False)
        self.assertEqual(cp.current(self.state), before)
        self.assertFalse((self.state / cp.RECORD).exists())

    def test_clear_notes_preserves_fields_evidence_and_history(self):
        evidence = "| Sample | Result |\n|---|---|\n| Check | passed |\n"
        history_body = "\n- Note: Historical note\n"
        self.summary.write_text(
            "# Live\n\nUpdated yesterday\n\n" + ROW +
            "\n- **Devices**: asleep\n- **Next step**: old\n" +
            evidence +
            "- Note: First live\n- Note: Second live\n" +
            cp.HISTORY + history_body
        )
        self.cli("update", "--clear-notes")
        live, heading, tail = self.summary.read_text().partition(cp.HISTORY)
        self.assertTrue(heading)
        self.assertEqual(tail, history_body)
        self.assertNotIn("- Note: First live", live)
        self.assertNotIn("- Note: Second live", live)
        for kept in ("- **Devices**: asleep", "- **Next step**: old", evidence):
            self.assertIn(kept, live)

    def test_clear_notes_with_new_note_replaces_live_notes(self):
        self.cli("update", "--note", "Old one")
        self.cli("update", "--note", "Old two")
        self.cli("update", "--clear-notes", "--note", "Fresh")
        text = self.summary.read_text()
        self.assertNotIn("Old one", text)
        self.assertNotIn("Old two", text)
        self.assertEqual(text.count("- Note: Fresh"), 1)

    def test_keep_notes_retains_most_recent_in_order(self):
        for label in ("One", "Two", "Three"):
            self.cli("update", "--note", label)
        self.cli("update", "--keep-notes", "2")
        notes = [line for line in self.summary.read_text().splitlines() if line.startswith("- Note:")]
        self.assertEqual(notes, ["- Note: Two", "- Note: Three"])
        self.cli("update", "--keep-notes", "2", "--note", "Fresh")
        notes = [line for line in self.summary.read_text().splitlines() if line.startswith("- Note:")]
        self.assertEqual(notes, ["- Note: Three", "- Note: Fresh"])

    def test_keep_notes_zero_removes_all_live_notes(self):
        for label in ("One", "Two"):
            self.cli("update", "--note", label)
        self.cli("update", "--keep-notes", "0")
        notes = [line for line in self.summary.read_text().splitlines() if line.startswith("- Note:")]
        self.assertEqual(notes, [])
        self.assertIn("- **Devices**: asleep", self.summary.read_text())

    def test_invalid_note_pruning_combinations_rejected(self):
        self.cli("update", "--note", "Keep me")
        before = cp.current(self.state)
        record_before = (self.state / cp.RECORD).read_bytes()
        self.cli("update", "--keep-notes", "0", "--note", "Fresh", ok=False)
        self.cli("update", "--keep-notes", "-1", ok=False)
        self.cli("update", "--clear-notes", "--keep-notes", "1", ok=False)
        self.assertEqual(cp.current(self.state), before)
        self.assertEqual((self.state / cp.RECORD).read_bytes(), record_before)
