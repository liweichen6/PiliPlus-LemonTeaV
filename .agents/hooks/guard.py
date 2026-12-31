"""Shared command policy with Antigravity and Codex PreToolUse adapters."""
import json
import os
import re
import shlex
import subprocess
import sys

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.realpath(__file__))))

SECRET_PATH_RE = re.compile(
    r"(^|/)(android/key\.properties|[^/\s\"\x27]+\.(jks|keystore))(\s|$|[\"\x27`])",
    re.IGNORECASE,
)
ENV_ASSIGN_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
READERS = {
    "cat", "head", "tail", "less", "more", "sed", "awk",
    "cp", "mv", "base64", "xxd", "od", "strings", "pbcopy", "tee", "grep", "rg", "cut", "sort", "dd",
}
GIT_VALUE_FLAGS = {
    "-C", "-c", "--git-dir", "--work-tree", "--namespace",
    "--exec-path", "--super-prefix", "--config-env",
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


def split_segments(cmd):
    segments = []
    buf = []
    in_single = False
    in_double = False
    escaped = False
    i = 0
    n = len(cmd)
    while i < n:
        ch = cmd[i]
        if in_single:
            buf.append(ch)
            if ch == "'":
                in_single = False
        elif escaped:
            buf.append(ch)
            escaped = False
        elif in_double:
            buf.append(ch)
            if ch == "\\":
                escaped = True
            elif ch == "\"":
                in_double = False
        else:
            if ch == "\\":
                buf.append(ch)
                escaped = True
            elif ch == "'":
                buf.append(ch)
                in_single = True
            elif ch == "\"":
                buf.append(ch)
                in_double = True
            elif ch in ";|\n()`":
                seg = "".join(buf).strip()
                if seg:
                    segments.append(seg)
                buf = []
            elif ch == "&":
                prev = buf[-1] if buf else ""
                if prev in (">", "<"):
                    buf.append(ch)
                else:
                    seg = "".join(buf).strip()
                    if seg:
                        segments.append(seg)
                    buf = []
            else:
                buf.append(ch)
        i += 1
    seg = "".join(buf).strip()
    if seg:
        segments.append(seg)
    return segments


def tokenize(segment):
    try:
        return shlex.split(segment, posix=True)
    except ValueError:
        return segment.split()


def skip_env_prefix(tokens):
    i = 0
    while i < len(tokens) and ENV_ASSIGN_RE.match(tokens[i]):
        i += 1
    return tokens[i:]


def resolve_dir(base, target):
    expanded = os.path.expanduser(target)
    if os.path.isabs(expanded):
        return expanded
    return os.path.join(base, expanded)


def current_git_branch(check_dir):
    try:
        proc = subprocess.run(
            ["git", "-C", check_dir, "branch", "--show-current"],
            capture_output=True,
            text=True,
            timeout=5,
        )
        if proc.returncode == 0:
            return proc.stdout.strip()
    except Exception:
        pass
    return ""


def check_git_push(tokens, base_dir):
    check_dir = base_dir
    i = 1
    subcmd = ""
    while i < len(tokens):
        tok = tokens[i]
        if tok == "--":
            i += 1
            break
        if tok == "-C":
            if i + 1 < len(tokens):
                check_dir = resolve_dir(check_dir, tokens[i + 1])
                i += 2
                continue
            i += 1
            continue
        if tok.startswith("-C") and len(tok) > 2:
            check_dir = resolve_dir(check_dir, tok[2:])
            i += 1
            continue
        if tok in GIT_VALUE_FLAGS:
            i += 2
            continue
        if tok.startswith("-"):
            i += 1
            continue
        subcmd = tok
        i += 1
        break

    if subcmd != "push":
        return None

    pos = []
    after_dd = False
    while i < len(tokens):
        tok = tokens[i]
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

    if "--all" in tokens or "--mirror" in tokens or "--branches" in tokens:
        return "Bulk pushes can publish main. Push a single feature branch."
    repo_flag = any(tok == "--repo" or tok.startswith("--repo=") for tok in tokens)
    refs = pos if repo_flag else pos[1:]
    if refs:
        for refspec in refs:
            cleaned = refspec.strip().strip("\"\x27")
            dest = cleaned.rsplit(":", 1)[-1] if ":" in cleaned else cleaned
            dest = dest.lstrip("+")
            if dest == "HEAD" and current_git_branch(check_dir) == "main":
                return "Pushing HEAD from main is blocked."
            if dest in ("main", "refs/heads/main", "", "*", "refs/heads/*"):
                return "Pushing directly to main is blocked (use a branch and pull request)."
    else:
        if current_git_branch(check_dir) == "main":
            return "Pushing from branch main is blocked (use a feature branch and pull request)."
    return None


def check_adb_shell(shell_cmd, is_network_target=False):
    for subseg in split_segments(shell_cmd):
        subtoks = skip_env_prefix(tokenize(subseg))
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


def gh_command(tokens, *, pattern=False):
    # gh accepts options before the group and between it and the verb.
    # Attached values (-Rowner/repo, --repo=owner/repo) take one token.
    args = iter(tokens[1:])
    words = []
    for arg in args:
        if (pattern and arg == "-p") or arg in {
            "-R", "--repo", "-r", "--ref", "-f", "--raw-field", "-F", "--field",
            "--discussion-category", "-n", "--notes", "--notes-file", "--notes-start-tag",
            "-A", "--archive",
            "--target", "--tag", "-t", "--title", "-D", "--dir", "-O", "--output", "--pattern",
        }:
            next(args, None)
        elif not arg.startswith("-"):
            words.append(arg)
            if len(words) == 2:
                break
    return tuple(words)


def check_gh(tokens):
    command = gh_command(tokens)
    # -p is a boolean for create/edit and takes a pattern for download.
    if "-p" in tokens and gh_command(tokens, pattern=True) == ("release", "download"):
        command = ("release", "download")
    if len(command) != 2:
        return None
    group, sub = command
    if group == "workflow" and sub == "run":
        return ("force_ask", "gh workflow run requires confirmation.")
    if group == "release" and sub in ("create", "edit", "delete", "delete-asset", "upload", "download"):
        return ("force_ask", f"gh release {sub} requires confirmation.")
    return None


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


def signing_path(path):
    return bool(SECRET_PATH_RE.search(path)) or path.lower().endswith((".jks", ".keystore"))


def check_tool(tool_name, args, cwd, *, codex=False):
    if tool_name == "apply_patch":
        paths = re.findall(r"^\*\*\* (?:(?:Update|Add|Delete) File|Move to): (.+)$",
                           args["command"], re.MULTILINE)
        if any(signing_path(os.path.normpath(path.strip())) for path in paths):
            return {"decision": "deny", "reason": "Editing signing credentials is blocked."}
        return {}

    if tool_name in ("read_file", "view_file", "edit_file", "write_file"):
        keys = ("Path", "AbsolutePath", "TargetFile", "path", "file_path",
                "absolute_path", "target_file")
        paths = [args[key] for key in keys if key in args]
        if not paths or any(not isinstance(path, str) or not path.strip() for path in paths):
            return {"decision": "deny", "reason": "Cannot verify file path."}
        for path in paths:
            target = os.path.join(cwd, path)
            for candidate in (path, os.path.normpath(target), os.path.realpath(target)):
                if signing_path(candidate):
                    return {"decision": "deny", "reason": "Access to signing credentials is blocked."}
        return {}

    if tool_name != "run_command":
        return {}

    cmd = args.get("CommandLine")
    if not isinstance(cmd, str) or not cmd.strip():
        return {}

    ask_reason = None
    track_dir = cwd
    tracked_serial = os.environ.get("ANDROID_SERIAL", "")

    for seg in split_segments(cmd):
        raw_tokens = tokenize(seg)
        if raw_tokens and os.path.basename(raw_tokens[0]) in ("env", "command", "exec"):
            raw_tokens = raw_tokens[1:]
        seg_env = {}
        i = 0
        while i < len(raw_tokens) and ENV_ASSIGN_RE.match(raw_tokens[i]):
            k, v = raw_tokens[i].split("=", 1)
            seg_env[k] = v
            i += 1
        tokens = raw_tokens[i:]
        if not tokens:
            if "ANDROID_SERIAL" in seg_env:
                tracked_serial = seg_env["ANDROID_SERIAL"]
            continue
        if tokens[0].startswith("#"):
            continue
        prog = os.path.basename(tokens[0])

        if prog == "export":
            for tok in tokens[1:]:
                if tok.startswith("ANDROID_SERIAL="):
                    tracked_serial = tok.split("=", 1)[1]
            continue
        if prog == "unset" and "ANDROID_SERIAL" in tokens[1:]:
            tracked_serial = ""
            continue

        if prog == "cd" and len(tokens) == 2 and tokens[1] != "-":
            track_dir = resolve_dir(track_dir, tokens[1])
            continue

        # Block file arguments before the privacy scanner can read their contents.
        if prog in ("gh", "git"):
            for tok in tokens[1:]:
                path = tok.removeprefix("-F").split("=", 1)[-1].lstrip("@")
                if signing_path(os.path.normpath(path)):
                    return {"decision": "deny", "reason": "Using signing credentials is blocked."}

        if prog == "git":
            deny_reason = check_git_push(tokens, track_dir)
            if deny_reason:
                return {"decision": "deny", "reason": deny_reason}
        elif prog == "adb":
            effective_serial = seg_env.get("ANDROID_SERIAL", tracked_serial)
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
            res = check_gh(tokens)
            if res:
                dec, reason = res
                if ask_reason is None:
                    ask_reason = reason
        elif prog in READERS:
            for tok in tokens[1:]:
                stripped = os.path.normpath(tok.lstrip("<>").removeprefix("if="))
                if signing_path(stripped) or signing_path(tok):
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
        if signing_path(str(args.get("path", ""))):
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
    cwd = data.get("cwd")
    if provider == "antigravity":
        call = data["toolCall"]
        workspaces = data.get("workspacePaths")
        if not cwd and workspaces and os.path.isdir(workspaces[0]):
            cwd = workspaces[0]
        return check_tool(call["name"], call.get("args", {}), cwd or REPO_ROOT)

    tool = data["tool_name"]
    args = data["tool_input"]
    if tool == "Bash":
        if not isinstance(args["command"], str):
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
