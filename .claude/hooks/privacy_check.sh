#!/usr/bin/env bash
# ==============================================================================
# PiliPlus-LemonTeaV: Keep Private Details Out of the Repository (Claude Code)
# ==============================================================================
# A PreToolUse hook for Bash (.claude/settings.json), running
# tool/privacy_check.sh on what a command is about to make public:
#
# * `git commit`: the changes it could add (--worktree), in the repository
#   the commit happens in (the command's `git -C`/`cd` target, else the tool
#   call's cwd, so a worktree checks its own), and the command's text (the
#   message), less the directory it names.
# * `gh pr|issue create|edit|comment|review|merge`, `gh release create|edit`
#   and write `gh api` calls (method other than GET/HEAD, or any
#   -f/-F/--raw-field/--field/--input flag): the command's text and any
#   --body-file/--notes-file/--input file it names, since these post straight
#   to the public repository. Read-only `gh api` queries pass.
#
# A match blocks the command (exit 2) and Claude sees why. Other harnesses get
# the commit check from .githooks/, and CI checks every pull request's lines,
# commit messages, title and description. Anything else passes untouched.
# ==============================================================================

set -u

input="$(cat)"
field() {
  printf '%s' "${input}" | python3 -c "import json, sys; d = json.load(sys.stdin); print($1)" 2>/dev/null
}
cmd="$(field 'd.get("tool_input", {}).get("command", "")')" || exit 0
cwd="$(field 'd.get("cwd", "")')"

# Return 0 if any `gh api` invocation in cmd can write (method other than
# GET/HEAD case-insensitively, or -f/-F/--raw-field/--field/--input).
# Fails closed (returns 0) when a candidate `gh api` segment cannot be parsed.
gh_api_is_write() {
  python3 -c '
import os, re, shlex, sys

cmd = sys.stdin.read()
ENV_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
SHORT_VALUE_FLAGS = set("Hqtp")
LONG_VALUE_FLAGS = {"--header", "--jq", "--template", "--preview", "--cache", "--hostname"}
WRITE_LONG_FLAGS = {"--raw-field", "--field", "--input"}

def extract_segments(text):
    segments = []
    buf = []
    in_single = False
    in_double = False
    escaped = False
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        if in_single:
            buf.append(ch)
            if ch == "\x27":
                in_single = False
        elif escaped:
            buf.append(ch)
            escaped = False
        elif in_double:
            if ch == "\\" and i + 1 < n:
                buf.append(ch)
                buf.append(text[i + 1])
                i += 2
                continue
            if ch == "$" and i + 1 < n and text[i + 1] == "(":
                depth = 1
                j = i + 2
                while j < n and depth > 0:
                    if text[j] == "\\":
                        j += 2
                        continue
                    if text[j] == "(":
                        depth += 1
                    elif text[j] == ")":
                        depth -= 1
                    j += 1
                inner = text[i + 2:j - 1] if depth == 0 else text[i + 2:]
                segments.extend(extract_segments(inner))
                buf.append(text[i:j])
                i = j
                continue
            if ch == "`":
                j = i + 1
                while j < n and text[j] != "`":
                    if text[j] == "\\":
                        j += 2
                        continue
                    j += 1
                inner = text[i + 1:j]
                segments.extend(extract_segments(inner))
                buf.append(text[i:j + 1])
                i = j + 1
                continue
            buf.append(ch)
            if ch == "\"":
                in_double = False
        else:
            if ch == "\\":
                buf.append(ch)
                escaped = True
            elif ch == "\x27":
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

def segment_is_write_gh_api(seg):
    try:
        tokens = shlex.split(seg, posix=True)
    except ValueError:
        return bool(re.search(r"\bgh\s+api\b", seg))
    i = 0
    while i < len(tokens) and ENV_RE.match(tokens[i]):
        i += 1
    tokens = tokens[i:]
    if len(tokens) < 2 or os.path.basename(tokens[0]) != "gh" or tokens[1] != "api":
        return False
    j = 2
    while j < len(tokens):
        tok = tokens[j]
        if tok == "--":
            break
        if tok in WRITE_LONG_FLAGS or tok.startswith(("--raw-field=", "--field=", "--input=")):
            return True
        if tok == "--method":
            if j + 1 >= len(tokens):
                return True
            if tokens[j + 1].upper() not in ("GET", "HEAD"):
                return True
            j += 2
            continue
        if tok.startswith("--method="):
            if tok.split("=", 1)[1].upper() not in ("GET", "HEAD"):
                return True
            j += 1
            continue
        if tok in LONG_VALUE_FLAGS:
            j += 2
            continue
        if tok.startswith("-") and not tok.startswith("--") and len(tok) > 1:
            k = 1
            while k < len(tok):
                c = tok[k]
                if c in ("f", "F"):
                    return True
                if c == "X":
                    if k + 1 < len(tok):
                        method = tok[k + 1:]
                    else:
                        if j + 1 >= len(tokens):
                            return True
                        method = tokens[j + 1]
                        j += 1
                    if method.upper() not in ("GET", "HEAD"):
                        return True
                    break
                if c in SHORT_VALUE_FLAGS:
                    if k + 1 >= len(tok):
                        j += 1
                    break
                k += 1
        j += 1
    return False

for seg in extract_segments(cmd):
    if segment_is_write_gh_api(seg):
        sys.exit(0)
sys.exit(1)
' <<< "${cmd}"
}

# Only where a command starts (a line's start, or after ; & && | || or (),
# not where the words sit inside other text, such as a file being written.
start='(^|[;&|(]|&&|\|\|)[[:space:]]*'
env_prefix='([A-Za-z_][A-Za-z0-9_]*=[^ ;&|]+[[:space:]]+)*'
git_flag='(-C[[:space:]]+[^ ;&|]+|-c[[:space:]]+[^ ;&|]+|--no-pager|--git-dir[= ][^ ;&|]+|--work-tree[= ][^ ;&|]+)'
if printf '%s\n' "${cmd}" | grep -Eq -- "${start}${env_prefix}git([[:space:]]+${git_flag})*[[:space:]]+commit"; then
  mode=commit
elif printf '%s\n' "${cmd}" | grep -Eq -- \
  "${start}${env_prefix}gh[[:space:]]+(pr[[:space:]]+(create|edit|comment|review|merge)|issue[[:space:]]+(create|edit|comment)|release[[:space:]]+(create|edit))( |$)"; then
  mode=post
elif printf '%s\n' "${cmd}" | grep -Eq -- "${start}${env_prefix}gh[[:space:]]+api( |$)" && gh_api_is_write; then
  mode=post
else
  exit 0
fi

dir="${cwd:-${CLAUDE_PROJECT_DIR:-.}}"
msg_text="${cmd}"
target="$(printf '%s\n' "${cmd}" | sed -nE 's/.*git( [^ ;&|]+)* -C ([^ ;&|]+) .*commit.*/\2/p; s/^cd ([^ ;&|]+) *(&&|;).*/\1/p' | head -n 1)"
if [[ -n "${target}" ]]; then
  msg_text="${cmd//"${target}"/<dir>}"
  target="${target/#\~/${HOME}}"
  [[ "${target}" == /* ]] || target="${dir}/${target}"
  dir="${target}"
fi
cd "${dir}" 2>/dev/null || cd "${cwd:-${CLAUDE_PROJECT_DIR:-.}}" 2>/dev/null || exit 0
top="$(git rev-parse --show-toplevel 2>/dev/null)" || exit 0
check="${top}/tool/privacy_check.sh"
[[ -x "${check}" ]] || check="${CLAUDE_PROJECT_DIR:-.}/tool/privacy_check.sh"
[[ -x "${check}" ]] || exit 0

msg="$(mktemp)"
file_body="$(mktemp)"
trap 'rm -f "${msg}" "${file_body}"' EXIT

status=0
if [[ "${mode}" == commit ]]; then
  git rev-parse --verify -q HEAD >/dev/null && { "${check}" --worktree || status=1; }
  while IFS= read -r tok; do
    [[ -z "${tok}" ]] && continue
    f="${tok}"
    f="${f%\"}"; f="${f#\"}"; f="${f%\'}"; f="${f#\'}"
    f="${f/#\~/${HOME}}"
    [[ "${f}" == /* ]] || f="${dir}/${f}"
    if [[ -f "${f}" ]]; then
      cat "${f}" >>"${file_body}"
      printf '\n' >>"${file_body}"
      msg_text="${msg_text//"${tok}"/<file>}"
    fi
  done < <(printf '%s\n' "${cmd}" | grep -oE -- '(^|[[:space:]])(--file[ =]|-F[ =]?)("[^"]+"|'\''[^'\'']+'\''|[^ ;&|]+)' | sed -E 's/^[[:space:]]*(--file|-F)[ =]?//')
else
  # Files a gh command posts from: --body-file X, --notes-file X, --input X, -F X, -f X.
  while IFS= read -r tok; do
    [[ -z "${tok}" ]] && continue
    f="${tok}"
    if [[ "${f}" =~ ^[^=]+=@(.*)$ ]]; then
      f="${BASH_REMATCH[1]}"
    fi
    f="${f%\"}"; f="${f#\"}"; f="${f%\'}"; f="${f#\'}"
    f="${f/#\~/${HOME}}"
    [[ "${f}" == /* ]] || f="${dir}/${f}"
    if [[ -f "${f}" ]]; then
      cat "${f}" >>"${file_body}"
      printf '\n' >>"${file_body}"
      msg_text="${msg_text//"${tok}"/<file>}"
    fi
  done < <(printf '%s\n' "${cmd}" | grep -oE -- '(^|[[:space:]])(--body-file|--notes-file|--input|-F|-f)[ =]("[^"]+"|'\''[^'\'']+'\''|[^ ;&|]+)' | sed -E 's/^[[:space:]]*(--body-file|--notes-file|--input|-F|-f)[ =]//')
fi

printf '%s\n' "${msg_text}" >"${msg}"
cat "${file_body}" >>"${msg}"
if [[ "${mode}" == commit ]]; then
  "${check}" --message "${msg}" || status=1
else
  "${check}" --text "${msg}" || status=1
fi

if [[ "${status}" -ne 0 ]]; then
  echo "Blocked by .claude/hooks/privacy_check.sh. If a match is harmless, tell the user and let them run it themselves." >&2
  exit 2
fi
exit 0
