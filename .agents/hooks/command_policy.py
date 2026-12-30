"""Shared shell command classifier for privacy and guard hooks.

Dependency-free Python 3.9+ stdlib module. Never executes or evaluates any
inspected command. Used directly by `.agents/hooks/guard.py` and via
`--hook-json` (with optional `--emit-dir`) by `.claude/hooks/privacy_check.sh`.
"""
import argparse
import json
import os
import re
import sys
from typing import Any, Dict, List, NamedTuple, Optional, Tuple

NO_SCAN = "NO_SCAN"
SCAN_COMMIT = "SCAN_COMMIT"
SCAN_POST = "SCAN_POST"
UNSUPPORTED = "UNSUPPORTED"
ERROR = "ERROR"
OUTCOMES = (NO_SCAN, SCAN_COMMIT, SCAN_POST, UNSUPPORTED, ERROR)

_UNMAPPABLE = object()

ENV_ASSIGN_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
SENSITIVE_GIT_RE = re.compile(r"(?:^|[^A-Za-z0-9_.-])git\b")
SENSITIVE_GIT_VERB_RE = re.compile(r"\b(?:commit|push)\b")
SENSITIVE_GH_RE = re.compile(r"(?:^|[^A-Za-z0-9_.-])gh\b")
SENSITIVE_GH_GROUP_RE = re.compile(r"\b(?:pr|issue|release|workflow|api)\b")

SHELL_PROGS = frozenset({"sh", "bash", "zsh", "dash", "ksh"})
SHELL_PREFIX_KEYWORDS = frozenset({
    "{", "!", "if", "then", "elif", "else", "do", "while", "until",
})
VAR_START_CHARS = frozenset(
    "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_{?*#@!$-"
)

GIT_GLOBAL_BOOL_FLAGS = frozenset({
    "-v", "--version", "-h", "--help", "--html-path", "--man-path", "--info-path",
    "-p", "--paginate", "-P", "--no-pager",
    "--no-replace-objects", "--no-lazy-fetch", "--bare",
    "--literal-pathspecs", "--glob-pathspecs", "--noglob-pathspecs", "--icase-pathspecs",
    "--no-optional-locks", "--no-advice",
})
GIT_GLOBAL_VALUE_LONG_FLAGS = frozenset({
    "--git-dir", "--work-tree", "--namespace", "--super-prefix",
    "--config-env", "--attr-source", "--list-cmds",
})
GIT_GLOBAL_SHORT_BOOL = frozenset({"p", "P", "h", "v"})
GIT_GLOBAL_SHORT_VALUE = frozenset({"C", "c"})

# Only long flags that unconditionally consume a separate following argv token.
# Optional-value flags like `--untracked-files[=<mode>]` and `--gpg-sign[=<keyid>]`
# MUST NOT be listed here.
GIT_COMMIT_LONG_VALUE_FLAGS = frozenset({
    "--message", "--author", "--date", "--reuse-message", "--reedit-message",
    "--fixup", "--squash", "--cleanup", "--pathspec-from-file", "--trailer",
})
GIT_COMMIT_SHORT_VALUE = frozenset({"C", "c", "m"})
GIT_COMMIT_SHORT_OPTIONAL = frozenset({"S", "u"})

GH_SENSITIVE_GROUPS = frozenset({"pr", "issue", "release", "workflow", "api"})
GH_PRE_GROUP_VALUE_LONG = frozenset({"--repo", "--hostname"})
GH_PRE_GROUP_BOOL_LONG = frozenset({"--help", "--version"})

GH_POST_VERBS = {
    "pr": frozenset({"create", "edit", "comment", "review", "merge", "close", "reopen"}),
    "issue": frozenset({"create", "edit", "comment", "close", "reopen"}),
    "release": frozenset({"create", "edit"}),
    "workflow": frozenset(),
}
GH_GUARD_VERBS = {
    "workflow": frozenset({"run"}),
    "release": frozenset({"create", "edit", "delete", "delete-asset", "upload", "download"}),
    "pr": frozenset(),
    "issue": frozenset(),
}
GH_SENSITIVE_VERBS = {
    g: GH_POST_VERBS[g] | GH_GUARD_VERBS[g] for g in ("pr", "issue", "release", "workflow")
}

GH_MID_VALUE_LONG = frozenset({
    "--repo", "--hostname", "--ref", "--pattern", "--archive",
    "--target", "--tag", "--title", "--notes", "--notes-file",
    "--notes-start-tag", "--discussion-category", "--dir", "--output",
    "--raw-field", "--field", "--body", "--body-file", "--input", "--comment",
})
GH_MID_VALUE_SHORT = frozenset({"R", "r", "A", "t", "n", "D", "O", "f", "F", "b"})
GH_MID_BOOL_LONG = frozenset({
    "--help", "--prerelease", "--draft", "--latest", "--verify-tag",
    "--generate-notes", "--clobber", "--skip-existing", "--cleanup-tag",
    "--yes", "--web",
})
GH_MID_BOOL_SHORT = frozenset({"h", "p", "y", "w"})

GH_POST_FILE_LONG = frozenset({"--body-file", "--notes-file", "--input"})
GH_POST_VALUE_LONG = frozenset({
    "--repo", "--hostname", "--title", "--body", "--notes", "--notes-start-tag",
    "--base", "--head", "--template", "--subject", "--author-email",
    "--match-head-commit", "--target", "--tag", "--discussion-category",
    "--reason", "--ref", "--pattern", "--archive", "--dir", "--output",
    "--milestone", "--assignee", "--reviewer", "--project", "--label",
    "--add-assignee", "--remove-assignee", "--add-label", "--remove-label",
    "--add-project", "--remove-project", "--add-reviewer", "--remove-reviewer",
    "--attach", "--recover", "--blocked-by", "--blocking", "--parent", "--type",
    "--add-blocked-by", "--add-blocking", "--add-sub-issue",
    "--remove-blocked-by", "--remove-blocking", "--remove-sub-issue",
    "--duplicate-of",
})

# Exact per-(group, verb) short flag specs: (bool_short, value_short, file_short).
GH_POST_SHORT_SPECS = {
    ("pr", "create"): (frozenset("defwh"), frozenset("RaBbHlmprTt"), frozenset("F")),
    ("pr", "edit"): (frozenset("h"), frozenset("RBbmt"), frozenset("F")),
    ("pr", "comment"): (frozenset("ewh"), frozenset("Rb"), frozenset("F")),
    ("pr", "review"): (frozenset("acrh"), frozenset("Rb"), frozenset("F")),
    ("pr", "merge"): (frozenset("dmrsh"), frozenset("RAbt"), frozenset("F")),
    ("pr", "close"): (frozenset("dh"), frozenset("Rc"), frozenset()),
    ("pr", "reopen"): (frozenset("h"), frozenset("Rc"), frozenset()),
    ("issue", "create"): (frozenset("ewh"), frozenset("RablmpTt"), frozenset("F")),
    ("issue", "edit"): (frozenset("h"), frozenset("Rbmt"), frozenset("F")),
    ("issue", "comment"): (frozenset("ewh"), frozenset("Rb"), frozenset("F")),
    ("issue", "close"): (frozenset("h"), frozenset("Rcr"), frozenset()),
    ("issue", "reopen"): (frozenset("h"), frozenset("Rc"), frozenset()),
    ("release", "create"): (frozenset("dph"), frozenset("Rnt"), frozenset("F")),
    ("release", "edit"): (frozenset("h"), frozenset("Rnt"), frozenset("F")),
}

GH_API_LONG_VALUE_FLAGS = frozenset({
    "--header", "--jq", "--template", "--preview", "--cache", "--hostname",
})
GH_API_LONG_BOOL_FLAGS = frozenset({
    "--paginate", "--slurp", "--include", "--silent", "--verbose",
    "--allow-escape-sequences", "--help",
})
GH_API_SHORT_VALUE_FLAGS = frozenset({"H", "q", "t", "p"})
GH_API_SHORT_BOOL_FLAGS = frozenset({"i", "h"})

MAX_RECURSION_DEPTH = 8
MAX_ENV_S_DEPTH = 4


class Token(NamedTuple):
    value: str
    start: int
    end: int
    char_spans: List[Tuple[int, int]]
    has_subst: bool = False
    starts_quoted: bool = False
    is_redir_op: bool = False
    has_expansion: bool = False


class MaskSpan(NamedTuple):
    start: int
    end: int
    replacement: str


class FileCandidate(NamedTuple):
    path: str
    mask_span: Optional[MaskSpan]


class GitCommand(NamedTuple):
    subcmd: str = ""
    subcmd_index: int = -1
    subcmd_args: Tuple[Token, ...] = ()
    repo_dir: str = ""
    git_dir: str = ""
    work_tree: str = ""
    dir_spans: Tuple[MaskSpan, ...] = ()
    commit_files: Tuple[FileCandidate, ...] = ()
    unsupported_reason: str = ""


class GhCommand(NamedTuple):
    group: str = ""
    verb: str = ""
    is_post: bool = False
    guard_action: Optional[Tuple[str, str]] = None
    post_files: Tuple[FileCandidate, ...] = ()
    unsupported_reason: str = ""


class ParsedCommand(NamedTuple):
    prog: str = ""
    tokens: Tuple[str, ...] = ()
    raw_tokens: Tuple[Token, ...] = ()
    seg_env: Dict[str, str] = {}
    effective_dir: str = ""
    is_pure_env: bool = False
    is_lookup: bool = False
    git_info: Optional[GitCommand] = None
    gh_info: Optional[GhCommand] = None
    redir_targets: Tuple[str, ...] = ()
    scope_op: str = ""


class Analysis(NamedTuple):
    outcome: str = NO_SCAN
    needs_commit: bool = False
    needs_post: bool = False
    reason: str = ""
    masked_command: str = ""
    commit_targets: Tuple[Dict[str, str], ...] = ()
    commit_files: Tuple[str, ...] = ()
    post_files: Tuple[str, ...] = ()
    commands: Tuple[ParsedCommand, ...] = ()
    all_file_paths: Tuple[str, ...] = ()

    def to_dict(self) -> Dict[str, Any]:
        return {
            "outcome": self.outcome,
            "needs_commit": self.needs_commit,
            "needs_post": self.needs_post,
            "reason": self.reason,
            "masked_command": self.masked_command,
            "commit_targets": list(self.commit_targets),
            "commit_files": list(self.commit_files),
            "post_files": list(self.post_files),
        }


def resolve_dir(base, target):
    expanded = os.path.expanduser(target)
    if os.path.isabs(expanded) or not base:
        return os.path.normpath(expanded)
    return os.path.normpath(os.path.join(base, expanded))


def text_mentions_sensitive(text):
    if not text:
        return False
    if SENSITIVE_GIT_RE.search(text) and SENSITIVE_GIT_VERB_RE.search(text):
        return True
    if SENSITIVE_GH_RE.search(text) and (
        SENSITIVE_GH_GROUP_RE.search(text)
        or re.search(r"(?:^|[^A-Za-z0-9_.-])gh\s+(?:-R|--repo|--hostname|-)", text)
    ):
        return True
    return False


def _map_span(start, end, char_map):
    if char_map is _UNMAPPABLE:
        return None
    if char_map is None:
        return (start, end)
    if not char_map or start < 0 or end > len(char_map) or start >= end:
        return None
    s_pos, e_pos = char_map[start][0], char_map[end - 1][1]
    if s_pos < 0 or e_pos < s_pos:
        return None
    return (s_pos, e_pos)


def _slice_char_map(start, end, char_map):
    if char_map is _UNMAPPABLE:
        return _UNMAPPABLE
    if char_map is None:
        return [(idx, idx + 1) for idx in range(start, end)]
    return char_map[start:end]


def _child_char_map(tok):
    if (
        tok.start >= 0
        and len(tok.char_spans) == len(tok.value)
        and all(s >= 0 and e >= s for s, e in tok.char_spans)
    ):
        return tok.char_spans
    return _UNMAPPABLE


def _make_mask_span(tok, replacement):
    if tok.has_subst or tok.start < 0 or tok.end < tok.start:
        return None
    return MaskSpan(tok.start, tok.end, replacement)


def _split_key_at_file(val):
    if "=" not in val:
        return None
    key, rhs = val.split("=", 1)
    return (key, rhs[1:]) if (key and rhs.startswith("@")) else None


def _make_file_candidate(raw_path, base_dir, tok, replacement):
    if not raw_path or raw_path == "-":
        return None
    return FileCandidate(resolve_dir(base_dir, raw_path), _make_mask_span(tok, replacement))


def _unescape_backtick(text, base_spans, in_double):
    chars = []
    spans = [] if base_spans is not _UNMAPPABLE else _UNMAPPABLE
    escapable = {"$", "`", "\\", '"'} if in_double else {"$", "`", "\\"}
    i, n = 0, len(text)
    while i < n:
        if text[i] == "\\" and i + 1 < n and text[i + 1] in escapable:
            chars.append(text[i + 1])
            if spans is not _UNMAPPABLE:
                spans.append((base_spans[i][0], base_spans[i + 1][1]))
            i += 2
        else:
            chars.append(text[i])
            if spans is not _UNMAPPABLE:
                spans.append(base_spans[i])
            i += 1
    return "".join(chars), spans


def _parse_heredoc_delim(text, pos):
    n = len(text)
    while pos < n and text[pos] in " \t":
        pos += 1
    if pos >= n or text[pos] in "\n;|&<>()":
        return (None, False, pos)
    chars, quoted = [], False
    while pos < n and text[pos] not in " \t\n;|&<>()":
        ch = text[pos]
        if ch == "'":
            quoted = True
            pos += 1
            while pos < n and text[pos] != "'":
                chars.append(text[pos])
                pos += 1
            pos += 1 if pos < n else 0
        elif ch == '"':
            quoted = True
            pos += 1
            while pos < n and text[pos] != '"':
                if text[pos] == "\\" and pos + 1 < n:
                    chars.append(text[pos + 1])
                    pos += 2
                else:
                    chars.append(text[pos])
                    pos += 1
            pos += 1 if pos < n else 0
        elif ch == "\\" and pos + 1 < n:
            quoted = True
            chars.append(text[pos + 1])
            pos += 2
        else:
            chars.append(ch)
            pos += 1
    return ("".join(chars), quoted, pos) if chars else (None, False, pos)


def _consume_heredocs(text, pos, pending):
    n = len(text)
    unquoted_bodies = []
    for delim, strip_tabs, quoted in pending:
        body_start = pos
        found = False
        while pos < n:
            nl = text.find("\n", pos)
            line, next_pos = (text[pos:], n) if nl == -1 else (text[pos:nl], nl + 1)
            if (line.lstrip("\t") if strip_tabs else line) == delim:
                if not quoted:
                    unquoted_bodies.append((text[body_start:pos], body_start))
                pos, found = next_pos, True
                break
            pos = next_pos
        if not found:
            return (n, unquoted_bodies, f"Unclosed heredoc delimiter '{delim}'.")
    return (pos, unquoted_bodies, "")


def _scan_backtick(text, start_idx):
    i, n = start_idx, len(text)
    while i < n:
        if text[i] == "\\":
            i += 2
        elif text[i] == "`":
            return i
        else:
            i += 1
    return -1


def _scan_param_expansion(text, start_idx):
    """Find matching '}' for `${...}` starting right after `${`."""
    n, i, brace_depth = len(text), start_idx, 1
    in_single = in_double = False
    while i < n:
        ch = text[i]
        if in_single:
            in_single = ch != "'"
            i += 1
            continue
        if in_double:
            if ch == "\\":
                i += 2
            elif ch == '"':
                in_double = False
                i += 1
            elif text[i:i + 3] == "$((":
                end_a, err = _scan_arith_subst(text, i + 3)
                if err:
                    return (-1, err)
                i = end_a + 1
            elif ch == "$" and i + 1 < n and text[i + 1] == "(":
                end_p, err = _scan_cmd_subst(text, i + 2)
                if err:
                    return (-1, err)
                i = end_p + 1
            elif ch == "$" and i + 1 < n and text[i + 1] == "{":
                end_b, err = _scan_param_expansion(text, i + 2)
                if err:
                    return (-1, err)
                i = end_b + 1
            elif ch == "`":
                end_bt = _scan_backtick(text, i + 1)
                if end_bt == -1:
                    return (-1, "Unclosed backtick inside parameter expansion.")
                i = end_bt + 1
            else:
                i += 1
            continue

        if ch == "\\":
            i += 2
        elif ch == "'":
            in_single = True
            i += 1
        elif ch == '"':
            in_double = True
            i += 1
        elif text[i:i + 3] == "$((":
            end_a, err = _scan_arith_subst(text, i + 3)
            if err:
                return (-1, err)
            i = end_a + 1
        elif ch == "$" and i + 1 < n and text[i + 1] == "(":
            end_p, err = _scan_cmd_subst(text, i + 2)
            if err:
                return (-1, err)
            i = end_p + 1
        elif ch == "$" and i + 1 < n and text[i + 1] == "{":
            brace_depth += 1
            i += 2
        elif ch == "`":
            end_bt = _scan_backtick(text, i + 1)
            if end_bt == -1:
                return (-1, "Unclosed backtick inside parameter expansion.")
            i = end_bt + 1
        elif ch == "}":
            brace_depth -= 1
            if brace_depth == 0:
                return (i, "")
            i += 1
        else:
            i += 1
    return (-1, "Unclosed parameter expansion.")


def _scan_arith_subst(text, start_idx):
    """Find matching `))` for `$((...))` starting right after `$((`."""
    n, i, paren_depth = len(text), start_idx, 0
    in_single = in_double = False
    while i < n:
        ch = text[i]
        if in_single:
            in_single = ch != "'"
            i += 1
            continue
        if in_double:
            if ch == "\\":
                i += 2
            elif ch == '"':
                in_double = False
                i += 1
            elif text[i:i + 3] == "$((":
                end_a, err = _scan_arith_subst(text, i + 3)
                if err:
                    return (-1, err)
                i = end_a + 1
            elif ch == "$" and i + 1 < n and text[i + 1] == "(":
                end_p, err = _scan_cmd_subst(text, i + 2)
                if err:
                    return (-1, err)
                i = end_p + 1
            elif ch == "$" and i + 1 < n and text[i + 1] == "{":
                end_b, err = _scan_param_expansion(text, i + 2)
                if err:
                    return (-1, err)
                i = end_b + 1
            elif ch == "`":
                end_bt = _scan_backtick(text, i + 1)
                if end_bt == -1:
                    return (-1, "Unclosed backtick inside arithmetic expansion.")
                i = end_bt + 1
            else:
                i += 1
            continue

        if ch == "\\":
            i += 2
        elif ch == "'":
            in_single = True
            i += 1
        elif ch == '"':
            in_double = True
            i += 1
        elif text[i:i + 3] == "$((":
            end_a, err = _scan_arith_subst(text, i + 3)
            if err:
                return (-1, err)
            i = end_a + 1
        elif ch == "$" and i + 1 < n and text[i + 1] == "(":
            end_p, err = _scan_cmd_subst(text, i + 2)
            if err:
                return (-1, err)
            i = end_p + 1
        elif ch == "$" and i + 1 < n and text[i + 1] == "{":
            end_b, err = _scan_param_expansion(text, i + 2)
            if err:
                return (-1, err)
            i = end_b + 1
        elif ch == "`":
            end_bt = _scan_backtick(text, i + 1)
            if end_bt == -1:
                return (-1, "Unclosed backtick inside arithmetic expansion.")
            i = end_bt + 1
        elif ch == "(":
            paren_depth += 1
            i += 1
        elif ch == ")":
            if paren_depth == 0 and i + 1 < n and text[i + 1] == ")":
                return (i + 1, "")
            if paren_depth > 0:
                paren_depth -= 1
                i += 1
            else:
                return (-1, "Unbalanced arithmetic expansion.")
        else:
            i += 1
    return (-1, "Unbalanced arithmetic expansion.")


def _scan_cmd_subst(text, start_idx):
    """Find matching ')' for `$(` / `<(` / `>(` respecting quotes, heredocs, and `case`."""
    n, i, depth = len(text), start_idx, 1
    in_single = in_double = False
    pending_heredocs = []
    case_stack = []  # list of [state, owner_depth]
    word_start = True
    cmd_start = True
    cur_word = []
    cur_word_quoted = False

    def finish_word():
        nonlocal cur_word, cur_word_quoted, cmd_start
        if not cur_word:
            return
        w = "".join(cur_word)
        quoted = cur_word_quoted
        cur_word = []
        cur_word_quoted = False

        if case_stack and case_stack[-1][1] == depth:
            st = case_stack[-1][0]
            if st == "expect_word":
                case_stack[-1][0] = "expect_in"
                cmd_start = False
                return
            if st == "expect_in":
                if not quoted and w == "in":
                    case_stack[-1][0] = "pattern"
                else:
                    case_stack.pop()
                cmd_start = False
                return
            if st == "pattern":
                if not quoted and w == "esac":
                    case_stack.pop()
                    cmd_start = True
                return
            if st == "body" and cmd_start and not quoted and w == "esac":
                case_stack.pop()
                cmd_start = True
                return

        if cmd_start and not quoted:
            if w == "case":
                case_stack.append(["expect_word", depth])
                cmd_start = False
                return
            if w in SHELL_PREFIX_KEYWORDS or w == "time":
                return
        cmd_start = False

    while i < n:
        ch = text[i]
        if in_single:
            in_single = ch != "'"
            i += 1
            continue
        if in_double:
            if ch == "\\":
                i += 2
            elif ch == '"':
                in_double = False
                i += 1
            elif text[i:i + 3] == "$((":
                end_a, err = _scan_arith_subst(text, i + 3)
                if err:
                    return (-1, err)
                i = end_a + 1
            elif ch == "$" and i + 1 < n and text[i + 1] == "(":
                end_p, err = _scan_cmd_subst(text, i + 2)
                if err:
                    return (-1, err)
                i = end_p + 1
            elif ch == "$" and i + 1 < n and text[i + 1] == "{":
                end_b, err = _scan_param_expansion(text, i + 2)
                if err:
                    return (-1, err)
                i = end_b + 1
            elif ch == "`":
                end_bt = _scan_backtick(text, i + 1)
                if end_bt == -1:
                    return (-1, "Unclosed backtick command substitution.")
                i = end_bt + 1
            else:
                i += 1
            continue

        if ch in " \t\r":
            finish_word()
            word_start = True
            i += 1
        elif ch == "\\" and i + 1 < n:
            cur_word.append(text[i + 1])
            cur_word_quoted = True
            word_start = False
            i += 2
        elif ch == "'":
            in_single = True
            cur_word.append("'")
            cur_word_quoted = True
            word_start = False
            i += 1
        elif ch == '"':
            in_double = True
            cur_word.append('"')
            cur_word_quoted = True
            word_start = False
            i += 1
        elif ch == "$" and i + 1 < n and text[i + 1] == "'":
            cur_word.append("$'")
            cur_word_quoted = True
            i += 2
            while i < n and text[i] != "'":
                i += 2 if text[i] == "\\" else 1
            if i >= n:
                return (-1, "Unclosed ANSI-C quote inside command substitution.")
            word_start = False
            i += 1
        elif text[i:i + 3] == "$((":
            cur_word.append("$((")
            end_a, err = _scan_arith_subst(text, i + 3)
            if err:
                return (-1, err)
            word_start = False
            i = end_a + 1
        elif ch == "$" and i + 1 < n and text[i + 1] == "(":
            cur_word.append("$(")
            end_p, err = _scan_cmd_subst(text, i + 2)
            if err:
                return (-1, err)
            word_start = False
            i = end_p + 1
        elif ch == "$" and i + 1 < n and text[i + 1] == "{":
            cur_word.append("${")
            end_b, err = _scan_param_expansion(text, i + 2)
            if err:
                return (-1, err)
            word_start = False
            i = end_b + 1
        elif ch == "`":
            cur_word.append("`")
            end_bt = _scan_backtick(text, i + 1)
            if end_bt == -1:
                return (-1, "Unclosed backtick command substitution.")
            word_start = False
            i = end_bt + 1
        elif ch == "#" and word_start:
            finish_word()
            nl = text.find("\n", i)
            i = n if nl == -1 else nl
        elif text[i:i + 3] == "<<<":
            finish_word()
            word_start = True
            i += 3
        elif ch == "<" and i + 1 < n and text[i + 1] == "<":
            finish_word()
            strip_tabs = i + 2 < n and text[i + 2] == "-"
            delim, quoted, new_pos = _parse_heredoc_delim(text, i + (3 if strip_tabs else 2))
            if delim is not None:
                pending_heredocs.append((delim, strip_tabs, quoted))
                i, word_start = new_pos, True
            else:
                i, word_start = i + 2, True
        elif ch == "\n":
            finish_word()
            i += 1
            if pending_heredocs:
                i, _bodies, err = _consume_heredocs(text, i, pending_heredocs)
                pending_heredocs = []
                if err:
                    return (-1, err)
            word_start = True
            if not (case_stack and case_stack[-1][1] == depth and case_stack[-1][0] in ("expect_word", "expect_in", "pattern")):
                cmd_start = True
        elif ch == ";":
            finish_word()
            if case_stack and case_stack[-1][1] == depth and case_stack[-1][0] == "body":
                if text[i:i + 3] == ";;&":
                    case_stack[-1][0] = "pattern"
                    i += 3
                    word_start = True
                    cmd_start = False
                    continue
                if text[i:i + 2] in (";;", ";&"):
                    case_stack[-1][0] = "pattern"
                    i += 2
                    word_start = True
                    cmd_start = False
                    continue
            i += 2 if (i + 1 < n and text[i + 1] == ";") else 1
            word_start = True
            cmd_start = True
        elif text[i:i + 2] == ">|":
            finish_word()
            word_start = True
            i += 2
        elif ch in ("|", "&"):
            finish_word()
            if case_stack and case_stack[-1][1] == depth and case_stack[-1][0] == "pattern":
                i += 1
                word_start = True
                continue
            if ch == "&" and i + 1 < n and text[i + 1] == ">":
                i += 3 if (i + 2 < n and text[i + 2] == ">") else 2
                word_start = True
                continue
            i += 2 if (i + 1 < n and text[i + 1] == ch) else 1
            word_start = True
            cmd_start = True
        elif ch == "(":
            finish_word()
            if case_stack and case_stack[-1][1] == depth and case_stack[-1][0] == "pattern":
                word_start = True
                i += 1
                continue
            depth += 1
            word_start = True
            cmd_start = True
            i += 1
        elif ch == ")":
            finish_word()
            if case_stack and case_stack[-1][1] == depth and case_stack[-1][0] == "pattern":
                case_stack[-1][0] = "body"
                word_start = True
                cmd_start = True
                i += 1
                continue
            depth -= 1
            if depth == 0:
                return (i, "")
            word_start = True
            cmd_start = False
            i += 1
        else:
            cur_word.append(ch)
            word_start = False
            i += 1

    return (-1, "Unbalanced command substitution.")


def _extract_embedded_substs(inner_text, inner_offset, char_map, depth, *, respect_quotes=False):
    """Extract nested `$(...)`, `$((...))`, `${...}`, and backticks inside an expansion or heredoc."""
    events = []
    i, n = 0, len(inner_text)
    in_single = in_double = False
    while i < n:
        ch = inner_text[i]
        if respect_quotes and in_single:
            in_single = ch != "'"
            i += 1
            continue
        if ch == "\\" and i + 1 < n:
            i += 2
        elif respect_quotes and not in_double and ch == "'":
            in_single = True
            i += 1
        elif respect_quotes and ch == '"':
            in_double = not in_double
            i += 1
        elif inner_text[i:i + 3] == "$((":
            end_a, err = _scan_arith_subst(inner_text, i + 3)
            if err:
                events.append(("syntax_error", (err, inner_text[i:])))
                return events
            events.extend(_extract_embedded_substs(
                inner_text[i + 3:end_a - 1], inner_offset + i + 3, char_map, depth + 1, respect_quotes=True,
            ))
            i = end_a + 1
        elif ch == "$" and i + 1 < n and inner_text[i + 1] == "(":
            end_p, err = _scan_cmd_subst(inner_text, i + 2)
            if err:
                events.append(("syntax_error", (err, inner_text[i:])))
                return events
            sub_map = _slice_char_map(inner_offset + i + 2, inner_offset + end_p, char_map)
            events.append(("isolated", lex_shell(inner_text[i + 2:end_p], sub_map, depth + 1)))
            i = end_p + 1
        elif ch == "$" and i + 1 < n and inner_text[i + 1] == "{":
            end_b, err = _scan_param_expansion(inner_text, i + 2)
            if err:
                events.append(("syntax_error", (err, inner_text[i:])))
                return events
            events.extend(_extract_embedded_substs(
                inner_text[i + 2:end_b], inner_offset + i + 2, char_map, depth + 1, respect_quotes=True,
            ))
            i = end_b + 1
        elif ch == "`":
            end_bt = _scan_backtick(inner_text, i + 1)
            if end_bt == -1:
                events.append(("syntax_error", ("Unclosed backtick command substitution.", inner_text[i:])))
                return events
            raw_map = _slice_char_map(inner_offset + i + 1, inner_offset + end_bt, char_map)
            sub_txt, sub_map = _unescape_backtick(inner_text[i + 1:end_bt], raw_map, in_double)
            events.append(("isolated", lex_shell(sub_txt, sub_map, depth + 1)))
            i = end_bt + 1
        else:
            i += 1
    return events


def lex_shell(text, char_map=None, depth=0):
    """Lex shell text into structured events without executing anything."""
    if depth > MAX_RECURSION_DEPTH:
        return [("syntax_error", ("Command substitution nesting exceeds limit.", text))]

    events, tokens, pending_heredocs = [], [], []
    case_stack = []  # list of [state, owner_paren_depth]
    seg_start = paren_depth = 0
    buf, buf_spans = [], []
    tok_start = -1
    tok_has_subst = tok_starts_quoted = tok_has_expansion = in_word = False
    cmd_start = True

    def in_case_state(state):
        return bool(case_stack and case_stack[-1][1] == paren_depth and case_stack[-1][0] == state)

    def flush_token(end_pos):
        nonlocal buf, buf_spans, tok_start, tok_has_subst, tok_starts_quoted, tok_has_expansion, in_word, cmd_start
        if not in_word:
            return
        val = "".join(buf)
        quoted = tok_starts_quoted
        mapped = _map_span(tok_start, end_pos, char_map)
        s_idx, e_idx = mapped if mapped is not None else (-1, -1)
        tok = Token(val, s_idx, e_idx, buf_spans, tok_has_subst, quoted, False, tok_has_expansion)
        buf, buf_spans = [], []
        tok_start = -1
        tok_has_subst = tok_starts_quoted = tok_has_expansion = in_word = False

        if case_stack and case_stack[-1][1] == paren_depth:
            st = case_stack[-1][0]
            if st == "expect_word":
                case_stack[-1][0] = "expect_in"
                cmd_start = False
                return
            if st == "expect_in":
                if not quoted and val == "in":
                    case_stack[-1][0] = "pattern"
                else:
                    case_stack.pop()
                    tokens.append(tok)
                cmd_start = False
                return
            if st == "pattern":
                if not quoted and val == "esac":
                    case_stack.pop()
                    cmd_start = True
                return
            if st == "body" and cmd_start and not quoted and val == "esac":
                case_stack.pop()
                cmd_start = True
                return

        if cmd_start and not quoted and val == "case":
            case_stack.append(["expect_word", paren_depth])
            cmd_start = False
            return

        tokens.append(tok)
        if cmd_start and not quoted and (val in SHELL_PREFIX_KEYWORDS or val == "time"):
            pass
        else:
            cmd_start = False

    def flush_segment(end_pos):
        nonlocal tokens, seg_start, cmd_start
        flush_token(end_pos)
        if tokens:
            events.append(("segment", (tokens, text[seg_start:end_pos])))
            tokens = []
        seg_start = end_pos
        if not (case_stack and case_stack[-1][1] == paren_depth and case_stack[-1][0] in ("expect_word", "expect_in", "pattern")):
            cmd_start = True

    def emit_redir_op(op_str, op_start, op_end):
        nonlocal buf, buf_spans, tok_start, tok_has_subst, tok_starts_quoted, tok_has_expansion, in_word
        # If current word is an unquoted all-digit fd immediately before `<` or `>`, merge it.
        if (
            in_word
            and not tok_starts_quoted
            and not tok_has_subst
            and not tok_has_expansion
            and buf
            and all(c.isdigit() for c in buf)
            and op_str[0] in ("<", ">")
        ):
            op_str = "".join(buf) + op_str
            op_start = tok_start
            buf, buf_spans = [], []
            tok_start = -1
            in_word = False
        else:
            flush_token(op_start)
        mapped = _map_span(op_start, op_end, char_map)
        s_idx, e_idx = mapped if mapped is not None else (-1, -1)
        tokens.append(Token(op_str, s_idx, e_idx, [], False, False, True, False))

    def append_char(ch, src_start, src_end):
        nonlocal tok_start, in_word
        if not in_word:
            tok_start, in_word = src_start, True
        buf.append(ch)
        mapped = _map_span(src_start, src_end, char_map)
        buf_spans.append(mapped if mapped is not None else (-1, -1))

    def consume_cmd_subst(open_pos, open_len):
        nonlocal tok_has_subst, tok_has_expansion
        end_p, err = _scan_cmd_subst(text, open_pos + open_len)
        if err:
            events.append(("syntax_error", (err, text[seg_start:])))
            return -1
        inner_map = _slice_char_map(open_pos + open_len, end_p, char_map)
        events.append(("isolated", lex_shell(text[open_pos + open_len:end_p], inner_map, depth + 1)))
        tok_has_subst = True
        tok_has_expansion = True
        for k in range(open_pos, end_p + 1):
            append_char(text[k], k, k + 1)
        return end_p + 1

    def consume_arith_subst(open_pos):
        nonlocal tok_has_subst, tok_has_expansion
        end_a, err = _scan_arith_subst(text, open_pos + 3)
        if err:
            events.append(("syntax_error", (err, text[seg_start:])))
            return -1
        events.extend(_extract_embedded_substs(
            text[open_pos + 3:end_a - 1], open_pos + 3, char_map, depth + 1, respect_quotes=True,
        ))
        tok_has_subst = True
        tok_has_expansion = True
        for k in range(open_pos, end_a + 1):
            append_char(text[k], k, k + 1)
        return end_a + 1

    def consume_param_expansion(open_pos):
        nonlocal tok_has_expansion
        end_b, err = _scan_param_expansion(text, open_pos + 2)
        if err:
            events.append(("syntax_error", (err, text[seg_start:])))
            return -1
        events.extend(_extract_embedded_substs(
            text[open_pos + 2:end_b], open_pos + 2, char_map, depth + 1, respect_quotes=True,
        ))
        tok_has_expansion = True
        for k in range(open_pos, end_b + 1):
            append_char(text[k], k, k + 1)
        return end_b + 1

    def consume_backtick(open_pos, in_double):
        nonlocal tok_has_subst, tok_has_expansion
        end_bt = _scan_backtick(text, open_pos + 1)
        if end_bt == -1:
            events.append(("syntax_error", ("Unclosed backtick command substitution.", text[seg_start:])))
            return -1
        raw_map = _slice_char_map(open_pos + 1, end_bt, char_map)
        inner, inner_map = _unescape_backtick(text[open_pos + 1:end_bt], raw_map, in_double)
        events.append(("isolated", lex_shell(inner, inner_map, depth + 1)))
        tok_has_subst = True
        tok_has_expansion = True
        for k in range(open_pos, end_bt + 1):
            append_char(text[k], k, k + 1)
        return end_bt + 1

    i, n = 0, len(text)
    while i < n:
        ch = text[i]
        if ch in " \t\r":
            flush_token(i)
            i += 1
        elif ch == "#" and not in_word:
            nl = text.find("\n", i)
            i = n if nl == -1 else nl
        elif ch == "\n":
            flush_segment(i)
            i += 1
            if pending_heredocs:
                i, bodies, err = _consume_heredocs(text, i, pending_heredocs)
                pending_heredocs = []
                for body_text, body_offset in bodies:
                    events.extend(_extract_embedded_substs(
                        body_text, body_offset, char_map, depth, respect_quotes=False,
                    ))
                if err:
                    events.append(("syntax_error", (err, text[seg_start:])))
                    return events
            seg_start = i
        elif ch == ";":
            if in_case_state("body") and text[i:i + 3] == ";;&":
                flush_segment(i)
                case_stack[-1][0] = "pattern"
                i += 3
                seg_start = i
                cmd_start = False
                continue
            if in_case_state("body") and text[i:i + 2] in (";;", ";&"):
                flush_segment(i)
                case_stack[-1][0] = "pattern"
                i += 2
                seg_start = i
                cmd_start = False
                continue
            flush_segment(i)
            i += 2 if (i + 1 < n and text[i + 1] == ";") else 1
            seg_start = i
        elif ch == "|":
            if in_case_state("pattern"):
                flush_token(i)
                i += 1
                continue
            flush_segment(i)
            i += 2 if (i + 1 < n and text[i + 1] in "|&") else 1
            seg_start = i
        elif ch == "&":
            if text[i:i + 3] == "&>>":
                emit_redir_op("&>>", i, i + 3)
                i += 3
            elif text[i:i + 2] == "&>":
                emit_redir_op("&>", i, i + 2)
                i += 2
            else:
                flush_segment(i)
                i += 2 if (i + 1 < n and text[i + 1] == "&") else 1
                seg_start = i
        elif ch == "(":
            if in_case_state("pattern"):
                flush_token(i)
                i += 1
                continue
            flush_segment(i)
            paren_depth += 1
            events.append(("push_scope", None))
            i += 1
            seg_start = i
        elif ch == ")":
            if in_case_state("pattern"):
                flush_token(i)
                case_stack[-1][0] = "body"
                i += 1
                seg_start = i
                cmd_start = True
                continue
            flush_segment(i)
            if paren_depth <= 0:
                events.append(("syntax_error", ("Unmatched closing parenthesis.", text[seg_start:])))
                return events
            paren_depth -= 1
            events.append(("pop_scope", None))
            i += 1
            seg_start = i
        elif ch in ("<", ">") and i + 1 < n and text[i + 1] == "(":
            # Process substitution <(...) or >(...).
            flush_token(i)
            tok_start, in_word = i, True
            i = consume_cmd_subst(i, 2)
            if i < 0:
                return events
        elif text[i:i + 3] == "<<<":
            emit_redir_op("<<<", i, i + 3)
            i += 3
        elif text[i:i + 2] == "<<":
            # Heredoc operator << or <<- (drop any attached numeric fd like 0<<EOF).
            if in_word and not tok_starts_quoted and not tok_has_subst and all(c.isdigit() for c in buf):
                buf, buf_spans = [], []
                tok_start, in_word = -1, False
            else:
                flush_token(i)
            strip_tabs = i + 2 < n and text[i + 2] == "-"
            delim, quoted, new_pos = _parse_heredoc_delim(text, i + (3 if strip_tabs else 2))
            if delim is not None:
                pending_heredocs.append((delim, strip_tabs, quoted))
                i = new_pos
            else:
                events.append(("syntax_error", ("Missing heredoc delimiter.", text[seg_start:])))
                return events
        elif text[i:i + 2] in (">>", ">|", ">&", "<&", "<>"):
            emit_redir_op(text[i:i + 2], i, i + 2)
            i += 2
        elif ch in (">", "<"):
            emit_redir_op(ch, i, i + 1)
            i += 1
        elif ch == "'":
            if not in_word:
                tok_start, in_word, tok_starts_quoted = i, True, True
            i += 1
            while i < n and text[i] != "'":
                append_char(text[i], i, i + 1)
                i += 1
            if i >= n:
                events.append(("syntax_error", ("Unclosed single quote.", text[seg_start:])))
                return events
            i += 1
        elif ch == "$" and i + 1 < n and text[i + 1] == "'":
            if not in_word:
                tok_start, in_word, tok_starts_quoted = i, True, True
            i += 2
            while i < n and text[i] != "'":
                if text[i] == "\\":
                    if i + 1 >= n:
                        events.append(("syntax_error", ("Unclosed ANSI-C quote.", text[seg_start:])))
                        return events
                    esc = text[i + 1]
                    decoded = {"n": "\n", "t": "\t", "r": "\r", "\\": "\\", "'": "'", '"': '"'}.get(esc, esc)
                    append_char(decoded, i, i + 2)
                    i += 2
                else:
                    append_char(text[i], i, i + 1)
                    i += 1
            if i >= n:
                events.append(("syntax_error", ("Unclosed ANSI-C quote.", text[seg_start:])))
                return events
            i += 1
        elif ch == '"':
            if not in_word:
                tok_start, in_word, tok_starts_quoted = i, True, True
            i += 1
            closed = False
            while i < n:
                c = text[i]
                if c == '"':
                    closed = True
                    i += 1
                    break
                if c == "\\":
                    if i + 1 >= n:
                        events.append(("syntax_error", ("Unclosed double quote.", text[seg_start:])))
                        return events
                    nxt = text[i + 1]
                    if nxt == "\n":
                        i += 2
                    elif nxt in ('"', "\\", "$", "`"):
                        append_char(nxt, i, i + 2)
                        i += 2
                    else:
                        append_char("\\", i, i + 1)
                        append_char(nxt, i + 1, i + 2)
                        i += 2
                elif text[i:i + 3] == "$((":
                    i = consume_arith_subst(i)
                    if i < 0:
                        return events
                elif c == "$" and i + 1 < n and text[i + 1] == "(":
                    i = consume_cmd_subst(i, 2)
                    if i < 0:
                        return events
                elif c == "$" and i + 1 < n and text[i + 1] == "{":
                    i = consume_param_expansion(i)
                    if i < 0:
                        return events
                elif c == "`":
                    i = consume_backtick(i, True)
                    if i < 0:
                        return events
                else:
                    if c == "$" and i + 1 < n and text[i + 1] in VAR_START_CHARS:
                        tok_has_expansion = True
                    append_char(c, i, i + 1)
                    i += 1
            if not closed:
                events.append(("syntax_error", ("Unclosed double quote.", text[seg_start:])))
                return events
        elif text[i:i + 3] == "$((":
            if not in_word:
                tok_start, in_word = i, True
            i = consume_arith_subst(i)
            if i < 0:
                return events
        elif ch == "$" and i + 1 < n and text[i + 1] == "(":
            if not in_word:
                tok_start, in_word = i, True
            i = consume_cmd_subst(i, 2)
            if i < 0:
                return events
        elif ch == "$" and i + 1 < n and text[i + 1] == "{":
            if not in_word:
                tok_start, in_word = i, True
            i = consume_param_expansion(i)
            if i < 0:
                return events
        elif ch == "`":
            if not in_word:
                tok_start, in_word = i, True
            i = consume_backtick(i, False)
            if i < 0:
                return events
        elif ch == "\\":
            if i + 1 >= n:
                events.append(("syntax_error", ("Trailing backslash escape.", text[seg_start:])))
                return events
            if text[i + 1] == "\n":
                i += 2
            else:
                append_char(text[i + 1], i, i + 2)
                i += 2
        else:
            if ch == "$" and i + 1 < n and text[i + 1] in VAR_START_CHARS:
                tok_has_expansion = True
            append_char(ch, i, i + 1)
            i += 1

    flush_segment(n)
    if pending_heredocs:
        events.append(("syntax_error", (f"Unclosed heredoc delimiter '{pending_heredocs[0][0]}'.", text[seg_start:])))
    elif paren_depth > 0:
        events.append(("syntax_error", ("Unclosed subshell parenthesis.", text[seg_start:])))
    elif case_stack:
        events.append(("syntax_error", ("Unclosed case statement.", text[seg_start:])))
    return events


def strip_redirections(tokens):
    """Strip redirection operators and their target words anywhere in a command.

    Returns (argv_tokens, redir_target_values).
    """
    argv, targets = [], []
    i, n = 0, len(tokens)
    while i < n:
        if tokens[i].is_redir_op:
            if i + 1 < n and not tokens[i + 1].is_redir_op:
                targets.append(tokens[i + 1].value)
                i += 2
            else:
                i += 1
            continue
        argv.append(tokens[i])
        i += 1
    return (argv, targets)


def split_shell_segments(cmd):
    """Return tokenized string segments from cmd, stripping redirections."""
    results = []

    def walk(evts):
        for kind, payload in evts:
            if kind == "segment":
                argv, _targets = strip_redirections(payload[0])
                if argv:
                    results.append([t.value for t in argv])
            elif kind == "isolated":
                walk(payload)

    walk(lex_shell(cmd))
    return results


def _remaining_has_sensitive_prog(tokens, start_idx):
    return any(
        os.path.basename(t.value) in ("git", "gh") or t.value.startswith("$")
        for t in tokens[start_idx:]
    )


def strip_wrappers(tokens, effective_dir, depth=0, full_cmd_sensitive=False):
    """Strip reserved-word prefixes, env assignments, and env/command/exec wrappers.

    Returns (remaining_tokens, seg_env, effective_dir, dir_spans, is_lookup,
             extra_events, unsupported_reason).
    """
    seg_env, dir_spans, extra_events = {}, [], []
    cur = list(tokens)
    i = 0
    env_s_count = 0

    def fail(msg):
        return ([], seg_env, effective_dir, dir_spans, False, extra_events, msg)

    def expand_env_s(raw_s, tail_tokens, *, has_expansion=False):
        nonlocal env_s_count
        env_s_count += 1
        if env_s_count > MAX_ENV_S_DEPTH:
            return (None, "Nested env -S exceeds supported depth.")
        if has_expansion and (full_cmd_sensitive or text_mentions_sensitive(raw_s) or _remaining_has_sensitive_prog(tail_tokens, 0)):
            return (None, "Dynamic env -S with sensitive command is not supported.")
        s_events = lex_shell(raw_s, _UNMAPPABLE, depth + 1)
        seg_list = []
        for kind, payload in s_events:
            if kind == "syntax_error":
                if text_mentions_sensitive(raw_s) or _remaining_has_sensitive_prog(tail_tokens, 0):
                    return (None, f"Unsupported syntax in env -S: {payload[0]}")
                return ([], "")
            if kind == "isolated":
                extra_events.append((kind, payload))
            elif kind == "segment":
                s_argv, _s_targets = strip_redirections(payload[0])
                seg_list.append(s_argv)
            elif kind in ("push_scope", "pop_scope"):
                if text_mentions_sensitive(raw_s) or _remaining_has_sensitive_prog(tail_tokens, 0):
                    return (None, "Unsupported subshell syntax in env -S.")
        if len(seg_list) > 1:
            if text_mentions_sensitive(raw_s) or _remaining_has_sensitive_prog(tail_tokens, 0):
                return (None, "Unsupported multi-segment env -S.")
            return ([], "")
        expanded = (seg_list[0] if seg_list else []) + tail_tokens
        return (expanded, "")

    while i < len(cur):
        tok = cur[i]
        val = tok.value

        # Unquoted POSIX reserved-word prefixes ({, !, if, then, elif, else, do, while, until).
        if not tok.starts_quoted and val in SHELL_PREFIX_KEYWORDS:
            i += 1
            continue

        # Leading `time [-p] [--]`.
        if not tok.starts_quoted and val == "time":
            i += 1
            while i < len(cur) and cur[i].value in ("-p", "--"):
                is_dd = cur[i].value == "--"
                i += 1
                if is_dd:
                    break
            continue

        # Leading VAR=VAL environment assignments.
        if not tok.starts_quoted and ENV_ASSIGN_RE.match(val):
            k, v = val.split("=", 1)
            seg_env[k] = v
            i += 1
            continue

        prog = os.path.basename(val)
        if prog == "env":
            i += 1
            while i < len(cur):
                etok, eval_s = cur[i], cur[i].value
                if eval_s == "--":
                    i += 1
                    break
                if not etok.starts_quoted and ENV_ASSIGN_RE.match(eval_s):
                    k, v = eval_s.split("=", 1)
                    seg_env[k] = v
                    i += 1
                elif eval_s in ("-", "--ignore-environment", "--null", "--debug"):
                    i += 1
                elif eval_s in ("--unset",):
                    if i + 1 >= len(cur):
                        return fail("")
                    i += 2
                elif eval_s.startswith("--unset="):
                    i += 1
                elif eval_s == "--chdir":
                    if i + 1 >= len(cur):
                        return fail("Missing directory for env --chdir.")
                    dir_tok = cur[i + 1]
                    effective_dir = resolve_dir(effective_dir, dir_tok.value)
                    span = _make_mask_span(dir_tok, "<dir>")
                    if span:
                        dir_spans.append(span)
                    i += 2
                elif eval_s.startswith("--chdir="):
                    effective_dir = resolve_dir(effective_dir, eval_s.split("=", 1)[1])
                    span = _make_mask_span(etok, "--chdir=<dir>")
                    if span:
                        dir_spans.append(span)
                    i += 1
                elif eval_s == "--split-string":
                    if i + 1 >= len(cur):
                        return fail("Missing value for env --split-string.")
                    st_tok = cur[i + 1]
                    expanded, err = expand_env_s(st_tok.value, cur[i + 2:], has_expansion=st_tok.has_expansion)
                    if err:
                        return fail(err)
                    cur, i = expanded, 0
                elif eval_s.startswith("--split-string="):
                    raw_s = eval_s.split("=", 1)[1]
                    expanded, err = expand_env_s(raw_s, cur[i + 1:], has_expansion=etok.has_expansion)
                    if err:
                        return fail(err)
                    cur, i = expanded, 0
                elif eval_s.startswith("-") and not eval_s.startswith("--") and len(eval_s) > 1:
                    k = 1
                    restarted = False
                    while k < len(eval_s):
                        c = eval_s[k]
                        if c in ("i", "0", "v"):
                            k += 1
                            continue
                        if c in ("u", "P", "a"):
                            if k + 1 < len(eval_s):
                                i += 1
                            else:
                                if i + 1 >= len(cur):
                                    return fail("")
                                i += 2
                            break
                        if c == "C":
                            if k + 1 < len(eval_s):
                                effective_dir = resolve_dir(effective_dir, eval_s[k + 1:])
                                span = _make_mask_span(etok, f"{eval_s[:k + 1]}<dir>")
                                if span:
                                    dir_spans.append(span)
                                i += 1
                            else:
                                if i + 1 >= len(cur):
                                    return fail("Missing directory for env -C.")
                                dir_tok = cur[i + 1]
                                effective_dir = resolve_dir(effective_dir, dir_tok.value)
                                span = _make_mask_span(dir_tok, "<dir>")
                                if span:
                                    dir_spans.append(span)
                                i += 2
                            break
                        if c == "S":
                            if k + 1 < len(eval_s):
                                raw_s = eval_s[k + 1:]
                                s_exp = etok.has_expansion
                                tail = cur[i + 1:]
                            else:
                                if i + 1 >= len(cur):
                                    return fail("Missing value for env -S.")
                                raw_s = cur[i + 1].value
                                s_exp = cur[i + 1].has_expansion
                                tail = cur[i + 2:]
                            expanded, err = expand_env_s(raw_s, tail, has_expansion=s_exp)
                            if err:
                                return fail(err)
                            cur, i, restarted = expanded, 0, True
                            break
                        if _remaining_has_sensitive_prog(cur, i + 1):
                            return fail(f"Unsupported env flag '{eval_s}'.")
                        i += 1
                        break
                    else:
                        i += 1
                    if restarted:
                        continue
                elif eval_s.startswith("-"):
                    if _remaining_has_sensitive_prog(cur, i + 1):
                        return fail(f"Unsupported env flag '{eval_s}'.")
                    i += 1
                else:
                    break
            continue

        if prog == "command":
            i += 1
            while i < len(cur):
                cval = cur[i].value
                if cval == "--":
                    i += 1
                    break
                if cval.startswith("-") and not cval.startswith("--") and len(cval) > 1:
                    chars = set(cval[1:])
                    if chars & {"v", "V"}:
                        return ([], seg_env, effective_dir, dir_spans, True, extra_events, "")
                    if chars <= {"p"}:
                        i += 1
                        continue
                if cval.startswith("-"):
                    if _remaining_has_sensitive_prog(cur, i + 1):
                        return fail(f"Unsupported command flag '{cval}'.")
                    i += 1
                    continue
                break
            continue

        if prog == "exec":
            i += 1
            while i < len(cur):
                xval = cur[i].value
                if xval == "--":
                    i += 1
                    break
                if xval in ("-c", "-l") or (xval.startswith("-a") and len(xval) > 2):
                    i += 1
                elif xval == "-a":
                    if i + 1 >= len(cur):
                        return fail("")
                    i += 2
                elif xval.startswith("-"):
                    if _remaining_has_sensitive_prog(cur, i + 1):
                        return fail(f"Unsupported exec flag '{xval}'.")
                    i += 1
                else:
                    break
            continue

        break

    return (cur[i:], seg_env, effective_dir, dir_spans, False, extra_events, "")


def _ensure_tokens(tokens):
    return [t if isinstance(t, Token) else Token(t, -1, -1, []) for t in tokens]


def parse_git_command(tokens, base_dir, full_cmd_sensitive=False, seg_env=None):
    """Parse a `git` command from Token or string sequence."""
    tok_objs = _ensure_tokens(tokens)
    env_map = seg_env or {}
    repo_dir = base_dir
    raw_git_dir = env_map.get("GIT_DIR", "")
    raw_work_tree = env_map.get("GIT_WORK_TREE", "")
    dir_spans = []
    i, n = 1, len(tok_objs)

    def later_sensitive(idx):
        return any(t.value in ("commit", "push") or t.value.startswith("$") for t in tok_objs[idx:])

    subcmd, subcmd_idx = "", -1
    while i < n:
        tok, val = tok_objs[i], tok_objs[i].value
        if val == "--":
            i += 1
            if i < n:
                subcmd, subcmd_idx = tok_objs[i].value, i
                i += 1
            break
        if val in GIT_GLOBAL_BOOL_FLAGS or val.startswith("--exec-path="):
            i += 1
            continue
        if val == "--exec-path":
            if i + 1 < n and tok_objs[i + 1].value not in ("commit", "push") and not tok_objs[i + 1].value.startswith("-"):
                i += 2
            else:
                i += 1
            continue

        matched_long = next(
            ((f, None if val == f else val[len(f) + 1:])
             for f in GIT_GLOBAL_VALUE_LONG_FLAGS if val == f or val.startswith(f + "=")),
            None,
        )
        if matched_long is not None:
            flag, attached = matched_long
            if attached is None:
                if i + 1 >= n:
                    return GitCommand(unsupported_reason=f"Missing value for git {flag}.")
                mask_tok, flag_val, mask_repl = tok_objs[i + 1], tok_objs[i + 1].value, "<dir>"
                i += 2
            else:
                mask_tok, flag_val, mask_repl = tok, attached, f"{flag}=<dir>"
                i += 1
            if flag == "--git-dir":
                raw_git_dir = flag_val
                span = _make_mask_span(mask_tok, mask_repl)
                if span:
                    dir_spans.append(span)
            elif flag == "--work-tree":
                raw_work_tree = flag_val
                span = _make_mask_span(mask_tok, mask_repl)
                if span:
                    dir_spans.append(span)
            continue

        if val.startswith("-") and not val.startswith("--") and len(val) > 1:
            k, unknown_short = 1, False
            while k < len(val):
                c = val[k]
                if c in GIT_GLOBAL_SHORT_BOOL:
                    k += 1
                    continue
                if c in GIT_GLOBAL_SHORT_VALUE:
                    if k + 1 < len(val):
                        if c == "C":
                            repo_dir = resolve_dir(repo_dir, val[k + 1:])
                            span = _make_mask_span(tok, f"{val[:k + 1]}<dir>")
                            if span:
                                dir_spans.append(span)
                        i += 1
                    else:
                        if i + 1 >= n:
                            return GitCommand(unsupported_reason=f"Missing value for git -{c}.")
                        val_tok = tok_objs[i + 1]
                        if c == "C":
                            repo_dir = resolve_dir(repo_dir, val_tok.value)
                            span = _make_mask_span(val_tok, "<dir>")
                            if span:
                                dir_spans.append(span)
                        i += 2
                    break
                unknown_short = True
                break
            else:
                i += 1
            if unknown_short:
                if later_sensitive(i + 1):
                    return GitCommand(unsupported_reason=f"Unsupported git global flag '{val}'.")
                i += 1
            continue

        if val.startswith("-"):
            if later_sensitive(i + 1):
                return GitCommand(unsupported_reason=f"Unsupported git global flag '{val}'.")
            i += 1
            continue

        subcmd, subcmd_idx = val, i
        i += 1
        break

    # Resolve relative --git-dir / --work-tree / GIT_DIR / GIT_WORK_TREE AFTER all -C chdirs.
    git_dir = resolve_dir(repo_dir, raw_git_dir) if raw_git_dir else ""
    work_tree = resolve_dir(repo_dir, raw_work_tree) if raw_work_tree else ""

    if subcmd.startswith("$") and (full_cmd_sensitive or later_sensitive(subcmd_idx + 1)):
        return GitCommand(unsupported_reason=f"Dynamic git subcommand '{subcmd}' is not supported.")

    subcmd_args = tuple(tok_objs[i:])
    commit_files = []
    if subcmd == "commit":
        j, m = 0, len(subcmd_args)
        while j < m:
            atok, aval = subcmd_args[j], subcmd_args[j].value
            if aval == "--":
                break
            if aval in ("--file", "--template"):
                if j + 1 >= m:
                    return GitCommand(unsupported_reason=f"Missing path for git commit {aval}.")
                ftok = subcmd_args[j + 1]
                if ftok.has_expansion:
                    return GitCommand(unsupported_reason=f"Dynamic file path in git commit {aval} is not supported.")
                cand = _make_file_candidate(ftok.value, repo_dir, ftok, "<file>")
                if cand:
                    commit_files.append(cand)
                j += 2
            elif aval.startswith(("--file=", "--template=")):
                if atok.has_expansion:
                    return GitCommand(unsupported_reason="Dynamic file path in git commit flag is not supported.")
                flag, raw_path = aval.split("=", 1)
                cand = _make_file_candidate(raw_path, repo_dir, atok, f"{flag}=<file>")
                if cand:
                    commit_files.append(cand)
                j += 1
            elif aval in GIT_COMMIT_LONG_VALUE_FLAGS:
                j += 2
            elif aval.startswith("-") and not aval.startswith("--") and len(aval) > 1:
                k = 1
                while k < len(aval):
                    c = aval[k]
                    if c in ("F", "t"):
                        if k + 1 < len(aval):
                            if atok.has_expansion:
                                return GitCommand(unsupported_reason=f"Dynamic file path in git commit -{c} is not supported.")
                            cand = _make_file_candidate(aval[k + 1:], repo_dir, atok, f"{aval[:k + 1]}<file>")
                        else:
                            if j + 1 >= m:
                                return GitCommand(unsupported_reason=f"Missing path for git commit -{c}.")
                            ftok = subcmd_args[j + 1]
                            if ftok.has_expansion:
                                return GitCommand(unsupported_reason=f"Dynamic file path in git commit -{c} is not supported.")
                            cand = _make_file_candidate(ftok.value, repo_dir, ftok, "<file>")
                            j += 1
                        if cand:
                            commit_files.append(cand)
                        break
                    if c in GIT_COMMIT_SHORT_VALUE:
                        if k + 1 >= len(aval):
                            j += 1
                        break
                    if c in GIT_COMMIT_SHORT_OPTIONAL:
                        break
                    k += 1
                j += 1
            else:
                j += 1

    return GitCommand(
        subcmd, subcmd_idx, subcmd_args, repo_dir, git_dir, work_tree,
        tuple(dir_spans), tuple(commit_files),
    )


def _add_api_field_file_candidate(post_files, raw_rhs, base_dir, tok, prefix=""):
    if "=" not in raw_rhs and tok.has_expansion:
        return "Dynamic gh api field is not supported."
    kv = _split_key_at_file(raw_rhs)
    if kv is None:
        return ""
    if tok.has_expansion:
        return "Dynamic file path in gh api field is not supported."
    key, raw_path = kv
    cand = _make_file_candidate(raw_path, base_dir, tok, f"{prefix}{key}=@<file>")
    if cand:
        post_files.append(cand)
    return ""


def _parse_gh_api(args, base_dir):
    is_write, post_files = False, []
    j, m = 0, len(args)

    while j < m:
        tok, val = args[j], args[j].value
        if val == "--":
            break
        if val == "--method":
            if j + 1 >= m:
                return GhCommand(group="api", unsupported_reason="Missing value for gh api --method.")
            if args[j + 1].value.upper() not in ("GET", "HEAD"):
                is_write = True
            j += 2
        elif val.startswith("--method="):
            method = val.split("=", 1)[1]
            if not method:
                return GhCommand(group="api", unsupported_reason="Empty value for gh api --method=.")
            if method.upper() not in ("GET", "HEAD"):
                is_write = True
            j += 1
        elif val == "--input":
            if j + 1 >= m:
                return GhCommand(group="api", unsupported_reason="Missing value for gh api --input.")
            is_write = True
            ftok = args[j + 1]
            if ftok.has_expansion:
                return GhCommand(group="api", unsupported_reason="Dynamic file path in gh api --input is not supported.")
            cand = _make_file_candidate(ftok.value, base_dir, ftok, "<file>")
            if cand:
                post_files.append(cand)
            j += 2
        elif val.startswith("--input="):
            is_write = True
            if tok.has_expansion:
                return GhCommand(group="api", unsupported_reason="Dynamic file path in gh api --input is not supported.")
            cand = _make_file_candidate(val.split("=", 1)[1], base_dir, tok, "--input=<file>")
            if cand:
                post_files.append(cand)
            j += 1
        elif val == "--field":
            if j + 1 >= m:
                return GhCommand(group="api", unsupported_reason="Missing value for gh api --field.")
            is_write = True
            err = _add_api_field_file_candidate(post_files, args[j + 1].value, base_dir, args[j + 1])
            if err:
                return GhCommand(group="api", unsupported_reason=err)
            j += 2
        elif val.startswith("--field="):
            is_write = True
            flag, rhs = val.split("=", 1)
            err = _add_api_field_file_candidate(post_files, rhs, base_dir, tok, f"{flag}=")
            if err:
                return GhCommand(group="api", unsupported_reason=err)
            j += 1
        elif val == "--raw-field":
            # --raw-field sends literal string values; NEVER treat `@path` as a file or mask it.
            if j + 1 >= m:
                return GhCommand(group="api", unsupported_reason="Missing value for gh api --raw-field.")
            is_write = True
            j += 2
        elif val.startswith("--raw-field="):
            is_write = True
            j += 1
        elif val in GH_API_LONG_VALUE_FLAGS:
            if j + 1 >= m:
                return GhCommand(group="api", unsupported_reason=f"Missing value for gh api {val}.")
            j += 2
        elif any(val.startswith(f + "=") for f in GH_API_LONG_VALUE_FLAGS):
            j += 1
        elif val in GH_API_LONG_BOOL_FLAGS or any(val.startswith(f + "=") for f in GH_API_LONG_BOOL_FLAGS):
            j += 1
        elif val.startswith("-") and not val.startswith("--") and len(val) > 1:
            k = 1
            while k < len(val):
                c = val[k]
                if c in GH_API_SHORT_BOOL_FLAGS:
                    k += 1
                    continue
                if c == "X":
                    if k + 1 < len(val):
                        method = val[k + 1:].lstrip("=")
                        if not method:
                            return GhCommand(group="api", unsupported_reason="Empty value for gh api -X.")
                    else:
                        if j + 1 >= m:
                            return GhCommand(group="api", unsupported_reason="Missing value for gh api -X.")
                        method = args[j + 1].value
                        j += 1
                    if method.upper() not in ("GET", "HEAD"):
                        is_write = True
                    break
                if c == "F":
                    is_write = True
                    if k + 1 < len(val):
                        raw_rhs = val[k + 1:]
                        eq = "=" if raw_rhs.startswith("=") else ""
                        err = _add_api_field_file_candidate(
                            post_files, raw_rhs[len(eq):], base_dir, tok, f"{val[:k + 1]}{eq}"
                        )
                        if err:
                            return GhCommand(group="api", unsupported_reason=err)
                    else:
                        if j + 1 >= m:
                            return GhCommand(group="api", unsupported_reason="Missing value for gh api -F.")
                        err = _add_api_field_file_candidate(post_files, args[j + 1].value, base_dir, args[j + 1])
                        if err:
                            return GhCommand(group="api", unsupported_reason=err)
                        j += 1
                    break
                if c == "f":
                    # -f / --raw-field sends literal strings; NEVER treat `@path` as a file or mask it.
                    is_write = True
                    if k + 1 >= len(val):
                        if j + 1 >= m:
                            return GhCommand(group="api", unsupported_reason="Missing value for gh api -f.")
                        j += 1
                    break
                if c in GH_API_SHORT_VALUE_FLAGS:
                    if k + 1 >= len(val):
                        if j + 1 >= m:
                            return GhCommand(group="api", unsupported_reason=f"Missing value for gh api -{c}.")
                        j += 1
                    break
                return GhCommand(group="api", unsupported_reason=f"Unsupported gh api flag '{val}'.")
            j += 1
        elif val.startswith("-"):
            return GhCommand(group="api", unsupported_reason=f"Unsupported gh api flag '{val}'.")
        else:
            j += 1

    return GhCommand(group="api", is_post=is_write, post_files=tuple(post_files))


def _find_gh_verb(group, args, *, pattern_takes_value=False):
    sensitive_verbs = GH_SENSITIVE_VERBS[group]
    i, n = 0, len(args)

    def later_sensitive(idx):
        return any(t.value in sensitive_verbs or t.value.startswith("$") for t in args[idx:])

    while i < n:
        val = args[i].value
        if val == "--":
            return (args[i + 1].value, i + 1, "") if i + 1 < n else ("", -1, "")
        if val.startswith("--"):
            if val in GH_MID_VALUE_LONG:
                if i + 1 >= n:
                    return ("", -1, f"Missing value for gh {group} {val}.")
                i += 2
            elif any(val.startswith(f + "=") for f in GH_MID_VALUE_LONG) or val in GH_MID_BOOL_LONG or any(
                val.startswith(f + "=") for f in GH_MID_BOOL_LONG
            ):
                i += 1
            else:
                if later_sensitive(i + 1):
                    return ("", -1, f"Unsupported gh {group} flag '{val}' before subcommand.")
                i += 1
        elif val.startswith("-") and len(val) > 1:
            k, unknown = 1, False
            while k < len(val):
                c = val[k]
                if c in GH_MID_VALUE_SHORT or (pattern_takes_value and c == "p"):
                    if k + 1 < len(val):
                        i += 1
                    else:
                        if i + 1 >= n:
                            return ("", -1, f"Missing value for gh {group} -{c}.")
                        i += 2
                    break
                if c in GH_MID_BOOL_SHORT:
                    k += 1
                    continue
                unknown = True
                break
            else:
                i += 1
            if unknown:
                if later_sensitive(i + 1):
                    return ("", -1, f"Unsupported gh {group} flag '{val}' before subcommand.")
                i += 1
        else:
            return (val, i, "")
    return ("", -1, "")


def _extract_gh_post_files(group, verb, args, base_dir):
    bool_short, value_short, file_short = GH_POST_SHORT_SPECS.get(
        (group, verb), (frozenset("h"), frozenset("R"), frozenset("F")),
    )
    comment_is_value = (group, verb) != ("pr", "review")
    post_files = []
    j, m = 0, len(args)

    while j < m:
        tok, val = args[j], args[j].value
        if val == "--":
            break
        if val in GH_POST_FILE_LONG:
            if j + 1 >= m:
                return ([], f"Missing path for gh {val}.")
            ftok = args[j + 1]
            if ftok.has_expansion:
                return ([], f"Dynamic file path in gh {val} is not supported.")
            cand = _make_file_candidate(ftok.value, base_dir, ftok, "<file>")
            if cand:
                post_files.append(cand)
            j += 2
        elif any(val.startswith(f + "=") for f in GH_POST_FILE_LONG):
            if tok.has_expansion:
                return ([], "Dynamic file path in gh post file flag is not supported.")
            flag, raw_path = val.split("=", 1)
            cand = _make_file_candidate(raw_path, base_dir, tok, f"{flag}=<file>")
            if cand:
                post_files.append(cand)
            j += 1
        elif val in GH_POST_VALUE_LONG or (comment_is_value and val == "--comment"):
            j += 2
        elif val.startswith("--"):
            j += 1
        elif val.startswith("-") and len(val) > 1:
            k = 1
            while k < len(val):
                c = val[k]
                if c in file_short:
                    if k + 1 < len(val):
                        if tok.has_expansion:
                            return ([], f"Dynamic file path in gh -{c} is not supported.")
                        raw_rhs = val[k + 1:]
                        eq = "=" if raw_rhs.startswith("=") else ""
                        rhs = raw_rhs[len(eq):]
                        kv = _split_key_at_file(rhs)
                        if kv is not None:
                            cand = _make_file_candidate(kv[1], base_dir, tok, f"{val[:k + 1]}{eq}{kv[0]}=@<file>")
                        else:
                            cand = _make_file_candidate(rhs, base_dir, tok, f"{val[:k + 1]}{eq}<file>")
                    else:
                        if j + 1 >= m:
                            return ([], f"Missing path for gh -{c}.")
                        ftok = args[j + 1]
                        if ftok.has_expansion:
                            return ([], f"Dynamic file path in gh -{c} is not supported.")
                        kv = _split_key_at_file(ftok.value)
                        if kv is not None:
                            cand = _make_file_candidate(kv[1], base_dir, ftok, f"{kv[0]}=@<file>")
                        else:
                            cand = _make_file_candidate(ftok.value, base_dir, ftok, "<file>")
                        j += 1
                    if cand:
                        post_files.append(cand)
                    break
                if c in value_short:
                    if k + 1 >= len(val):
                        j += 1
                    break
                if c in bool_short:
                    k += 1
                    continue
                # Stop at any unrecognized short flag so its attached value is never misread as -F/-R.
                break
            j += 1
        else:
            j += 1

    return (post_files, "")


def parse_gh_command(tokens, base_dir):
    """Parse a `gh` command from Token or string sequence."""
    tok_objs = _ensure_tokens(tokens)
    i, n = 1, len(tok_objs)

    def later_sensitive_group(idx):
        return any(t.value in GH_SENSITIVE_GROUPS or t.value.startswith("$") for t in tok_objs[idx:])

    group, group_idx = "", -1
    while i < n:
        val = tok_objs[i].value
        if val == "--":
            i += 1
            if i < n:
                group, group_idx = tok_objs[i].value, i
            break
        if val in GH_PRE_GROUP_BOOL_LONG or val == "-h" or any(val.startswith(f + "=") for f in GH_PRE_GROUP_BOOL_LONG):
            i += 1
        elif val in GH_PRE_GROUP_VALUE_LONG or val == "-R":
            if i + 1 >= n:
                return GhCommand(unsupported_reason=f"Missing value for gh {val}.")
            i += 2
        elif any(val.startswith(f + "=") for f in GH_PRE_GROUP_VALUE_LONG) or (val.startswith("-R") and len(val) > 2):
            i += 1
        elif val.startswith("-"):
            if later_sensitive_group(i + 1):
                return GhCommand(unsupported_reason=f"Unsupported gh flag '{val}' before command group.")
            i += 1
        else:
            group, group_idx = val, i
            break

    if not group:
        return GhCommand()
    if group.startswith("$"):
        return GhCommand(unsupported_reason=f"Dynamic gh command group '{group}' is not supported.")
    if group not in GH_SENSITIVE_GROUPS:
        return GhCommand(group=group)

    rest = tok_objs[group_idx + 1:]
    if group == "api":
        return _parse_gh_api(rest, base_dir)

    verb, _vidx, err = _find_gh_verb(group, rest, pattern_takes_value=False)
    if group == "release" and any(t.value == "-p" for t in rest) and verb != "download":
        p_verb, _pidx, p_err = _find_gh_verb(group, rest, pattern_takes_value=True)
        if not p_err and p_verb == "download":
            verb, err = p_verb, ""
    if err:
        return GhCommand(group=group, unsupported_reason=err)
    if verb.startswith("$"):
        return GhCommand(group=group, unsupported_reason=f"Dynamic gh {group} subcommand '{verb}' is not supported.")

    guard_action = None
    if group == "workflow" and verb == "run":
        guard_action = ("force_ask", "gh workflow run requires confirmation.")
    elif group == "release" and verb in GH_GUARD_VERBS["release"]:
        guard_action = ("force_ask", f"gh release {verb} requires confirmation.")

    is_post = verb in GH_POST_VERBS[group]
    post_files = []
    if is_post:
        post_files, file_err = _extract_gh_post_files(group, verb, rest, base_dir)
        if file_err:
            return GhCommand(group=group, verb=verb, is_post=True, guard_action=guard_action, unsupported_reason=file_err)

    return GhCommand(group=group, verb=verb, is_post=is_post, guard_action=guard_action, post_files=tuple(post_files))


def _extract_shell_c_script(tokens):
    i, n, has_c = 1, len(tokens), False
    while i < n:
        val = tokens[i].value
        if val == "--":
            i += 1
            break
        if val in ("-o", "+o", "-O", "+O", "--rcfile", "--init-file"):
            i += 2
        elif val.startswith("--") or (val.startswith("+") and len(val) > 1):
            i += 1
        elif val.startswith("-") and len(val) > 1:
            if "c" in val[1:]:
                has_c = True
            i += 2 if val[1:].endswith(("o", "O")) else 1
        else:
            break
    return tokens[i] if (has_c and i < n) else None


def _parse_cd(tokens, track_dir, prev_dir):
    i, n = 1, len(tokens)
    while i < n:
        val = tokens[i].value
        if val == "--":
            i += 1
            break
        if val in ("-L", "-P", "-e", "-@"):
            i += 1
        else:
            break
    if i >= n:
        return (os.path.expanduser("~"), track_dir, [])
    target_tok = tokens[i]
    if target_tok.value == "-":
        return (prev_dir, track_dir, []) if prev_dir else (track_dir, prev_dir, [])
    span = _make_mask_span(target_tok, "<dir>")
    return (resolve_dir(track_dir, target_tok.value), track_dir, [span] if span else [])


def apply_masks(cmd, spans):
    """Replace only the recorded spans in cmd (never global string replacement)."""
    valid = sorted(
        (s for s in spans if 0 <= s.start <= s.end <= len(cmd)),
        key=lambda s: (s.start, s.end),
    )
    out, cursor = [], 0
    for span in valid:
        if span.start < cursor:
            continue
        out.append(cmd[cursor:span.start])
        out.append(span.replacement)
        cursor = span.end
    out.append(cmd[cursor:])
    return "".join(out)


def analyze_command(cmd, cwd=""):
    """Classify a shell command and extract parsed commands, targets, and masks."""
    if not isinstance(cmd, str):
        return Analysis(outcome=ERROR, reason="Command must be a string.")
    if not cmd.strip():
        return Analysis(outcome=NO_SCAN, masked_command=cmd)

    base_cwd = cwd or os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()
    full_sensitive = text_mentions_sensitive(cmd)

    commands, dir_spans = [], []
    commit_targets, commit_file_cands, post_file_cands = [], [], []
    needs_commit = needs_post = False
    unsupported_reason = ""

    def set_unsupported(reason):
        nonlocal unsupported_reason
        if not unsupported_reason:
            unsupported_reason = reason

    def process_events(events, start_dir, start_prev, start_env, depth):
        nonlocal needs_commit, needs_post
        if depth > MAX_RECURSION_DEPTH:
            set_unsupported("Command nesting exceeds supported depth.")
            return
        track_dir, prev_dir = start_dir, start_prev
        track_env = dict(start_env)
        scope_stack = []

        for kind, payload in events:
            if kind == "syntax_error":
                err_msg, snippet = payload
                if full_sensitive or text_mentions_sensitive(snippet):
                    set_unsupported(f"Unsupported shell syntax in sensitive command: {err_msg}")
            elif kind == "push_scope":
                scope_stack.append((track_dir, prev_dir, dict(track_env)))
                commands.append(ParsedCommand(scope_op="push"))
            elif kind == "pop_scope":
                if scope_stack:
                    track_dir, prev_dir, track_env = scope_stack.pop()
                commands.append(ParsedCommand(scope_op="pop"))
            elif kind == "isolated":
                commands.append(ParsedCommand(scope_op="push"))
                process_events(payload, track_dir, prev_dir, track_env, depth + 1)
                commands.append(ParsedCommand(scope_op="pop"))
            elif kind == "segment":
                seg_toks, _raw_seg = payload
                argv_toks, redir_targets = strip_redirections(seg_toks)
                redir_tuple = tuple(redir_targets)
                rem_toks, seg_env, eff_dir, w_spans, is_lookup, extra_evts, w_err = strip_wrappers(
                    argv_toks, track_dir, depth=depth, full_cmd_sensitive=full_sensitive,
                )
                dir_spans.extend(w_spans)
                if extra_evts:
                    commands.append(ParsedCommand(scope_op="push", seg_env=dict(seg_env)))
                    process_events(extra_evts, eff_dir, prev_dir, {**track_env, **seg_env}, depth + 1)
                    commands.append(ParsedCommand(scope_op="pop"))
                if w_err:
                    set_unsupported(w_err)
                    continue
                if is_lookup:
                    commands.append(ParsedCommand(
                        "command", tuple(t.value for t in argv_toks), tuple(argv_toks),
                        seg_env, eff_dir, is_lookup=True, redir_targets=redir_tuple,
                    ))
                    continue
                if not rem_toks:
                    if seg_env:
                        for k in ("GIT_DIR", "GIT_WORK_TREE"):
                            if k in seg_env:
                                track_env[k] = seg_env[k]
                        commands.append(ParsedCommand(
                            "", (), tuple(argv_toks), seg_env, eff_dir,
                            is_pure_env=True, redir_targets=redir_tuple,
                        ))
                    continue

                prog = os.path.basename(rem_toks[0].value)
                tok_vals = tuple(t.value for t in rem_toks)
                raw_tuple = tuple(rem_toks)
                eff_env = {**track_env, **seg_env}

                if rem_toks[0].value.startswith("$") and full_sensitive and depth > 0:
                    set_unsupported("Dynamic command inside nested shell/eval referencing sensitive git/gh command.")
                    continue
                if prog == "export":
                    for tv in tok_vals[1:]:
                        if "=" in tv:
                            k, v = tv.split("=", 1)
                            if k in ("GIT_DIR", "GIT_WORK_TREE"):
                                track_env[k] = v
                    commands.append(ParsedCommand(prog, tok_vals, raw_tuple, seg_env, eff_dir, redir_targets=redir_tuple))
                elif prog == "unset":
                    for tv in tok_vals[1:]:
                        track_env.pop(tv, None)
                    commands.append(ParsedCommand(prog, tok_vals, raw_tuple, seg_env, eff_dir, redir_targets=redir_tuple))
                elif prog == "cd":
                    track_dir, prev_dir, cd_spans = _parse_cd(rem_toks, track_dir, prev_dir)
                    dir_spans.extend(cd_spans)
                    commands.append(ParsedCommand(prog, tok_vals, raw_tuple, seg_env, track_dir, redir_targets=redir_tuple))
                elif prog in SHELL_PROGS:
                    script_tok = _extract_shell_c_script(rem_toks)
                    commands.append(ParsedCommand(prog, tok_vals, raw_tuple, seg_env, eff_dir, redir_targets=redir_tuple))
                    if script_tok is not None:
                        child_map = _child_char_map(script_tok)
                        commands.append(ParsedCommand(scope_op="push", seg_env=dict(seg_env)))
                        process_events(
                            lex_shell(script_tok.value, child_map, depth + 1),
                            eff_dir, prev_dir, eff_env, depth + 1,
                        )
                        commands.append(ParsedCommand(scope_op="pop"))
                    elif any(t.value.startswith("$") for t in rem_toks[1:]) and text_mentions_sensitive(" ".join(t.value for t in rem_toks[1:])):
                        set_unsupported("Dynamic shell options with sensitive git/gh command.")
                elif prog == "eval":
                    eval_args = rem_toks[2:] if len(rem_toks) > 1 and rem_toks[1].value == "--" else rem_toks[1:]
                    commands.append(ParsedCommand(prog, tok_vals, raw_tuple, seg_env, eff_dir, redir_targets=redir_tuple))
                    if eval_args:
                        joined = " ".join(t.value for t in eval_args)
                        if full_sensitive or text_mentions_sensitive(joined):
                            child_map = _child_char_map(eval_args[0]) if len(eval_args) == 1 else _UNMAPPABLE
                            process_events(
                                lex_shell(joined, child_map, depth + 1),
                                eff_dir, prev_dir, eff_env, depth + 1,
                            )
                elif prog == "git":
                    git_info = parse_git_command(
                        rem_toks, eff_dir, full_cmd_sensitive=full_sensitive, seg_env=eff_env,
                    )
                    dir_spans.extend(git_info.dir_spans)
                    if git_info.unsupported_reason:
                        set_unsupported(git_info.unsupported_reason)
                    elif git_info.subcmd == "commit":
                        needs_commit = True
                        target = {"dir": git_info.repo_dir, "git_dir": git_info.git_dir, "work_tree": git_info.work_tree}
                        if target not in commit_targets:
                            commit_targets.append(target)
                        commit_file_cands.extend(git_info.commit_files)
                    commands.append(ParsedCommand(
                        prog, tok_vals, raw_tuple, seg_env, eff_dir,
                        git_info=git_info, redir_targets=redir_tuple,
                    ))
                elif prog == "gh":
                    gh_info = parse_gh_command(rem_toks, eff_dir)
                    if gh_info.unsupported_reason:
                        set_unsupported(gh_info.unsupported_reason)
                    elif gh_info.is_post:
                        needs_post = True
                        post_file_cands.extend(gh_info.post_files)
                    commands.append(ParsedCommand(
                        prog, tok_vals, raw_tuple, seg_env, eff_dir,
                        gh_info=gh_info, redir_targets=redir_tuple,
                    ))
                else:
                    commands.append(ParsedCommand(
                        prog, tok_vals, raw_tuple, seg_env, eff_dir, redir_targets=redir_tuple,
                    ))

    process_events(lex_shell(cmd, None, 0), base_cwd, None, {}, 0)

    all_file_paths = []
    seen_all = set()
    for cand in commit_file_cands + post_file_cands:
        if cand.path not in seen_all:
            seen_all.add(cand.path)
            all_file_paths.append(cand.path)

    if unsupported_reason:
        return Analysis(
            UNSUPPORTED, False, False, unsupported_reason, cmd,
            commands=tuple(commands), all_file_paths=tuple(all_file_paths),
        )

    mask_spans = list(dir_spans)
    commit_files, post_files = [], []
    for cands, dest in ((commit_file_cands, commit_files), (post_file_cands, post_files)):
        seen = set()
        for cand in cands:
            if os.path.isfile(cand.path):
                if cand.path not in seen:
                    seen.add(cand.path)
                    dest.append(cand.path)
                if cand.mask_span is not None:
                    mask_spans.append(cand.mask_span)

    masked_command = apply_masks(cmd, mask_spans) if (needs_commit or needs_post) else cmd
    outcome = SCAN_POST if needs_post else (SCAN_COMMIT if needs_commit else NO_SCAN)
    return Analysis(
        outcome, needs_commit, needs_post, "", masked_command,
        tuple(commit_targets), tuple(commit_files), tuple(post_files),
        tuple(commands), tuple(all_file_paths),
    )


def classify_command(cmd, cwd=""):
    """Classify a shell command and return a JSON-serializable dict."""
    return analyze_command(cmd, cwd).to_dict()


def classify_hook_payload(raw_text):
    """Strictly validate hook JSON input and return a classification dict."""
    try:
        data = json.loads(raw_text)
    except Exception:
        return Analysis(outcome=ERROR, reason="Malformed hook JSON.").to_dict()
    if not isinstance(data, dict):
        return Analysis(outcome=ERROR, reason="Hook JSON root must be an object.").to_dict()
    tool_input = data.get("tool_input")
    if not isinstance(tool_input, dict):
        return Analysis(outcome=ERROR, reason="Hook JSON tool_input must be an object.").to_dict()
    if "command" not in tool_input or not isinstance(tool_input["command"], str):
        return Analysis(outcome=ERROR, reason="Hook JSON tool_input.command must be a string.").to_dict()
    cmd = tool_input["command"]
    cwd = data.get("cwd")
    if cwd is not None and not isinstance(cwd, str):
        return Analysis(outcome=ERROR, reason="Hook JSON cwd must be a string.").to_dict()
    return classify_command(cmd, cwd or "")


def _emit_result_dir(result, out_dir):
    outcome = result.get("outcome")
    needs_commit = result.get("needs_commit")
    needs_post = result.get("needs_post")
    reason = result.get("reason", "")
    masked_command = result.get("masked_command", "")
    commit_targets = result.get("commit_targets", [])
    commit_files = result.get("commit_files", [])
    post_files = result.get("post_files", [])

    if outcome not in OUTCOMES:
        raise ValueError(f"Invalid outcome: {outcome!r}")
    if not isinstance(needs_commit, bool) or not isinstance(needs_post, bool):
        raise ValueError("Invalid needs_commit/needs_post")
    if not isinstance(reason, str) or not isinstance(masked_command, str):
        raise ValueError("Invalid reason/masked_command")
    if outcome == NO_SCAN and (needs_commit or needs_post):
        raise ValueError("Inconsistent NO_SCAN flags")
    if outcome in (SCAN_COMMIT, SCAN_POST) and not (needs_commit or needs_post):
        raise ValueError("Inconsistent SCAN flags")

    for name, text in (
        ("outcome", outcome),
        ("needs_commit", "1" if needs_commit else "0"),
        ("needs_post", "1" if needs_post else "0"),
        ("reason", reason),
        ("masked_command", masked_command),
    ):
        with open(os.path.join(out_dir, name), "w", encoding="utf-8") as fh:
            fh.write(text)

    with open(os.path.join(out_dir, "commit_targets"), "wb") as fh:
        for item in commit_targets:
            for key in ("dir", "git_dir", "work_tree"):
                val = item.get(key, "")
                if not isinstance(val, str):
                    raise ValueError("Invalid commit_targets entry")
                fh.write(val.encode("utf-8") + b"\0")

    for name, paths in (("commit_files", commit_files), ("post_files", post_files)):
        with open(os.path.join(out_dir, name), "wb") as fh:
            for p in paths:
                if not isinstance(p, str):
                    raise ValueError(f"Invalid {name} entry")
                fh.write(p.encode("utf-8") + b"\0")


def main(argv=None):
    parser = argparse.ArgumentParser(description="Shared shell command classifier.")
    parser.add_argument(
        "--hook-json", action="store_true",
        help="Read PreToolUse hook JSON from stdin and write classification JSON to stdout.",
    )
    parser.add_argument(
        "--emit-dir", default="",
        help="Write unpacked classification fields directly into this directory.",
    )
    args = parser.parse_args(argv)
    if not args.hook_json:
        parser.error("--hook-json is required")
    try:
        result = classify_hook_payload(sys.stdin.read())
    except Exception as exc:
        result = Analysis(outcome=ERROR, reason=f"Classifier error: {exc}").to_dict()
    if args.emit_dir:
        _emit_result_dir(result, args.emit_dir)
    else:
        print(json.dumps(result))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
