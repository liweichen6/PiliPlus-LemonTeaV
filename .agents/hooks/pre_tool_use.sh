#!/usr/bin/env bash
# Antigravity PreToolUse hook for PiliPlus-LemonTeaV.
# Reads camelCase JSON on stdin and always exits 0 with strict JSON on stdout:
#   {"decision": "deny"|"force_ask", "reason": "..."} or {}
set -u

script_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(cd "${script_dir}/../.." && pwd)"

exec python3 -c '
import json
import os
import re
import shlex
import subprocess
import sys

REPO_ROOT = sys.argv[1]

SECRET_PATH_RE = re.compile(
    r"(^|/)(android/key\.properties|[^/\s\"\x27]+\.(jks|keystore))(\s|$|[\"\x27`])",
    re.IGNORECASE,
)
ENV_ASSIGN_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
READERS = {
    "cat", "head", "tail", "less", "more", "sed", "awk",
    "cp", "mv", "base64", "xxd", "od", "strings", "pbcopy", "tee",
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


def emit(obj):
    sys.stdout.write(json.dumps(obj) + "\n")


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
            if ch == "'\''":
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
            elif ch == "'\''":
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

    if len(pos) >= 2:
        for refspec in pos[1:]:
            cleaned = refspec.strip().strip("\"\x27")
            dest = cleaned.rsplit(":", 1)[-1] if ":" in cleaned else cleaned
            dest = dest.lstrip("+")
            if dest in ("main", "refs/heads/main"):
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


def check_gh(tokens):
    if len(tokens) < 2:
        return None
    group = tokens[1]
    sub = tokens[2] if len(tokens) >= 3 else ""
    if group == "workflow" and sub == "run":
        return ("force_ask", "gh workflow run requires confirmation.")
    if group == "release" and sub in ("create", "edit", "delete", "delete-asset", "upload", "download"):
        return ("force_ask", f"gh release {sub} requires confirmation.")
    return None


def check_privacy(cmd, cwd):
    hook = os.path.join(REPO_ROOT, ".claude", "hooks", "privacy_check.sh")
    if not (os.path.isfile(hook) and os.access(hook, os.X_OK)):
        return None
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


def main():
    raw = sys.stdin.read()
    if not raw.strip():
        emit({})
        return
    data = json.loads(raw)
    if not isinstance(data, dict):
        emit({})
        return

    tool_call = data.get("toolCall")
    if not isinstance(tool_call, dict):
        emit({})
        return
    tool_name = str(tool_call.get("name") or "")
    args = tool_call.get("args")
    if not isinstance(args, dict):
        args = {}

    cwd = str(data.get("cwd") or "")
    effective_cwd = cwd
    if not effective_cwd:
        ws = data.get("workspacePaths")
        if isinstance(ws, list) and ws and isinstance(ws[0], str) and os.path.isdir(ws[0]):
            effective_cwd = ws[0]
        else:
            effective_cwd = REPO_ROOT

    if tool_name in ("read_file", "view_file"):
        for key in ("Path", "AbsolutePath", "path", "file_path"):
            val = args.get(key)
            if isinstance(val, str) and SECRET_PATH_RE.search(val):
                emit({
                    "decision": "deny",
                    "reason": "Reading android/key.properties, *.jks, or *.keystore is blocked.",
                })
                return
        emit({})
        return

    if tool_name != "run_command":
        emit({})
        return

    cmd = args.get("CommandLine")
    if not isinstance(cmd, str) or not cmd.strip():
        emit({})
        return

    ask_reason = None
    track_dir = effective_cwd
    tracked_serial = os.environ.get("ANDROID_SERIAL", "")

    for seg in split_segments(cmd):
        raw_tokens = tokenize(seg)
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

        if prog == "git":
            deny_reason = check_git_push(tokens, track_dir)
            if deny_reason:
                emit({"decision": "deny", "reason": deny_reason})
                return
        elif prog == "adb":
            effective_serial = seg_env.get("ANDROID_SERIAL", tracked_serial)
            res = check_adb(tokens, effective_serial)
            if res:
                dec, reason = res
                if dec == "deny":
                    emit({"decision": "deny", "reason": reason})
                    return
                if ask_reason is None:
                    ask_reason = reason
        elif prog == "gh":
            res = check_gh(tokens)
            if res:
                dec, reason = res
                if ask_reason is None:
                    ask_reason = reason
        elif prog in READERS:
            for tok in tokens[1:]:
                stripped = tok.lstrip("<>")
                if SECRET_PATH_RE.search(stripped) or SECRET_PATH_RE.search(tok):
                    emit({
                        "decision": "deny",
                        "reason": "Reading android/key.properties, *.jks, or *.keystore via shell is blocked.",
                    })
                    return

    privacy_reason = check_privacy(cmd, cwd or effective_cwd)
    if privacy_reason:
        emit({"decision": "deny", "reason": privacy_reason})
        return

    if ask_reason:
        emit({"decision": "force_ask", "reason": ask_reason})
        return

    emit({})


try:
    main()
except Exception:
    emit({})
' "${repo_root}"
exit 0
