"""Shared command policy with Antigravity and Codex PreToolUse adapters."""
import importlib.util
import json
import os
import re
import subprocess
import sys

HOOKS_DIR = os.path.dirname(os.path.realpath(__file__))
REPO_ROOT = os.path.dirname(os.path.dirname(HOOKS_DIR))

_POLICY_ERROR = None
command_policy = None
try:
    _policy_path = os.path.join(HOOKS_DIR, "command_policy.py")
    _mod_name = f"_piliplus_command_policy_{os.getpid()}"
    _spec = importlib.util.spec_from_file_location(_mod_name, _policy_path)
    if _spec is None or _spec.loader is None:
        raise ImportError("Unable to load command_policy.py")
    _mod = importlib.util.module_from_spec(_spec)
    _prev_dont_write = sys.dont_write_bytecode
    sys.dont_write_bytecode = True
    try:
        sys.modules[_mod_name] = _mod
        _spec.loader.exec_module(_mod)
    finally:
        sys.modules.pop(_mod_name, None)
        sys.dont_write_bytecode = _prev_dont_write
    command_policy = _mod
except Exception as exc:
    _POLICY_ERROR = f"Failed to load command_policy.py: {exc}"

SECRET_PATH_RE = re.compile(
    r"(^|/)(android/key\.properties|[^/\s\"\x27]+\.(jks|keystore))(\s|$|[\"\x27`])",
    re.IGNORECASE,
)
ENV_ASSIGN_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
READERS = {
    "cat", "head", "tail", "less", "more", "sed", "awk",
    "cp", "mv", "base64", "xxd", "od", "strings", "pbcopy", "tee", "grep", "rg", "cut", "sort", "dd",
}
PUSH_VALUE_FLAGS = {"-o", "--push-option", "--repo", "--receive-pack", "--exec"}
ADB_VALUE_FLAGS = {"-s", "-t", "-H", "-P", "-L"}
SETTINGS_PUT_RE = re.compile(r"(?:^|[;&|]\s*|\b)settings\s+put(?:\s|$)")
INPUT_SOURCES = {
    "touchscreen", "trackball", "joystick", "dpad", "mouse",
    "keyboard", "gamepad", "touchpad", "stylus", "touchnavigation",
    "rotaryencoder",
}
INPUT_SWIPE_RE = re.compile(
    r"(?:^|[;&|]\s*|\b)input(?:\s+(?:touchscreen|trackball|joystick|dpad|mouse|keyboard|gamepad|touchpad|stylus|touchnavigation|rotaryencoder))?\s+swipe(?:\s|$)"
)
PM_DESTRUCTIVE_RE = re.compile(r"(?:^|[;&|]\s*|\b)pm\s+(?:uninstall|clear)(?:\s|$)")
REBOOT_CMD_RE = re.compile(r"(?:^|[;&|]\s*)reboot(?:\s|$)")


def skip_env_prefix(tokens):
    i = 0
    while i < len(tokens) and ENV_ASSIGN_RE.match(tokens[i]):
        i += 1
    return tokens[i:]


def _is_secret_path(path_str, base_dir=""):
    if not path_str:
        return False
    candidates = [path_str, os.path.normpath(path_str)]
    expanded = os.path.expanduser(path_str)
    resolved = command_policy.resolve_dir(base_dir, expanded) if base_dir else os.path.normpath(expanded)
    candidates.extend((resolved, os.path.normpath(resolved)))
    try:
        candidates.append(os.path.realpath(resolved))
    except OSError:
        pass
    return any(SECRET_PATH_RE.search(c) for c in candidates if c)


def _token_secret_candidates(tok):
    cands = [tok]
    rhs = tok.split("=", 1)[-1].lstrip("@")
    cands.append(rhs)
    if tok.startswith("-") and not tok.startswith("--") and len(tok) > 2:
        attached = tok[2:].lstrip("=@")
        cands.append(attached)
        if "=" in attached:
            cands.append(attached.split("=", 1)[-1].lstrip("@"))
    return cands


def current_git_branch(check_dir, git_dir=""):
    try:
        argv = ["git"]
        if git_dir:
            argv.extend(["--git-dir", git_dir])
        elif check_dir:
            argv.extend(["-C", check_dir])
        argv.extend(["branch", "--show-current"])
        proc = subprocess.run(
            argv,
            capture_output=True,
            text=True,
            timeout=5,
        )
        if proc.returncode == 0:
            return proc.stdout.strip()
    except Exception:
        pass
    return ""


def check_git_push(git_info, base_dir=""):
    if not isinstance(git_info, command_policy.GitCommand):
        git_info = command_policy.parse_git_command(git_info, base_dir)
    if git_info.unsupported_reason:
        return git_info.unsupported_reason
    if git_info.subcmd != "push":
        return None

    check_dir = git_info.repo_dir or base_dir
    sub_tokens = [t.value for t in git_info.subcmd_args]
    pos = []
    after_dd = False
    i = 0
    while i < len(sub_tokens):
        tok = sub_tokens[i]
        if not after_dd:
            if tok == "--":
                after_dd = True
                i += 1
                continue
            if tok in PUSH_VALUE_FLAGS:
                i += 2
                continue
            if tok.startswith("-"):
                i += 1
                continue
        pos.append(tok)
        i += 1

    if "--all" in sub_tokens or "--mirror" in sub_tokens or "--branches" in sub_tokens:
        return "Bulk pushes can publish main. Push a single feature branch."
    repo_flag = any(tok == "--repo" or tok.startswith("--repo=") for tok in sub_tokens)
    refs = pos if repo_flag else pos[1:]
    if refs:
        for refspec in refs:
            cleaned = refspec.strip().strip("\"\x27")
            dest = cleaned.rsplit(":", 1)[-1] if ":" in cleaned else cleaned
            dest = dest.lstrip("+")
            if dest == "HEAD" and current_git_branch(check_dir, git_info.git_dir) == "main":
                return "Pushing HEAD from main is blocked."
            if dest in ("main", "refs/heads/main", "", "*", "refs/heads/*"):
                return "Pushing directly to main is blocked (use a branch and pull request)."
    else:
        if current_git_branch(check_dir, git_info.git_dir) == "main":
            return "Pushing from branch main is blocked (use a feature branch and pull request)."
    return None


def check_adb_shell(shell_cmd, is_network_target=False):
    for subtoks in command_policy.split_shell_segments(shell_cmd):
        subtoks = skip_env_prefix(subtoks)
        if not subtoks or subtoks[0].startswith("#"):
            continue
        subname = os.path.basename(subtoks[0])
        if subname == "settings" and len(subtoks) >= 2 and subtoks[1] == "put":
            return ("deny", "Changing device settings via adb shell settings put is blocked.")
        if is_network_target and subname == "input" and (
            (len(subtoks) >= 2 and subtoks[1] == "swipe")
            or (len(subtoks) >= 3 and subtoks[1] in INPUT_SOURCES and subtoks[2] == "swipe")
        ):
            return ("deny", "Swiping on a network/TV device (ip:port) via adb shell input swipe is blocked (changes TV volume).")
        if subname == "pm" and len(subtoks) >= 2 and subtoks[1] in ("uninstall", "clear"):
            return ("force_ask", f"adb shell pm {subtoks[1]} requires confirmation.")
        if subname == "reboot":
            return ("force_ask", "adb shell reboot requires confirmation.")
    # Catch quoted wrappers such as su -c "settings put ...".
    if SETTINGS_PUT_RE.search(shell_cmd):
        return ("deny", "Changing device settings via adb shell settings put is blocked.")
    if is_network_target and INPUT_SWIPE_RE.search(shell_cmd):
        return ("deny", "Swiping on a network/TV device (ip:port) via adb shell input swipe is blocked (changes TV volume).")
    if PM_DESTRUCTIVE_RE.search(shell_cmd):
        return ("force_ask", "adb shell pm uninstall/clear requires confirmation.")
    if REBOOT_CMD_RE.search(shell_cmd):
        return ("force_ask", "adb shell reboot requires confirmation.")
    return None


def check_adb(tokens, effective_serial=""):
    explicit_usb = False
    target_serial = effective_serial
    i = 1
    while i < len(tokens):
        tok = tokens[i]
        if tok == "-d":
            explicit_usb = True
            target_serial = ""
            i += 1
            continue
        if tok == "-s" and i + 1 < len(tokens):
            target_serial = tokens[i + 1]
            explicit_usb = False
            i += 2
            continue
        if tok.startswith("-s") and len(tok) > 2:
            target_serial = tok[2:]
            explicit_usb = False
            i += 1
            continue
        if tok in ADB_VALUE_FLAGS:
            i += 2
            continue
        if tok.startswith("-"):
            i += 1
            continue
        break
    rest = tokens[i:]
    if not rest:
        return None
    sub = rest[0]
    if sub == "uninstall":
        return ("force_ask", "adb uninstall requires confirmation.")
    if sub == "reboot":
        return ("force_ask", "adb reboot requires confirmation.")
    if sub == "shell":
        is_network_target = bool(not explicit_usb and target_serial and ":" in target_serial)
        return check_adb_shell(" ".join(rest[1:]), is_network_target=is_network_target)
    return None


def check_gh(gh_info, base_dir=""):
    if not isinstance(gh_info, command_policy.GhCommand):
        gh_info = command_policy.parse_gh_command(gh_info, base_dir)
    if gh_info.unsupported_reason:
        return ("deny", gh_info.unsupported_reason)
    return gh_info.guard_action


def check_privacy(cmd, cwd):
    hook = os.path.join(REPO_ROOT, ".claude", "hooks", "privacy_check.sh")
    if not os.access(hook, os.X_OK):
        return "Missing privacy hook."
    env = os.environ.copy()
    env["CLAUDE_PROJECT_DIR"] = REPO_ROOT
    payload = json.dumps({"tool_input": {"command": cmd}, "cwd": cwd})
    try:
        proc = subprocess.run(
            [hook],
            input=payload,
            capture_output=True,
            text=True,
            env=env,
            timeout=15,
        )
    except Exception:
        return "privacy check failed or timed out"
    if proc.returncode != 0:
        reason = (proc.stderr or proc.stdout or "privacy check failed").strip()
        return reason
    return None


def codex_dispatch(cmd, cwd):
    """Match a single literal dispatch to this checkout's GitHub origin."""
    match = re.fullmatch(
        r"gh workflow run tv-(?:checks|release)\.yml --ref main --repo "
        r"github\.com/([A-Za-z0-9-]+)/PiliPlus-LemonTeaV", cmd,
    )
    if not match or not cwd or os.path.realpath(cwd) != REPO_ROOT:
        return False
    try:
        origin = subprocess.check_output(
            ["git", "remote", "get-url", "origin"], cwd=REPO_ROOT,
            text=True, timeout=3, stderr=subprocess.DEVNULL,
        ).strip()
    except (OSError, subprocess.SubprocessError):
        return False
    slug = match[1] + "/PiliPlus-LemonTeaV"
    return origin in {
        prefix + slug + suffix
        for prefix in ("https://github.com/", "git@github.com:", "ssh://git@github.com/")
        for suffix in ("", ".git")
    }


def check_tool(tool_name, args, cwd, *, codex=False):
    if _POLICY_ERROR is not None or command_policy is None:
        return {
            "decision": "deny",
            "reason": "Project guard policy module unavailable. Check .agents/hooks/command_policy.py.",
        }

    if tool_name == "apply_patch":
        paths = re.findall(r"^\*\*\* (?:(?:Update|Add|Delete) File|Move to): (.+)$",
                           args["command"], re.MULTILINE)
        if any(_is_secret_path(path.strip(), cwd) for path in paths):
            return {"decision": "deny", "reason": "Editing signing credentials is blocked."}
        return {}

    if tool_name in ("read_file", "view_file"):
        for key in ("Path", "AbsolutePath", "path", "file_path"):
            val = args.get(key)
            if isinstance(val, str) and _is_secret_path(val, cwd):
                return {
                    "decision": "deny",
                    "reason": "Reading android/key.properties, *.jks, or *.keystore is blocked.",
                }
        return {}

    if tool_name != "run_command":
        return {}

    if not isinstance(args, dict) or "CommandLine" not in args or not isinstance(args["CommandLine"], str):
        return {"decision": "deny", "reason": "Missing or invalid CommandLine for run_command."}
    cmd = args["CommandLine"]
    if not cmd.strip():
        return {}

    analysis = command_policy.analyze_command(cmd, cwd)

    # Block signing-credential file candidates before check_privacy can ever read them.
    for file_path in analysis.all_file_paths:
        if _is_secret_path(file_path):
            return {"decision": "deny", "reason": "Using signing credentials is blocked."}

    if analysis.outcome in (command_policy.UNSUPPORTED, command_policy.ERROR):
        return {
            "decision": "deny",
            "reason": analysis.reason or "Unsupported or invalid sensitive command.",
        }

    ask_reason = None
    tracked_serial = os.environ.get("ANDROID_SERIAL", "")
    serial_stack = []

    for parsed in analysis.commands:
        if parsed.scope_op == "push":
            serial_stack.append(tracked_serial)
            if "ANDROID_SERIAL" in parsed.seg_env:
                tracked_serial = parsed.seg_env["ANDROID_SERIAL"]
            continue
        if parsed.scope_op == "pop":
            if serial_stack:
                tracked_serial = serial_stack.pop()
            continue
        if parsed.is_lookup:
            continue
        if parsed.is_pure_env:
            if not parsed.in_subshell_or_bg and "ANDROID_SERIAL" in parsed.seg_env:
                new_serial = parsed.seg_env["ANDROID_SERIAL"]
                if not (parsed.in_conditional and ":" in tracked_serial and ":" not in new_serial):
                    tracked_serial = new_serial
            continue

        tokens = parsed.tokens
        if not tokens or tokens[0].startswith("#"):
            continue
        prog = parsed.prog

        for redir_tgt in parsed.redir_targets:
            if _is_secret_path(redir_tgt, parsed.effective_dir):
                return {"decision": "deny", "reason": "Using signing credentials is blocked."}

        if prog == "export":
            if not parsed.in_subshell_or_bg:
                for tok in tokens[1:]:
                    if tok.startswith("ANDROID_SERIAL="):
                        new_serial = tok.split("=", 1)[1]
                        if not (parsed.in_conditional and ":" in tracked_serial and ":" not in new_serial):
                            tracked_serial = new_serial
            continue
        if prog == "unset" and "ANDROID_SERIAL" in tokens[1:]:
            if not parsed.in_subshell_or_bg and not parsed.in_conditional:
                tracked_serial = ""
            continue

        # Block file arguments (including attached flags, dir-resolved paths, and redirections)
        # before the privacy scanner can read their contents.
        if prog in ("gh", "git"):
            target_dir = parsed.git_info.repo_dir if (prog == "git" and parsed.git_info) else parsed.effective_dir
            for tok in list(tokens[1:]) + list(parsed.redir_targets):
                if any(_is_secret_path(cand, target_dir) for cand in _token_secret_candidates(tok)):
                    return {"decision": "deny", "reason": "Using signing credentials is blocked."}

        if prog == "git":
            deny_reason = check_git_push(parsed.git_info or tokens, parsed.effective_dir)
            if deny_reason:
                return {"decision": "deny", "reason": deny_reason}
        elif prog == "adb":
            effective_serial = parsed.seg_env.get("ANDROID_SERIAL", tracked_serial)
            res = check_adb(tokens, effective_serial)
            if res:
                dec, reason = res
                if dec == "deny":
                    return {"decision": "deny", "reason": reason}
                if ask_reason is None:
                    ask_reason = reason
        elif prog == "gh":
            if codex and codex_dispatch(cmd, cwd):
                continue  # The whole command still goes through check_privacy below.
            res = check_gh(parsed.gh_info or tokens, parsed.effective_dir)
            if res:
                dec, reason = res
                if dec == "deny":
                    return {"decision": "deny", "reason": reason}
                if ask_reason is None:
                    ask_reason = reason
        elif prog in READERS:
            for tok in list(tokens[1:]) + list(parsed.redir_targets):
                stripped = tok.lstrip("<>").removeprefix("if=")
                if _is_secret_path(stripped, parsed.effective_dir) or _is_secret_path(tok, parsed.effective_dir):
                    return {
                        "decision": "deny",
                        "reason": "Reading android/key.properties, *.jks, or *.keystore via shell is blocked.",
                    }

    privacy_reason = check_privacy(cmd, cwd)
    if privacy_reason:
        return {"decision": "deny", "reason": privacy_reason}

    if ask_reason:
        return {"decision": "force_ask", "reason": ask_reason}

    return {}


def public_values(value):
    # Scan original strings. JSON escaping can hide paths after line breaks.
    if isinstance(value, dict):
        for item in value.values():
            yield from public_values(item)
    elif isinstance(value, list):
        for item in value:
            yield from public_values(item)
    else:
        yield str(value)


def check_github(operation, args):
    """Check public fields even when the connector never invokes gh."""
    if operation.startswith(("get_", "fetch", "search", "list_", "compare_")):
        if SECRET_PATH_RE.search(str(args.get("path", ""))):
            return {"decision": "deny", "reason": "Reading signing credentials is blocked."}
        return {}
    if operation in {
        "create_blob", "create_commit", "create_tree", "create_file", "update_file",
        "delete_file", "update_ref", "push_files", "create_or_update_file",
    }:
        return {"decision": "deny", "reason": "Use a local feature branch and commit so the Git privacy hooks run."}
    if "release" in operation or "workflow" in operation:
        return {"decision": "force_ask", "reason": "GitHub workflow and release actions require confirmation."}

    # Owner and repository identify the destination and may themselves be
    # denylisted. Keep them out of the scan, but check all nested review text.
    payload = {k: v for k, v in args.items() if k not in ("repository_full_name", "owner", "repo")}
    result = subprocess.run(
        [os.path.join(REPO_ROOT, "tool", "privacy_check.sh"), "--text", "/dev/stdin"],
        input="\n".join(public_values(payload)), cwd=REPO_ROOT,
        text=True, capture_output=True, timeout=15,
    )
    if result.returncode:
        return {"decision": "deny", "reason": "GitHub write failed the repository privacy check. Remove private details."}
    return {}


def evaluate(provider, data):
    if _POLICY_ERROR is not None or command_policy is None:
        return {
            "decision": "deny",
            "reason": "Project guard policy module unavailable. Check .agents/hooks/command_policy.py.",
        }

    cwd = data.get("cwd")
    if cwd is not None and not isinstance(cwd, str):
        raise ValueError("Invalid cwd")
    if provider == "antigravity":
        call = data["toolCall"]
        workspaces = data.get("workspacePaths")
        if not cwd and workspaces and os.path.isdir(workspaces[0]):
            cwd = workspaces[0]
        return check_tool(call["name"], call.get("args", {}), cwd or REPO_ROOT)

    tool = data["tool_name"]
    args = data["tool_input"]
    if tool == "Bash":
        if not isinstance(args, dict) or "command" not in args or not isinstance(args["command"], str):
            raise ValueError("Invalid command")
        return check_tool("run_command", {"CommandLine": args["command"]}, cwd or REPO_ROOT,
                          codex=provider == "codex" and bool(cwd))
    if tool.startswith("mcp__") and "github" in tool:
        return check_github(tool.split("github", 1)[1].lstrip("_"), args)
    return check_tool(tool, args, cwd or REPO_ROOT)


def main(provider):
    try:
        decision = evaluate(provider, json.load(sys.stdin))
    except Exception:
        decision = {"decision": "deny", "reason": "Project guard failed. Check the hook input and installation."}
    if provider == "codex" and decision:
        reason = decision["reason"]
        if decision["decision"] == "force_ask":
            # Codex does not support PreToolUse ask. Never pass it through.
            reason += " Stop here. Ask the user to perform this action manually if intended."
        decision = {"hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": reason,
        }}
    print(json.dumps(decision))


if __name__ == "__main__":
    main(sys.argv[1])
