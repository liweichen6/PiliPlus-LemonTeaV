"""Shared shell command classifier for privacy and guard hooks.

Dependency-free Python 3.9+ stdlib module. Never executes or evaluates any
inspected command. Used directly by `.agents/hooks/guard.py` and via
`--hook-json` CLI mode by `.claude/hooks/privacy_check.sh`.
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

ENV_ASSIGN_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
REDIR_PREFIX_RE = re.compile(r"^(?:[0-9]*)(?:<<-|<<<|<<|>>|<>|>&|<&|&>>|&>|>|<)(.*)$")
REDIR_OP_ONLY_RE = re.compile(r"^(?:[0-9]*)(?:<<-|<<<|<<|>>|<>|>&|<&|&>>|&>|>|<)$")

SENSITIVE_GIT_RE = re.compile(r"(?:^|[^A-Za-z0-9_.-])git\b")
SENSITIVE_GIT_VERB_RE = re.compile(r"\b(?:commit|push)\b")
SENSITIVE_GH_RE = re.compile(r"(?:^|[^A-Za-z0-9_.-])gh\b")
SENSITIVE_GH_GROUP_RE = re.compile(r"\b(?:pr|issue|release|workflow|api)\b")

SHELL_PROGS = frozenset({"sh", "bash", "zsh", "dash", "ksh"})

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

GIT_COMMIT_LONG_VALUE_FLAGS = frozenset({
    "--message", "--author", "--date", "--reuse-message", "--reedit-message",
    "--fixup", "--squash", "--cleanup", "--untracked-files",
    "--pathspec-from-file", "--trailer",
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
    "--raw-field", "--field", "--body", "--body-file", "--input",
})
GH_MID_VALUE_SHORT = frozenset({"R", "r", "A", "t", "n", "D", "O", "f", "F", "b"})
GH_MID_BOOL_LONG = frozenset({
    "--help", "--prerelease", "--draft", "--latest", "--verify-tag",
    "--generate-notes", "--clobber", "--skip-existing", "--cleanup-tag",
    "--yes", "--web",
})
GH_MID_BOOL_SHORT = frozenset({"h", "p", "y", "w"})

GH_POST_UNAMBIGUOUS_VALUE_LONG = frozenset({
    "--repo", "--hostname", "--title", "--body", "--notes", "--notes-start-tag",
    "--base", "--head", "--template", "--subject", "--author-email",
    "--match-head-commit", "--target", "--tag", "--discussion-category",
    "--reason", "--ref", "--pattern", "--archive", "--dir", "--output",
    "--milestone", "--assignee", "--reviewer", "--project", "--label",
    "--add-assignee", "--remove-assignee", "--add-label", "--remove-label",
    "--add-project", "--remove-project", "--add-reviewer", "--remove-reviewer",
})
GH_POST_UNAMBIGUOUS_VALUE_SHORT = frozenset({"R", "t", "b", "B", "H", "T", "n", "A", "D", "O"})
GH_POST_FILE_LONG = frozenset({"--body-file", "--notes-file", "--input"})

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


class Token(NamedTuple):
    value: str
    start: int
    end: int
    char_spans: List[Tuple[int, int]]
    has_subst: bool = False
    starts_quoted: bool = False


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
    if char_map is None:
        return (start, end)
    if not char_map or start < 0 or end > len(char_map) or start >= end:
        return None
    return (char_map[start][0], char_map[end - 1][1])


def _slice_char_map(start, end, char_map):
    if char_map is None:
        return [(idx, idx + 1) for idx in range(start, end)]
    return char_map[start:end]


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
    chars, spans = [], []
    escapable = {"$", "`", "\\", '"'} if in_double else {"$", "`", "\\"}
    i, n = 0, len(text)
    while i < n:
        if text[i] == "\\" and i + 1 < n and text[i + 1] in escapable:
            chars.append(text[i + 1])
            spans.append((base_spans[i][0], base_spans[i + 1][1]))
            i += 2
        else:
            chars.append(text[i])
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


def _scan_cmd_subst(text, start_idx):
    """Find matching ')' for `$(` / `<(` / `>(` respecting quotes and heredocs."""
    n, i, depth = len(text), start_idx, 1
    in_single = in_double = False
    pending_heredocs = []
    word_start = True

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
            elif ch == "$" and i + 1 < n and text[i + 1] == "(":
                end_p, err = _scan_cmd_subst(text, i + 2)
                if err:
                    return (-1, err)
                i = end_p + 1
            elif ch == "`":
                end_bt = _scan_backtick(text, i + 1)
                if end_bt == -1:
                    return (-1, "Unclosed backtick command substitution.")
                i = end_bt + 1
            else:
                i += 1
            continue

        if ch == "\\" and i + 1 < n:
            i += 2
            word_start = False
        elif ch == "'":
            in_single, word_start = True, False
            i += 1
        elif ch == '"':
            in_double, word_start = True, False
            i += 1
        elif ch == "$" and i + 1 < n and text[i + 1] == "'":
            i += 2
            while i < n and text[i] != "'":
                i += 2 if text[i] == "\\" else 1
            if i >= n:
                return (-1, "Unclosed ANSI-C quote inside command substitution.")
            word_start = False
            i += 1
        elif ch == "$" and i + 1 < n and text[i + 1] == "(":
            depth += 1
            word_start = True
            i += 2
        elif ch == "`":
            end_bt = _scan_backtick(text, i + 1)
            if end_bt == -1:
                return (-1, "Unclosed backtick command substitution.")
            word_start = False
            i = end_bt + 1
        elif ch == "#" and word_start:
            nl = text.find("\n", i)
            i = n if nl == -1 else nl
        elif ch == "<" and i + 1 < n and text[i + 1] == "<" and (i + 2 >= n or text[i + 2] != "<"):
            strip_tabs = i + 2 < n and text[i + 2] == "-"
            delim, quoted, new_pos = _parse_heredoc_delim(text, i + (3 if strip_tabs else 2))
            if delim is not None:
                pending_heredocs.append((delim, strip_tabs, quoted))
                i, word_start = new_pos, True
            else:
                i, word_start = i + 1, False
        elif ch == "\n":
            i += 1
            if pending_heredocs:
                i, _bodies, err = _consume_heredocs(text, i, pending_heredocs)
                pending_heredocs = []
                if err:
                    return (-1, err)
            word_start = True
        elif ch == "(":
            depth += 1
            word_start = True
            i += 1
        elif ch == ")":
            depth -= 1
            if depth == 0:
                return (i, "")
            word_start = True
            i += 1
        else:
            word_start = ch in " \t;|&"
            i += 1

    return (-1, "Unbalanced command substitution.")


def _extract_unquoted_heredoc_substs(body_text, body_offset, char_map, depth):
    events = []
    i, n = 0, len(body_text)
    while i < n:
        ch = body_text[i]
        if ch == "\\" and i + 1 < n:
            i += 2
        elif ch == "$" and i + 1 < n and body_text[i + 1] == "(":
            end_p, err = _scan_cmd_subst(body_text, i + 2)
            if err:
                events.append(("syntax_error", (err, body_text[i:])))
                return events
            inner_map = _slice_char_map(body_offset + i + 2, body_offset + end_p, char_map)
            events.append(("isolated", lex_shell(body_text[i + 2:end_p], inner_map, depth + 1)))
            i = end_p + 1
        elif ch == "`":
            end_bt = _scan_backtick(body_text, i + 1)
            if end_bt == -1:
                events.append(("syntax_error", ("Unclosed backtick in heredoc.", body_text[i:])))
                return events
            raw_map = _slice_char_map(body_offset + i + 1, body_offset + end_bt, char_map)
            inner, inner_map = _unescape_backtick(body_text[i + 1:end_bt], raw_map, False)
            events.append(("isolated", lex_shell(inner, inner_map, depth + 1)))
            i = end_bt + 1
        else:
            i += 1
    return events


def lex_shell(text, char_map=None, depth=0):
    """Lex shell text into structured events without executing anything."""
    if depth > MAX_RECURSION_DEPTH:
        return [("syntax_error", ("Command substitution nesting exceeds limit.", text))]

    events, tokens, pending_heredocs = [], [], []
    seg_start = paren_depth = 0
    buf, buf_spans = [], []
    tok_start = -1
    tok_has_subst = tok_starts_quoted = in_word = False

    def flush_token(end_pos):
        nonlocal buf, buf_spans, tok_start, tok_has_subst, tok_starts_quoted, in_word
        if not in_word:
            return
        mapped = _map_span(tok_start, end_pos, char_map)
        s_idx, e_idx = mapped if mapped is not None else (-1, -1)
        tokens.append(Token("".join(buf), s_idx, e_idx, buf_spans, tok_has_subst, tok_starts_quoted))
        buf, buf_spans = [], []
        tok_start = -1
        tok_has_subst = tok_starts_quoted = in_word = False

    def flush_segment(end_pos):
        nonlocal tokens, seg_start
        flush_token(end_pos)
        if tokens:
            events.append(("segment", (tokens, text[seg_start:end_pos])))
            tokens = []
        seg_start = end_pos

    def append_char(ch, src_start, src_end):
        nonlocal tok_start, in_word
        if not in_word:
            tok_start, in_word = src_start, True
        buf.append(ch)
        mapped = _map_span(src_start, src_end, char_map)
        buf_spans.append(mapped if mapped is not None else (-1, -1))

    def consume_cmd_subst(open_pos, open_len):
        nonlocal tok_has_subst
        end_p, err = _scan_cmd_subst(text, open_pos + open_len)
        if err:
            events.append(("syntax_error", (err, text[seg_start:])))
            return -1
        inner_map = _slice_char_map(open_pos + open_len, end_p, char_map)
        events.append(("isolated", lex_shell(text[open_pos + open_len:end_p], inner_map, depth + 1)))
        tok_has_subst = True
        for k in range(open_pos, end_p + 1):
            append_char(text[k], k, k + 1)
        return end_p + 1

    def consume_backtick(open_pos, in_double):
        nonlocal tok_has_subst
        end_bt = _scan_backtick(text, open_pos + 1)
        if end_bt == -1:
            events.append(("syntax_error", ("Unclosed backtick command substitution.", text[seg_start:])))
            return -1
        raw_map = _slice_char_map(open_pos + 1, end_bt, char_map)
        inner, inner_map = _unescape_backtick(text[open_pos + 1:end_bt], raw_map, in_double)
        events.append(("isolated", lex_shell(inner, inner_map, depth + 1)))
        tok_has_subst = True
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
                    events.extend(_extract_unquoted_heredoc_substs(body_text, body_offset, char_map, depth))
                if err:
                    events.append(("syntax_error", (err, text[seg_start:])))
                    return events
            seg_start = i
        elif ch == ";":
            flush_segment(i)
            i += 2 if (i + 1 < n and text[i + 1] == ";") else 1
            seg_start = i
        elif ch == "|":
            flush_segment(i)
            i += 2 if (i + 1 < n and text[i + 1] in "|&") else 1
            seg_start = i
        elif ch == "&":
            if in_word and buf and buf[-1] in (">", "<"):
                append_char(ch, i, i + 1)
                i += 1
            elif i + 1 < n and text[i + 1] == ">":
                append_char("&", i, i + 1)
                append_char(">", i + 1, i + 2)
                i += 2
                if i < n and text[i] == ">":
                    append_char(">", i, i + 1)
                    i += 1
            else:
                flush_segment(i)
                i += 2 if (i + 1 < n and text[i + 1] == "&") else 1
                seg_start = i
        elif ch == "(":
            if in_word and len(buf) == 1 and buf[0] in ("<", ">"):
                i = consume_cmd_subst(i, 1)
                if i < 0:
                    return events
            else:
                flush_segment(i)
                paren_depth += 1
                events.append(("push_scope", None))
                i += 1
                seg_start = i
        elif ch == ")":
            flush_segment(i)
            if paren_depth <= 0:
                events.append(("syntax_error", ("Unmatched closing parenthesis.", text[seg_start:])))
                return events
            paren_depth -= 1
            events.append(("pop_scope", None))
            i += 1
            seg_start = i
        elif ch == "<" and i + 1 < n and text[i + 1] == "<" and (i + 2 >= n or text[i + 2] != "<"):
            flush_token(i)
            strip_tabs = i + 2 < n and text[i + 2] == "-"
            delim, quoted, new_pos = _parse_heredoc_delim(text, i + (3 if strip_tabs else 2))
            if delim is not None:
                pending_heredocs.append((delim, strip_tabs, quoted))
                i = new_pos
            else:
                append_char(ch, i, i + 1)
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
                elif c == "$" and i + 1 < n and text[i + 1] == "(":
                    i = consume_cmd_subst(i, 2)
                    if i < 0:
                        return events
                elif c == "`":
                    i = consume_backtick(i, True)
                    if i < 0:
                        return events
                else:
                    append_char(c, i, i + 1)
                    i += 1
            if not closed:
                events.append(("syntax_error", ("Unclosed double quote.", text[seg_start:])))
                return events
        elif ch == "$" and i + 1 < n and text[i + 1] == "(":
            if not in_word:
                tok_start, in_word = i, True
            i = consume_cmd_subst(i, 2)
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
            append_char(ch, i, i + 1)
            i += 1

    flush_segment(n)
    if pending_heredocs:
        events.append(("syntax_error", (f"Unclosed heredoc delimiter '{pending_heredocs[0][0]}'.", text[seg_start:])))
    elif paren_depth > 0:
        events.append(("syntax_error", ("Unclosed subshell parenthesis.", text[seg_start:])))
    return events


def split_shell_segments(cmd):
    """Return tokenized string segments from cmd, including command substitutions."""
    results = []

    def walk(evts):
        for kind, payload in evts:
            if kind == "segment":
                results.append([t.value for t in payload[0]])
            elif kind == "isolated":
                walk(payload)

    walk(lex_shell(cmd))
    return results


def _remaining_has_sensitive_prog(tokens, start_idx):
    return any(
        os.path.basename(t.value) in ("git", "gh") or t.value.startswith("$")
        for t in tokens[start_idx:]
    )


def strip_wrappers(tokens, effective_dir):
    """Strip env assignments, prefix redirections, and env/command/exec wrappers."""
    seg_env, dir_spans, extra_scripts = {}, [], []
    i, n = 0, len(tokens)

    def fail(msg):
        return ([], seg_env, effective_dir, dir_spans, False, extra_scripts, msg)

    while i < n:
        tok = tokens[i]
        val = tok.value
        if not tok.starts_quoted and ENV_ASSIGN_RE.match(val):
            k, v = val.split("=", 1)
            seg_env[k] = v
            i += 1
            continue
        if not tok.starts_quoted and REDIR_PREFIX_RE.match(val):
            i += 2 if REDIR_OP_ONLY_RE.match(val) else 1
            continue

        prog = os.path.basename(val)
        if prog == "env":
            i += 1
            while i < n:
                etok, eval_s = tokens[i], tokens[i].value
                if eval_s == "--":
                    i += 1
                    break
                if not etok.starts_quoted and ENV_ASSIGN_RE.match(eval_s):
                    k, v = eval_s.split("=", 1)
                    seg_env[k] = v
                    i += 1
                elif eval_s in ("-", "-i", "--ignore-environment", "-0", "--null", "-v", "--debug"):
                    i += 1
                elif eval_s in ("-u", "--unset", "-P", "-a"):
                    if i + 1 >= n:
                        return fail(f"Missing value for env {eval_s}.") if _remaining_has_sensitive_prog(tokens, i + 1) else fail("")
                    i += 2
                elif eval_s.startswith(("-u", "--unset=", "-P", "-a")):
                    i += 1
                elif eval_s in ("-C", "--chdir"):
                    if i + 1 >= n:
                        return fail(f"Missing directory for env {eval_s}.")
                    dir_tok = tokens[i + 1]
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
                elif eval_s.startswith("-C") and len(eval_s) > 2:
                    effective_dir = resolve_dir(effective_dir, eval_s[2:])
                    span = _make_mask_span(etok, "-C<dir>")
                    if span:
                        dir_spans.append(span)
                    i += 1
                elif eval_s in ("-S", "--split-string"):
                    if i + 1 >= n:
                        return fail(f"Missing value for env {eval_s}.")
                    extra_scripts.append(tokens[i + 1])
                    i += 2
                elif eval_s.startswith(("--split-string=", "-S")):
                    raw_s = eval_s.split("=", 1)[1] if eval_s.startswith("--split-string=") else eval_s[2:]
                    extra_scripts.append(Token(raw_s, -1, -1, [], etok.has_subst))
                    i += 1
                elif eval_s.startswith("-"):
                    if _remaining_has_sensitive_prog(tokens, i + 1):
                        return fail(f"Unsupported env flag '{eval_s}'.")
                    i += 1
                else:
                    break
            continue

        if prog == "command":
            i += 1
            while i < n:
                cval = tokens[i].value
                if cval == "--":
                    i += 1
                    break
                if cval.startswith("-") and not cval.startswith("--") and len(cval) > 1:
                    chars = set(cval[1:])
                    if chars & {"v", "V"}:
                        return ([], seg_env, effective_dir, dir_spans, True, extra_scripts, "")
                    if chars <= {"p"}:
                        i += 1
                        continue
                if cval.startswith("-"):
                    if _remaining_has_sensitive_prog(tokens, i + 1):
                        return fail(f"Unsupported command flag '{cval}'.")
                    i += 1
                    continue
                break
            continue

        if prog == "exec":
            i += 1
            while i < n:
                xval = tokens[i].value
                if xval == "--":
                    i += 1
                    break
                if xval in ("-c", "-l") or (xval.startswith("-a") and len(xval) > 2):
                    i += 1
                elif xval == "-a":
                    if i + 1 >= n:
                        return fail("Missing arg0 for exec -a.") if _remaining_has_sensitive_prog(tokens, i + 1) else fail("")
                    i += 2
                elif xval.startswith("-"):
                    if _remaining_has_sensitive_prog(tokens, i + 1):
                        return fail(f"Unsupported exec flag '{xval}'.")
                    i += 1
                else:
                    break
            continue

        break

    return (tokens[i:], seg_env, effective_dir, dir_spans, False, extra_scripts, "")


def _ensure_tokens(tokens):
    return [t if isinstance(t, Token) else Token(t, -1, -1, []) for t in tokens]


def parse_git_command(tokens, base_dir, full_cmd_sensitive=False):
    """Parse a `git` command from Token or string sequence."""
    tok_objs = _ensure_tokens(tokens)
    repo_dir, git_dir, work_tree = base_dir, "", ""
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
            if flag in ("--git-dir", "--work-tree"):
                resolved = resolve_dir(repo_dir, flag_val)
                if flag == "--git-dir":
                    git_dir = resolved
                else:
                    work_tree = resolved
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
                cand = _make_file_candidate(subcmd_args[j + 1].value, repo_dir, subcmd_args[j + 1], "<file>")
                if cand:
                    commit_files.append(cand)
                j += 2
            elif aval.startswith(("--file=", "--template=")):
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
                            cand = _make_file_candidate(aval[k + 1:], repo_dir, atok, f"{aval[:k + 1]}<file>")
                        else:
                            if j + 1 >= m:
                                return GitCommand(unsupported_reason=f"Missing path for git commit -{c}.")
                            cand = _make_file_candidate(subcmd_args[j + 1].value, repo_dir, subcmd_args[j + 1], "<file>")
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


def _add_key_at_file_candidate(post_files, raw_rhs, base_dir, tok, prefix=""):
    kv = _split_key_at_file(raw_rhs)
    if kv is not None:
        key, raw_path = kv
        cand = _make_file_candidate(raw_path, base_dir, tok, f"{prefix}{key}=@<file>")
        if cand:
            post_files.append(cand)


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
            cand = _make_file_candidate(args[j + 1].value, base_dir, args[j + 1], "<file>")
            if cand:
                post_files.append(cand)
            j += 2
        elif val.startswith("--input="):
            is_write = True
            cand = _make_file_candidate(val.split("=", 1)[1], base_dir, tok, "--input=<file>")
            if cand:
                post_files.append(cand)
            j += 1
        elif val in ("--field", "--raw-field"):
            if j + 1 >= m:
                return GhCommand(group="api", unsupported_reason=f"Missing value for gh api {val}.")
            is_write = True
            _add_key_at_file_candidate(post_files, args[j + 1].value, base_dir, args[j + 1])
            j += 2
        elif val.startswith(("--field=", "--raw-field=")):
            is_write = True
            flag, rhs = val.split("=", 1)
            _add_key_at_file_candidate(post_files, rhs, base_dir, tok, f"{flag}=")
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
                if c in ("f", "F"):
                    is_write = True
                    if k + 1 < len(val):
                        raw_rhs = val[k + 1:]
                        eq = "=" if raw_rhs.startswith("=") else ""
                        _add_key_at_file_candidate(
                            post_files, raw_rhs[len(eq):], base_dir, tok, f"{val[:k + 1]}{eq}"
                        )
                    else:
                        if j + 1 >= m:
                            return GhCommand(group="api", unsupported_reason=f"Missing value for gh api -{c}.")
                        _add_key_at_file_candidate(post_files, args[j + 1].value, base_dir, args[j + 1])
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


def _extract_gh_post_files(args, base_dir):
    post_files = []
    j, m = 0, len(args)

    while j < m:
        tok, val = args[j], args[j].value
        if val == "--":
            break
        if val in GH_POST_FILE_LONG:
            if j + 1 >= m:
                return ([], f"Missing path for gh {val}.")
            cand = _make_file_candidate(args[j + 1].value, base_dir, args[j + 1], "<file>")
            if cand:
                post_files.append(cand)
            j += 2
        elif any(val.startswith(f + "=") for f in GH_POST_FILE_LONG):
            flag, raw_path = val.split("=", 1)
            cand = _make_file_candidate(raw_path, base_dir, tok, f"{flag}=<file>")
            if cand:
                post_files.append(cand)
            j += 1
        elif val in GH_POST_UNAMBIGUOUS_VALUE_LONG:
            j += 2
        elif val.startswith("--"):
            j += 1
        elif val.startswith("-") and len(val) > 1:
            k = 1
            while k < len(val):
                c = val[k]
                if c == "F":
                    if k + 1 < len(val):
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
                            return ([], "Missing path for gh -F.")
                        ftok = args[j + 1]
                        kv = _split_key_at_file(ftok.value)
                        if kv is not None:
                            cand = _make_file_candidate(kv[1], base_dir, ftok, f"{kv[0]}=@<file>")
                        else:
                            cand = _make_file_candidate(ftok.value, base_dir, ftok, "<file>")
                        j += 1
                    if cand:
                        post_files.append(cand)
                    break
                if c in GH_POST_UNAMBIGUOUS_VALUE_SHORT:
                    if k + 1 >= len(val):
                        j += 1
                    break
                k += 1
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
        post_files, file_err = _extract_gh_post_files(rest, base_dir)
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

    def process_events(events, start_dir, start_prev, depth):
        nonlocal needs_commit, needs_post
        if depth > MAX_RECURSION_DEPTH:
            set_unsupported("Command nesting exceeds supported depth.")
            return
        track_dir, prev_dir, scope_stack = start_dir, start_prev, []

        for kind, payload in events:
            if kind == "syntax_error":
                err_msg, snippet = payload
                if full_sensitive or text_mentions_sensitive(snippet):
                    set_unsupported(f"Unsupported shell syntax in sensitive command: {err_msg}")
            elif kind == "push_scope":
                scope_stack.append((track_dir, prev_dir))
            elif kind == "pop_scope":
                if scope_stack:
                    track_dir, prev_dir = scope_stack.pop()
            elif kind == "isolated":
                process_events(payload, track_dir, prev_dir, depth + 1)
            elif kind == "segment":
                raw_toks, _raw_seg = payload
                rem_toks, seg_env, eff_dir, w_spans, is_lookup, extra_scripts, w_err = strip_wrappers(raw_toks, track_dir)
                dir_spans.extend(w_spans)
                if w_err:
                    set_unsupported(w_err)
                    continue
                for script_tok in extra_scripts:
                    child_map = script_tok.char_spans if len(script_tok.char_spans) == len(script_tok.value) else None
                    process_events(lex_shell(script_tok.value, child_map, depth + 1), eff_dir, prev_dir, depth + 1)
                if is_lookup:
                    commands.append(ParsedCommand("command", tuple(t.value for t in raw_toks), tuple(raw_toks), seg_env, eff_dir, is_lookup=True))
                    continue
                if not rem_toks:
                    if seg_env:
                        commands.append(ParsedCommand("", (), tuple(raw_toks), seg_env, eff_dir, is_pure_env=True))
                    continue

                prog = os.path.basename(rem_toks[0].value)
                tok_vals = tuple(t.value for t in rem_toks)
                raw_tuple = tuple(rem_toks)

                if rem_toks[0].value.startswith("$") and full_sensitive and depth > 0:
                    set_unsupported("Dynamic command inside nested shell/eval referencing sensitive git/gh command.")
                    continue
                if prog == "cd":
                    track_dir, prev_dir, cd_spans = _parse_cd(rem_toks, track_dir, prev_dir)
                    dir_spans.extend(cd_spans)
                    commands.append(ParsedCommand(prog, tok_vals, raw_tuple, seg_env, track_dir))
                elif prog in SHELL_PROGS:
                    script_tok = _extract_shell_c_script(rem_toks)
                    commands.append(ParsedCommand(prog, tok_vals, raw_tuple, seg_env, eff_dir))
                    if script_tok is not None:
                        child_map = script_tok.char_spans if len(script_tok.char_spans) == len(script_tok.value) else None
                        process_events(lex_shell(script_tok.value, child_map, depth + 1), eff_dir, prev_dir, depth + 1)
                    elif any(t.value.startswith("$") for t in rem_toks[1:]) and text_mentions_sensitive(" ".join(t.value for t in rem_toks[1:])):
                        set_unsupported("Dynamic shell options with sensitive git/gh command.")
                elif prog == "eval":
                    eval_args = rem_toks[2:] if len(rem_toks) > 1 and rem_toks[1].value == "--" else rem_toks[1:]
                    commands.append(ParsedCommand(prog, tok_vals, raw_tuple, seg_env, eff_dir))
                    if eval_args:
                        joined = " ".join(t.value for t in eval_args)
                        if full_sensitive or text_mentions_sensitive(joined):
                            child_map = eval_args[0].char_spans if len(eval_args) == 1 and len(eval_args[0].char_spans) == len(eval_args[0].value) else None
                            process_events(lex_shell(joined, child_map, depth + 1), eff_dir, prev_dir, depth + 1)
                elif prog == "git":
                    git_info = parse_git_command(rem_toks, eff_dir, full_cmd_sensitive=full_sensitive)
                    dir_spans.extend(git_info.dir_spans)
                    if git_info.unsupported_reason:
                        set_unsupported(git_info.unsupported_reason)
                    elif git_info.subcmd == "commit":
                        needs_commit = True
                        target = {"dir": git_info.repo_dir, "git_dir": git_info.git_dir, "work_tree": git_info.work_tree}
                        if target not in commit_targets:
                            commit_targets.append(target)
                        commit_file_cands.extend(git_info.commit_files)
                    commands.append(ParsedCommand(prog, tok_vals, raw_tuple, seg_env, eff_dir, git_info=git_info))
                elif prog == "gh":
                    gh_info = parse_gh_command(rem_toks, eff_dir)
                    if gh_info.unsupported_reason:
                        set_unsupported(gh_info.unsupported_reason)
                    elif gh_info.is_post:
                        needs_post = True
                        post_file_cands.extend(gh_info.post_files)
                    commands.append(ParsedCommand(prog, tok_vals, raw_tuple, seg_env, eff_dir, gh_info=gh_info))
                else:
                    commands.append(ParsedCommand(prog, tok_vals, raw_tuple, seg_env, eff_dir))

    process_events(lex_shell(cmd, None, 0), base_cwd, None, 0)
    if unsupported_reason:
        return Analysis(UNSUPPORTED, False, False, unsupported_reason, cmd, commands=tuple(commands))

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
        tuple(commit_targets), tuple(commit_files), tuple(post_files), tuple(commands),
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
    if "command" in tool_input:
        cmd = tool_input["command"]
        if not isinstance(cmd, str):
            return Analysis(outcome=ERROR, reason="Hook JSON tool_input.command must be a string.").to_dict()
    else:
        cmd = ""
    cwd = data.get("cwd")
    if cwd is not None and not isinstance(cwd, str):
        return Analysis(outcome=ERROR, reason="Hook JSON cwd must be a string.").to_dict()
    return classify_command(cmd, cwd or "")


def main(argv=None):
    parser = argparse.ArgumentParser(description="Shared shell command classifier.")
    parser.add_argument(
        "--hook-json", action="store_true",
        help="Read PreToolUse hook JSON from stdin and write classification JSON to stdout.",
    )
    args = parser.parse_args(argv)
    if not args.hook_json:
        parser.error("--hook-json is required")
    try:
        result = classify_hook_payload(sys.stdin.read())
    except Exception as exc:
        result = Analysis(outcome=ERROR, reason=f"Classifier error: {exc}").to_dict()
    print(json.dumps(result))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
