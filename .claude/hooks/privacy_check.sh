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

cannot_check() {
  echo "Privacy check failed. Check the hook input, working directory and scanner." >&2
  exit 2
}
input="$(cat)"
field() {
  printf '%s' "${input}" | python3 -c "import json, sys; d = json.load(sys.stdin); v = $1; isinstance(v, str) or sys.exit(2); print(v)" 2>/dev/null
}
cmd="$(field 'd["tool_input"]["command"]')" || cannot_check
cwd="$(field '"" if d.get("cwd") is None else d["cwd"]')" || cannot_check

# Print command starts for commit checks, or return 0 for API writes (method other than
# GET/HEAD case-insensitively, or -f/-F/--raw-field/--field/--input).
# Fails closed (returns 0) when a candidate `gh api` segment cannot be parsed.
inspect_segments() {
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
            # A quote in a standalone comment must not swallow the next command.
            if ch == "#" and not "".join(buf).strip():
                while i < n and text[i] != "\n":
                    i += 1
                continue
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
        return bool(re.search(r"\bgh\s+.*\bapi\b", seg))
    i = 0
    while i < len(tokens) and ENV_RE.match(tokens[i]):
        i += 1
    tokens = tokens[i:]
    if not tokens or os.path.basename(tokens[0]) != "gh":
        return False
    tokens = tokens[1:]
    while tokens and (tokens[0] == "--repo" or tokens[0].startswith(("-R", "--repo="))):
        tokens = tokens[2:] if tokens[0] in ("-R", "--repo") else tokens[1:]
    if tokens[:1] != ["api"]:
        return False
    j = 1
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
    if sys.argv[1] == "starts":
        print(seg.split("\n", 1)[0])
    elif sys.argv[1] == "attached":
        # Only complete shell tokens can name attached files. Ignore prose.
        words = shlex.split(seg)
        while words and ENV_RE.match(words[0]):
            words.pop(0)
        if words[:1] != ["gh"]:
            continue
        for word in words[1:]:
            if word.startswith("-F") and len(word) > 2 and not word.startswith("-F="):
                if "\n" in word:
                    sys.exit(2)
                print(word)
    elif segment_is_write_gh_api(seg):
        sys.exit(0)
sys.exit(1 if sys.argv[1] == "api" else 0)
' "$1" <<< "${cmd}"
}

# Only where a command starts (a line's start, or after ; & && | || or (),
# not where the words sit inside other text, such as a file being written.
start='(^|[;&|(]|&&|\|\|)[[:space:]]*'
env_prefix='([A-Za-z_][A-Za-z0-9_]*=[^ ;&|]+[[:space:]]+)*'
# Repository options may precede the subcommand or its verb.
repo_flags='[[:space:]]+((-R[[:space:]]*|--repo(=|[[:space:]]+))[^[:space:];&|]+[[:space:]]+)*'
gh_start="${start}${env_prefix}gh${repo_flags}"
arg='("[^"]+"|'\''[^'\'']+'\''|[^ ;&|]+)'
git_flag="(-C[[:space:]]+${arg}|-c[[:space:]]+[^ ;&|]+|--no-pager|--git-dir[= ][^ ;&|]+|--work-tree[= ][^ ;&|]+)"
# Limit -C lookup to the command prefix, never the message or post body.
commit_prefix=''
if [[ "${cmd}" == *git*commit* ]]; then
  starts="$(inspect_segments starts)" || cannot_check
  commit_prefix="$(printf '%s\n' "${starts}" | grep -Eo -- "^${env_prefix}git([[:space:]]+${git_flag})*[[:space:]]+commit" | head -n 1)"
fi
if [[ -n "${commit_prefix}" ]]; then
  mode=commit
elif printf '%s\n' "${cmd}" | grep -Eq -- \
  "${gh_start}(pr${repo_flags}(create|edit|comment|review|merge)|issue${repo_flags}(create|edit|comment)|release${repo_flags}(create|edit))([[:space:]]|$)"; then
  mode=post
elif printf '%s\n' "${cmd}" | grep -Eq -- "${gh_start}api([[:space:]]|$)" && inspect_segments api; then
  mode=post
else
  exit 0
fi

dir="${cwd:-${CLAUDE_PROJECT_DIR:-.}}"
msg_text="${cmd}"
# Only a leading cd changes where a relative file is found.
cd_target="$(printf '%s\n' "${cmd}" | sed -nE "/^[[:space:]]*(#.*)?$/d; s/^[[:space:]]*cd[[:space:]]+${arg}[[:space:]]*(&&|;).*/\1/p; q")"
git_target="$(printf '%s\n' "${commit_prefix}" | sed -nE "s/.*[[:space:]]-C[[:space:]]+${arg}[[:space:]]+.*/\1/p")"
for target in "${cd_target}" "${git_target}"; do
  [[ -n "${target}" ]] || continue
  msg_text="${msg_text/"${target}"/<dir>}"
  target="${target%\"}"; target="${target#\"}"; target="${target%\'}"; target="${target#\'}"
  target="${target/#\~/${HOME}}"
  [[ "${target}" == /* ]] || target="${dir}/${target}"
  dir="${target}"
done
# Posts can originate outside Git. Always use the hook checkout's scanner.
root="$(cd "$(dirname "$0")/../.." && pwd)" || cannot_check
check="${root}/tool/privacy_check.sh"
[[ -x "${check}" ]] || cannot_check
cd "${dir}" 2>/dev/null || cannot_check
dir="$PWD"

msg="$(mktemp)"
file_body="$(mktemp)"
trap 'rm -f "${msg}" "${file_body}"' EXIT

# Reject signing files before reading them or reporting any matched content.
append_file() {
  python3 -c '
import os, sys
paths = (os.path.abspath(sys.argv[1]), os.path.realpath(sys.argv[1]))
if any(p.lower().endswith(("/android/key.properties", ".jks", ".keystore")) for p in paths):
    sys.exit(2)
' "$1" || cannot_check
  cat "$1" >>"${file_body}" || cannot_check
  printf '\n' >>"${file_body}"
}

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
      append_file "${f}"
      msg_text="${msg_text//"${tok}"/<file>}"
    fi
  done < <(printf '%s\n' "${cmd}" | grep -oE -- '(^|[[:space:]])(--file[ =]|-F[ =]?)("[^"]+"|'\''[^'\'']+'\''|[^ ;&|]+)' | sed -E 's/^[[:space:]]*(--file|-F)[ =]?//')
else
  post_file='(--body-file|--notes-file|--input|--field|-f|-F)(=|[[:space:]]+)'
  field_prefix='([^[:space:]=;&|]+=@)?'
  attached=''
  if [[ "${cmd}" == *-F* ]]; then
    attached="$(inspect_segments attached)" || cannot_check
  fi
  while IFS= read -r file_arg; do
    [[ -n "${file_arg}" ]] || continue
    f="$(printf '%s\n' "${file_arg}" | sed -E "s/^[[:space:]]*(${post_file}|-F)//")"
    if [[ "${f}" =~ ^[^=]+=@(.*)$ ]]; then
      f="${BASH_REMATCH[1]}"
    fi
    f="${f%\"}"; f="${f#\"}"; f="${f%\'}"; f="${f#\'}"
    f="${f/#\~/${HOME}}"
    path="${f}"
    [[ "${path}" == /* ]] || path="${dir}/${path}"
    if [[ -f "${path}" ]]; then
      append_file "${path}"
      # Keep attached -F text visible. It can also appear in public prose.
      if [[ "${f}" == /* && ! "${file_arg}" =~ ^[[:space:]]*-F[^=[:space:]] ]]; then
        msg_text="${msg_text/"${file_arg}"/ <file>}"
      fi
    fi
  done < <(printf '%s\n' "${cmd}" | grep -oE -- "(^|[[:space:]])${post_file}${field_prefix}${arg}"
           printf '%s\n' "${attached}")
fi

printf '%s\n' "${msg_text}" >"${msg}"
cat "${file_body}" >>"${msg}"
if [[ "${mode}" == commit ]]; then
  "${check}" --message "${msg}" || status=1
else
  (cd "${root}" && "${check}" --text "${msg}") || status=1
fi

if [[ "${status}" -ne 0 ]]; then
  echo "Blocked by .claude/hooks/privacy_check.sh. If a match is harmless, tell the user and let them run it themselves." >&2
  exit 2
fi
exit 0
