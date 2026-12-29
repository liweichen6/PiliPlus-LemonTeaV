"""Check the installed hook commands and both generated role formats."""
import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class AgentConfig(unittest.TestCase):
    def test_codex_from_subdirectory(self):
        hooks = json.loads((ROOT / ".codex/hooks.json").read_text())["hooks"]
        cwd = ROOT / "docs"
        for event in ("SessionStart", "Stop", "Interrupt", "PreToolUse"):
            group, = hooks[event]
            hook, = group["hooks"]
            if event == "PreToolUse":
                for tool in ("Bash", "apply_patch", "mcp__codex_apps__github_create_pull_request"):
                    self.assertRegex(tool, group["matcher"])
            # The session fixtures must never point to live state, even on main.
            with tempfile.TemporaryDirectory() as empty:
                data = {"hook_event_name": event, "cwd": empty, "tool_name": "Bash",
                        "tool_input": {"command": "git push origin main"}}
                result = subprocess.run(["sh", "-c", hook["command"]], cwd=cwd,
                                        input=json.dumps(data), capture_output=True,
                                        text=True, timeout=hook["timeout"], check=True)
                output = json.loads(result.stdout)
                if event == "PreToolUse":
                    self.assertEqual(output["hookSpecificOutput"]["permissionDecision"], "deny")
                else:
                    self.assertEqual(output, {})

    def test_role_names_and_settings(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            (base / "tool").mkdir()
            sync = shutil.copy2(ROOT / "tool/agents_sync.sh", base / "tool")
            role = base / ".agents/agents/example"
            role.mkdir(parents=True)
            source = role / "agent.md"
            claude = role / "claude.yml"
            codex = role / "codex.json"
            template = "---\n{}description: Test\nmodel: source-only\n---\nBody"
            for names in ("", "name: other\n", "name: example\nname: example\n"):
                source.write_text(template.format(names))
                result = subprocess.run([sync], capture_output=True, text=True)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("name", result.stderr)

            source.write_text(template.format("name: example\n"))
            for path, value in ((claude, "name: example"), (codex, '{"name": "example"}')):
                path.write_text(value)
                result = subprocess.run([sync], capture_output=True, text=True)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(path.name, result.stderr)
                path.unlink()

            claude.write_text("model: claude-only\neffort: high\n")
            codex.write_text(json.dumps({"model": "codex-only", "model_reasoning_effort": "low"}))
            subprocess.run([sync], check=True)
            subprocess.run([sync, "--check"], check=True)
            self.assertEqual((base / ".claude/agents/example.md").read_text(),
                             "---\nname: example\ndescription: Test\nmodel: claude-only\neffort: high\n---\nBody")
            self.assertEqual((base / ".codex/agents/example.toml").read_text(),
                             'name = "example"\ndescription = "Test"\nmodel = "codex-only"\n'
                             'model_reasoning_effort = "low"\ndeveloper_instructions = """\nBody"""\n')

    def test_generated_roles(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            shutil.copytree(ROOT / ".agents/agents", base / ".agents/agents")
            (base / "tool").mkdir()
            sync = shutil.copy2(ROOT / "tool/agents_sync.sh", base / "tool")
            subprocess.run([sync], check=True)
            subprocess.run([sync, "--check"], check=True)
            for target in (".claude/agents/tv-worker.md", ".codex/agents/tv-worker.toml"):
                role = base / target
                original = role.read_bytes()
                role.write_text("stale")
                result = subprocess.run([sync, "--check"], capture_output=True, text=True)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(target, result.stderr)
                self.assertEqual(role.read_text(), "stale")
                role.write_bytes(original)

    def test_codex_toml(self):
        try:
            import tomllib
        except ImportError:
            try:
                from pip._vendor import tomli as tomllib
            except ImportError:
                self.skipTest("TOML parser unavailable on this Python before 3.11")
        for source in (ROOT / ".agents/agents").glob("*/agent.md"):
            name = source.parent.name
            role = tomllib.loads((ROOT / ".codex/agents" / (name + ".toml")).read_text())
            self.assertEqual(role["name"], name)
            self.assertEqual(role["developer_instructions"], source.read_text().split("\n---\n", 1)[1])
