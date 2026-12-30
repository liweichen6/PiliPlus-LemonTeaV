"""Compact single-pass shell command classifier for privacy and guard hooks.

Dependency-free Python 3.9+ stdlib module. Never executes or evaluates any
inspected command. Used directly by `.agents/hooks/guard.py` and via
`--hook-json` (with optional `--emit-dir`) by `.claude/hooks/privacy_check.sh`.
"""
import argparse, json, os, re, sys
from collections import namedtuple

NO_SCAN, SCAN_COMMIT, SCAN_POST, UNSUPPORTED, ERROR = "NO_SCAN", "SCAN_COMMIT", "SCAN_POST", "UNSUPPORTED", "ERROR"
OUTCOMES = (NO_SCAN, SCAN_COMMIT, SCAN_POST, UNSUPPORTED, ERROR)
ENV_ASSIGN_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
SENS_GIT_RE = re.compile(r"(?:^|[^A-Za-z0-9_.-])git\b")
SENS_GIT_VERB_RE = re.compile(r"\b(?:commit|push)\b")
SENS_GH_RE = re.compile(r"(?:^|[^A-Za-z0-9_.-])gh\b")
SENS_GH_GRP_RE = re.compile(r"\b(?:pr|issue|release|workflow|api)\b")
SENS_GH_OPT_RE = re.compile(r"(?:^|[^A-Za-z0-9_.-])gh\s+(?:-R|--repo|--hostname|-)")
ANSI_RE = re.compile(r"\\(x[0-9A-Fa-f]{1,2}|u[0-9A-Fa-f]{1,4}|U[0-9A-Fa-f]{1,8}|[0-7]{1,3}|c.|.)")
HEREDOC_DELIM_RE = re.compile(r"""[ \t]*((?:'[^']*'|"[^"\\]*(?:\\.[^"\\]*)*"|\\.|[^\s;|&<>()'"])+)""")
HEREDOC_UNQUOTE_RE = re.compile(r"""'([^']*)'|"((?:\\.|[^"\\])*)"|\\(.)""")
SHELL_PROGS = frozenset("sh bash zsh dash ksh".split())
PREFIX_KW = frozenset("{ ! if then elif else do while until".split())
COND_OPEN_KW, COND_CLOSE_KW = frozenset("if while until".split()), frozenset("fi done".split())
VAR_CHARS = frozenset("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_{?*#@!$-")
ANSI_ESC = {"a": "\a", "b": "\b", "e": "\x1b", "E": "\x1b", "f": "\f", "n": "\n", "r": "\r", "t": "\t", "v": "\v", "\\": "\\", "'": "'", '"': '"', "?": "?"}
GIT_BOOL_LONG = frozenset("--version --help --html-path --man-path --info-path --paginate --no-pager --no-replace-objects --no-lazy-fetch --bare --literal-pathspecs --glob-pathspecs --noglob-pathspecs --icase-pathspecs --no-optional-locks --no-advice".split())
GIT_VAL_LONG = frozenset("--git-dir --work-tree --namespace --super-prefix --config-env --attr-source --list-cmds".split())
GIT_COMMIT_VAL_LONG = frozenset("--file --template --message --author --date --reuse-message --reedit-message --fixup --squash --cleanup --pathspec-from-file --trailer".split())
GH_GROUPS = frozenset("pr issue release workflow api".split())
GH_POST_VERBS = {"pr": frozenset("create edit comment review merge close reopen".split()), "issue": frozenset("create edit comment close reopen".split()), "release": frozenset("create edit".split()), "workflow": frozenset()}
GH_GUARD_VERBS = {"workflow": frozenset({"run"}), "release": frozenset("create edit delete delete-asset upload download".split()), "pr": frozenset(), "issue": frozenset()}
GH_SENS_VERBS = {g: GH_POST_VERBS[g] | GH_GUARD_VERBS[g] for g in GH_POST_VERBS}
# (val_long, val_short, ambig_long, ambig_short, bool_long, bool_short)
GH_MID_SPECS = {
    "pr": (frozenset("--repo --hostname --title --body --body-file --base --head --assignee --label --milestone --project --reviewer --template --subject --author-email --match-head-commit --attach --recover".split()),
           frozenset("RtbFBHlpTA"), frozenset({"--comment"}), frozenset("acrmf"),
           frozenset("--help --draft --fill --fill-first --fill-verbose --web --editor --approve --request-changes --merge --rebase --squash --auto --admin --delete-branch --yes".split()), frozenset("hdews")),
    "issue": (frozenset("--repo --hostname --title --body --body-file --assignee --label --milestone --project --template --comment --reason --attach --recover --type --parent --duplicate-of".split()),
              frozenset("RtbFalmpTcr"), frozenset(), frozenset(), frozenset("--help --web --editor --yes".split()), frozenset("hew")),
    "release": (frozenset("--repo --hostname --target --tag --title --notes --notes-file --notes-start-tag --discussion-category --dir --output --pattern --archive".split()),
                frozenset("RtnDOA"), frozenset(), frozenset("p"),
                frozenset("--help --prerelease --draft --latest --verify-tag --generate-notes --clobber --skip-existing --cleanup-tag --yes".split()), frozenset("hdy")),
    "workflow": (frozenset("--repo --hostname --ref --raw-field --field".split()), frozenset("RrfF"), frozenset(), frozenset(), frozenset("--help --json".split()), frozenset("h")),
}
GH_POST_FILE_LONG = frozenset("--body-file --notes-file --input".split())
GH_POST_VAL_LONG = frozenset(
    "--body-file --notes-file --input --repo --hostname --title --body --notes --notes-start-tag --base --head --template --subject --author-email --match-head-commit --target --tag --discussion-category --reason --ref --pattern --archive --dir --output --milestone --assignee --reviewer --project --label --attach --recover --add-assignee --remove-assignee --add-label --remove-label --add-project --remove-project --add-reviewer --remove-reviewer --blocked-by --blocking --parent --type --add-blocked-by --add-blocking --add-sub-issue --remove-blocked-by --remove-blocking --remove-sub-issue --duplicate-of".split()
)
GH_POST_SHORT = {
    ("pr", "create"): ("defwh", "RaBbHlmprTt", "F"), ("pr", "edit"): ("h", "RBbmt", "F"),
    ("pr", "comment"): ("ewh", "Rb", "F"), ("pr", "review"): ("acrh", "Rb", "F"),
    ("pr", "merge"): ("dmrsh", "RAbt", "F"), ("pr", "close"): ("dh", "Rc", ""), ("pr", "reopen"): ("h", "Rc", ""),
    ("issue", "create"): ("ewh", "RablmpTt", "F"), ("issue", "edit"): ("h", "Rbmt", "F"),
    ("issue", "comment"): ("ewh", "Rb", "F"), ("issue", "close"): ("h", "Rcr", ""), ("issue", "reopen"): ("h", "Rc", ""),
    ("release", "create"): ("dph", "Rnt", "F"), ("release", "edit"): ("h", "Rnt", "F"),
}
GH_API_VAL_LONG = frozenset("--method --input --field --raw-field --header --jq --template --preview --cache --hostname".split())
GH_API_BOOL_LONG = frozenset("--paginate --slurp --include --silent --verbose --allow-escape-sequences --help".split())
MAX_DEPTH, MAX_ENV_S = 8, 4

Token = namedtuple("Token", "value start end has_subst has_expansion has_quote starts_quoted is_redir_op has_unquoted_glob", defaults=(-1, -1, False, False, False, False, False, False))
MaskSpan = namedtuple("MaskSpan", "start end replacement")
FileCandidate = namedtuple("FileCandidate", "path mask_span is_relative", defaults=(False,))
GitCommand = namedtuple("GitCommand", "subcmd subcmd_args repo_dir git_dir work_tree has_abs_root dir_spans commit_files uses_stdin unsupported_reason", defaults=("", (), "", "", "", False, (), (), False, ""))
GhCommand = namedtuple("GhCommand", "group verb is_post guard_action post_files uses_stdin unsupported_reason", defaults=("", "", False, None, (), False, ""))
ParsedCommand = namedtuple("ParsedCommand", "prog tokens seg_env effective_dir is_pure_env is_lookup git_info gh_info redir_targets scope_op in_conditional", defaults=("", (), {}, "", False, False, None, None, (), "", False))
_AnalysisBase = namedtuple("Analysis", "outcome needs_commit needs_post reason masked_command commit_targets commit_files post_files commands all_file_paths event_cwd", defaults=(NO_SCAN, False, False, "", "", (), (), (), (), (), ""))


class Analysis(_AnalysisBase):
    def to_dict(self):
        return {
            "outcome": self.outcome, "needs_commit": self.needs_commit, "needs_post": self.needs_post,
            "reason": self.reason, "masked_command": self.masked_command, "event_cwd": self.event_cwd,
            "commit_targets": list(self.commit_targets), "commit_files": list(self.commit_files), "post_files": list(self.post_files),
        }


def resolve_dir(base, target):
    exp = os.path.expanduser(target)
    return os.path.normpath(exp if (os.path.isabs(exp) or not base) else os.path.join(base, exp))

def text_mentions_sensitive(text):
    return bool(text) and (
        bool(SENS_GIT_RE.search(text) and SENS_GIT_VERB_RE.search(text))
        or bool(SENS_GH_RE.search(text) and (SENS_GH_GRP_RE.search(text) or SENS_GH_OPT_RE.search(text)))
    )

def _is_dyn(t): return t.has_expansion or t.has_subst
def _is_dyn_path(t): return t.has_expansion or t.has_subst or t.has_unquoted_glob

def _mask_span(tok, repl, depth):
    """Mask ONLY top-level literal spans; never mask expansions, substitutions, or nested text."""
    return MaskSpan(tok.start, tok.end, repl) if (depth == 0 and not _is_dyn(tok) and 0 <= tok.start <= tok.end) else None

def _file_cand(raw_path, base_dir, tok, repl, depth):
    if not raw_path or raw_path == "-":
        return None
    return FileCandidate(resolve_dir(base_dir, raw_path), _mask_span(tok, repl, depth), not os.path.isabs(os.path.expanduser(raw_path)))

def _add_file_arg(dest, tok, raw_path, base_dir, repl, depth, label):
    if _is_dyn_path(tok):
        return (False, f"Dynamic file path in {label} is not supported.")
    if raw_path == "-":
        return (True, "")
    if cand := _file_cand(raw_path, base_dir, tok, repl, depth):
        dest.append(cand)
    return (False, "")


def _take_long(toks, i, names, label):
    tok, val = toks[i], toks[i].value
    for fl in names:
        if val == fl:
            return (fl, None, "", "", i + 1, f"Missing value for {label} {fl}.") if i + 1 >= len(toks) else (fl, toks[i + 1], toks[i + 1].value, "", i + 2, "")
        if val.startswith(fl + "="):
            return (fl, tok, val[len(fl) + 1:], fl + "=", i + 1, "")
    return None

def _take_short(toks, i, k, label, *, strip_eq=False):
    tok, val = toks[i], toks[i].value
    if k + 1 < len(val):
        raw = val[k + 1:]
        eq = "=" if (strip_eq and raw.startswith("=")) else ""
        return (tok, raw[len(eq):], f"{val[:k + 1]}{eq}", i + 1, "")
    return (None, "", "", i + 1, f"Missing value for {label} -{val[k]}.") if i + 1 >= len(toks) else (toks[i + 1], toks[i + 1].value, "", i + 2, "")

def _scan_flags(toks, start, bool_long, bool_short, val_long, val_short, label, *,
                sens_words=(), optional_long=(), stop_short="", allow_bool_eq=True,
                strip_short_eq=False, stop_at_pos=True, strict_unknown=False, unknown_is_bool=False):
    """Unified flag scanner for git global/commit, gh pre/mid/post, and gh api."""
    captured, i, n = [], start, len(toks)
    def fail_unk(pos): return strict_unknown or (bool(sens_words) and any(t.value in sens_words or _is_dyn(t) for t in toks[pos:]))
    while i < n:
        tok, val = toks[i], toks[i].value
        if val == "--":
            return (toks[i + 1], i + 2, captured, "") if (stop_at_pos and i + 1 < n) else (None, i + 1, captured, "")
        if optional_long and (val in optional_long or any(val.startswith(f + "=") for f in optional_long)):
            i += 2 if (val in optional_long and i + 1 < n and toks[i + 1].value not in sens_words and not toks[i + 1].value.startswith("-")) else 1
        elif val.startswith("--"):
            if val in bool_long or (allow_bool_eq and any(val.startswith(f + "=") for f in bool_long)):
                i += 1
            elif (res := _take_long(toks, i, val_long, label)) is not None:
                fl, vtok, rval, pref, i, err = res
                if err:
                    return (None, i, captured, err)
                captured.append((fl, vtok, rval, pref))
            elif fail_unk(i + 1):
                return (None, i, captured, f"Unsupported {label} flag '{val}'.")
            else:
                i += 1
        elif val.startswith("-") and len(val) > 1:
            for k, c in enumerate(val[1:], 1):
                if c in bool_short or (unknown_is_bool and c not in val_short and c not in stop_short):
                    continue
                if c in val_short:
                    vtok, rval, pref, i, err = _take_short(toks, i, k, label, strip_eq=strip_short_eq)
                    if err:
                        return (None, i, captured, err)
                    captured.append(("-" + c, vtok, rval, pref))
                    break
                if c not in stop_short and fail_unk(i + 1):
                    return (None, i, captured, f"Unsupported {label} flag '{val}'.")
                i += 1
                break
            else:
                i += 1
        elif stop_at_pos:
            return (tok, i + 1, captured, "")
        else:
            i += 1
    return (None, i, captured, "")


def _read_ansi_c(text, pos):
    def repl(m):
        s = m.group(1)
        if s in ANSI_ESC:
            return ANSI_ESC[s]
        if s[0] in "xuU" and len(s) > 1:
            return chr(code) if (code := int(s[1:], 16)) <= 0x10FFFF else "\ufffd"
        if s[0] in "01234567":
            return chr(int(s, 8) & 0xFF)
        return chr(ord(s[1].upper()) ^ 0x40) if (s[0] == "c" and len(s) == 2) else "\\" + s

    i, n = pos, len(text)
    while i < n and text[i] != "'":
        i += 2 if text[i] == "\\" else 1
    return (ANSI_RE.sub(repl, text[pos:i]), i + 1, "") if i < n else ("", -1, "Unclosed ANSI-C quote.")


def _parse_heredoc_delim(text, pos):
    if not (m := HEREDOC_DELIM_RE.match(text, pos)):
        return (None, False, pos)
    raw = m.group(1)
    delim = HEREDOC_UNQUOTE_RE.sub(
        lambda x: x.group(1) if x.group(1) is not None else (re.sub(r"\\(.)", r"\1", x.group(2)) if x.group(2) is not None else x.group(3)),
        raw,
    )
    return (delim, any(c in raw for c in "'\"\\"), m.end())


def _consume_heredocs(text, pos, pending, depth, events):
    n = len(text)
    for seg_ref, delim, stabs, quoted in pending:
        start, found = pos, False
        while pos < n:
            nl = text.find("\n", pos)
            line, nxt = (text[pos:], n) if nl == -1 else (text[pos:nl], nl + 1)
            if (line.lstrip("\t") if stabs else line) == delim:
                body = text[start:pos]
                seg_ref.append((body, quoted))
                if not quoted and (hd_err := _read_balanced(body, 0, depth, "heredoc", True, events)[1]):
                    return (nxt, hd_err, body)
                pos, found = nxt, True
                break
            pos = nxt
        if not found:
            return (n, f"Unclosed heredoc delimiter '{delim}'.", None)
    return (pos, "", None)

def _read_subst(text, pos, depth, in_double, events):
    if text[pos:pos + 3] == "$((":
        nxt, err = _read_balanced(text, pos + 3, depth + 1, "arith", False, events)
        return (nxt, True, err)
    if text[pos:pos + 2] == "$(":
        child, end_p = _lex(text, pos + 2, depth + 1, stop_on_rparen=True)
        if end_p < 0:
            return (-1, True, "Unbalanced command substitution.")
        events.append(("isolated", child))
        return (end_p + 1, True, "")
    if text[pos:pos + 2] == "${":
        nxt, err = _read_balanced(text, pos + 2, depth + 1, "param", in_double, events)
        return (nxt, False, err)
    i, n, out, esc = pos + 1, len(text), [], ('$`\\"' if in_double else '$`\\')
    while i < n and text[i] != "`":
        step = 2 if (text[i] == "\\" and i + 1 < n) else 1
        out.append(text[i + 1] if (step == 2 and text[i + 1] in esc) else text[i:i + step])
        i += step
    if i >= n:
        return (-1, True, "Unclosed backtick command substitution.")
    events.append(("isolated", _lex("".join(out), 0, depth + 1)[0]))
    return (i + 1, True, "")

def _read_double_quoted(text, pos, depth, events):
    chars, i, n, has_sub, has_exp = [], pos, len(text), False, False
    while i < n and text[i] != '"':
        c = text[i]
        if c == "\\":
            if i + 1 >= n:
                return ("", -1, has_sub, has_exp, "Unclosed double quote.")
            if text[i + 1] != "\n":
                chars.append(text[i + 1] if text[i + 1] in '"\\$`' else text[i:i + 2])
            i += 2
        elif c == "`" or text[i:i + 2] in ("$(", "${"):
            nxt_i, is_sub, err = _read_subst(text, i, depth, True, events)
            if err:
                return ("", -1, True, True, err)
            chars.append(text[i:nxt_i])
            has_sub, has_exp, i = has_sub or is_sub, True, nxt_i
        else:
            has_exp = has_exp or (c == "$" and i + 1 < n and text[i + 1] in VAR_CHARS)
            chars.append(c)
            i += 1
    return ("".join(chars), i + 1, has_sub, has_exp, "") if i < n else ("", -1, has_sub, has_exp, "Unclosed double quote.")

def _scan_atom(text, i, depth, in_double, events, *, allow_sq=True, allow_dq=True, eof_bs_ok=False):
    """Single shared scanner for escapes, quotes, and substitutions across `_lex` and `_read_balanced`."""
    c = text[i]
    if c == "\\":
        if i + 1 >= len(text):
            return ("\\", i + 1, False, False, False, "") if eof_bs_ok else ("", -1, False, False, True, "Trailing backslash escape.")
        return ("", i + 2, False, False, False, "") if text[i + 1] == "\n" else (text[i + 1], i + 2, False, False, True, "")
    if allow_sq and text[i:i + 2] == "$'":
        dec, nxt, err = _read_ansi_c(text, i + 2)
        return (dec, nxt, False, False, True, err)
    if allow_sq and c == "'":
        end_sq = text.find("'", i + 1)
        return ("", -1, False, False, True, "Unclosed single quote.") if end_sq == -1 else (text[i + 1:end_sq], end_sq + 1, False, False, True, "")
    if allow_dq and (c == '"' or text[i:i + 2] == '$"'):
        val, nxt, s_sub, s_exp, err = _read_double_quoted(text, i + (2 if text[i:i + 2] == '$"' else 1), depth, events)
        return (val, nxt, s_sub, s_exp, True, err)
    if c == "`" or text[i:i + 2] in ("$(", "${"):
        nxt, is_sub, err = _read_subst(text, i, depth, in_double, events)
        return ("" if err else text[i:nxt], nxt, is_sub, True, False, err)
    return None

def _read_balanced(text, pos, depth, mode, in_double, events):
    """Unified scanner for `${...}`, `$((...))`/`((...))`, and unquoted heredocs."""
    if depth > MAX_DEPTH:
        return (-1, f"{mode} nesting exceeds limit.")
    i, n, pdepth = pos, len(text), 0
    allow_sq, sub_dq = (mode != "heredoc" and not (mode == "param" and in_double)), (True if mode == "heredoc" else in_double)
    while i < n:
        c = text[i]
        if mode == "param" and c == "}":
            return (i + 1, "")
        if atom := _scan_atom(text, i, depth, sub_dq, events, allow_sq=allow_sq, allow_dq=(mode != "heredoc"), eof_bs_ok=(mode == "heredoc")):
            if atom[5]:
                return (-1, atom[5])
            i = atom[1]
        elif mode == "arith" and c in "()":
            if c == "(":
                pdepth, i = pdepth + 1, i + 1
            elif pdepth == 0:
                return (i + 2, "") if (i + 1 < n and text[i + 1] == ")") else (-1, "Unbalanced arithmetic expression.")
            else:
                pdepth, i = pdepth - 1, i + 1
        else:
            i += 1
    return (n, "") if mode == "heredoc" else (-1, f"Unclosed {mode} expansion.")


def _lex(text, start_pos=0, depth=0, *, stop_on_rparen=False):
    """Single-pass recursive-descent shell lexer. Returns (events, end_pos)."""
    if depth > MAX_DEPTH:
        return ([("syntax_error", "Command nesting exceeds limit.", text[start_pos:])], -1)
    events, tokens, pending_hd, cur_hd, case_stack = [], [], [], [], []
    seg_start, pdepth, buf, tok_start = start_pos, 0, [], -1
    tok_sub = tok_exp = tok_q = tok_sq = tok_glob = in_word = False
    cmd_start = True

    def syn_err(msg, snippet=None):
        events.append(("syntax_error", msg, text[seg_start:] if snippet is None else snippet))
        return (events, -1)
    def cstate():
        return case_stack[-1][0] if (case_stack and case_stack[-1][1] == pdepth) else ""
    def flush_tok(end_pos):
        nonlocal buf, tok_start, tok_sub, tok_exp, tok_q, tok_sq, tok_glob, in_word, cmd_start
        if not in_word:
            return
        val, quoted = "".join(buf), tok_q
        tok = Token(val, tok_start if depth == 0 else -1, end_pos if depth == 0 else -1, tok_sub, tok_exp, quoted, tok_sq, False, tok_glob)
        buf, tok_start, tok_sub, tok_exp, tok_q, tok_sq, tok_glob, in_word = [], -1, False, False, False, False, False, False
        st = cstate()
        if st == "word":
            case_stack[-1][0], cmd_start = "in", False
            return
        if st == "in":
            cmd_start = False
            if not quoted and val == "in":
                case_stack[-1][0] = "pat"
                return
            case_stack.pop()
        elif st and (st == "pat" or cmd_start) and not quoted and val == "esac":
            case_stack.pop()
            events.append(("case_end", None))
            cmd_start = True
            return
        elif st == "pat":
            return
        if cmd_start and not quoted and val == "case":
            case_stack.append(["word", pdepth])
            events.append(("case_start", None))
            cmd_start = False
            return
        tokens.append(tok)
        if not (cmd_start and not quoted and (val in PREFIX_KW or val == "time")):
            cmd_start = False
    def flush_seg(end_pos, op_str=""):
        nonlocal tokens, seg_start, cmd_start, cur_hd
        flush_tok(end_pos)
        if tokens or cur_hd:
            events.append(("seg", tokens, cur_hd))
            tokens, cur_hd = [], []
        if op_str:
            events.append(("op", op_str))
        seg_start, cmd_start = end_pos, (cmd_start if cstate() in ("word", "in", "pat") else True)
    def emit_redir(op_str, op_s, op_e):
        nonlocal buf, tok_start, in_word
        if in_word and not (tok_q or tok_sub or tok_exp) and buf and all(c.isdigit() for c in buf) and op_str[0] in "<>":
            op_str, op_s, buf, tok_start, in_word = "".join(buf) + op_str, tok_start, [], -1, False
        else:
            flush_tok(op_s)
        tokens.append(Token(op_str, op_s if depth == 0 else -1, op_e if depth == 0 else -1, is_redir_op=True))
    def start_w(pos, q_start=False):
        nonlocal tok_start, in_word, tok_sq
        if not in_word:
            tok_start, in_word, tok_sq = pos, True, q_start

    i, n = start_pos, len(text)
    while i < n:
        ch = text[i]
        if ch in " \t\r" or (ch in "|(" and cstate() == "pat"):
            flush_tok(i)
            i += 1
        elif ch == "#" and not in_word:
            i = n if (nl := text.find("\n", i)) == -1 else nl
        elif ch == "\n":
            flush_seg(i, "\n")
            i += 1
            if pending_hd:
                i, err, bad = _consume_heredocs(text, i, pending_hd, depth, events)
                pending_hd = []
                if err:
                    return syn_err(err, bad)
            seg_start = i
        elif ch in ";|&":
            if text[i:i + 2] == "&>":
                op = "&>>" if text[i:i + 3] == "&>>" else "&>"
                emit_redir(op, i, i + len(op))
            elif ch == ";" and cstate() == "body" and (text[i:i + 3] == ";;&" or text[i:i + 2] in (";;", ";&")):
                op = ";;&" if text[i:i + 3] == ";;&" else text[i:i + 2]
                flush_seg(i, op)
                case_stack[-1][0], seg_start, cmd_start = "pat", i + len(op), False
            else:
                op = text[i:i + 2] if text[i:i + 2] in (";;", "||", "|&", "&&") else ch
                flush_seg(i, op)
                seg_start = i + len(op)
            i += len(op)
        elif ch == "(":
            if not in_word and cmd_start and text[i:i + 2] == "((":
                arith_evts = []
                nxt_i, err = _read_balanced(text, i + 2, depth + 1, "arith", False, arith_evts)
                if not err:
                    flush_seg(i)
                    events.extend(arith_evts)
                    if not arith_evts and text_mentions_sensitive(text[i + 2:nxt_i - 2]):
                        return syn_err("Sensitive terms inside standalone (( ... )).", text[i:nxt_i])
                    i, seg_start, cmd_start = nxt_i, nxt_i, False
                    continue
            flush_seg(i)
            pdepth, i, seg_start = pdepth + 1, i + 1, i + 1
            events.append(("push_scope", None))
        elif ch == ")":
            if cstate() == "pat":
                flush_tok(i)
                case_stack[-1][0], i, seg_start, cmd_start = "body", i + 1, i + 1, True
                continue
            flush_seg(i)
            if stop_on_rparen and pdepth == 0:
                if pending_hd or case_stack:
                    return syn_err(f"Unclosed heredoc delimiter '{pending_hd[0][1]}'." if pending_hd else "Unclosed case statement.")
                return (events, i)
            if pdepth <= 0:
                return syn_err("Unmatched closing parenthesis.")
            pdepth, i, seg_start = pdepth - 1, i + 1, i + 1
            events.append(("pop_scope", None))
        elif text[i:i + 2] in ("<(", ">("):
            flush_tok(i)
            start_w(i)
            child, end_p = _lex(text, i + 2, depth + 1, stop_on_rparen=True)
            if end_p < 0:
                return syn_err("Unbalanced process substitution.")
            events.append(("isolated", child))
            buf.append(text[i:end_p + 1])
            tok_sub, tok_exp, i = True, True, end_p + 1
        elif ch in "<>":
            if text[i:i + 2] == "<<" and text[i:i + 3] != "<<<":
                if in_word and not (tok_q or tok_sub or tok_exp) and all(c.isdigit() for c in buf):
                    buf, tok_start, in_word = [], -1, False
                else:
                    flush_tok(i)
                stabs = text[i:i + 3] == "<<-"
                delim, quoted, i = _parse_heredoc_delim(text, i + (3 if stabs else 2))
                if delim is None:
                    return syn_err("Missing heredoc delimiter.")
                pending_hd.append((cur_hd, delim, stabs, quoted))
            else:
                op = "<<<" if text[i:i + 3] == "<<<" else (text[i:i + 2] if text[i:i + 2] in (">>", ">|", ">&", "<&", "<>") else ch)
                emit_redir(op, i, i + len(op))
                i += len(op)
        elif atom := _scan_atom(text, i, depth, False, events):
            a_val, nxt_i, a_sub, a_exp, a_q, err = atom
            if err:
                return syn_err(err)
            if a_val or a_q or a_sub or a_exp:
                start_w(i, a_q)
                buf.append(a_val)
                tok_sub, tok_exp, tok_q = tok_sub or a_sub, tok_exp or a_exp, tok_q or a_q
            i = nxt_i
        else:
            start_w(i)
            tok_exp = tok_exp or (ch == "$" and i + 1 < n and text[i + 1] in VAR_CHARS)
            tok_glob = tok_glob or (ch in "*?[")
            buf.append(ch)
            i += 1

    if stop_on_rparen:
        return syn_err("Unbalanced command substitution.")
    flush_seg(n)
    if pending_hd or pdepth > 0 or case_stack:
        return syn_err(f"Unclosed heredoc delimiter '{pending_hd[0][1]}'." if pending_hd else ("Unclosed subshell parenthesis." if pdepth > 0 else "Unclosed case statement."))
    return (events, n)


def strip_redirections(tokens):
    argv, targets, in_r, here_s, i, n = [], [], [], [], 0, len(tokens)
    while i < n:
        if not tokens[i].is_redir_op:
            argv.append(tokens[i])
            i += 1
        elif i + 1 < n and not tokens[i + 1].is_redir_op:
            op, tgt = tokens[i].value, tokens[i + 1]
            targets.append(tgt.value)
            if op in ("<<<", "0<<<", "<", "0<", "<>", "0<>"):
                (here_s if op in ("<<<", "0<<<") else in_r).append(tgt)
            i += 2
        else:
            i += 1
    return (argv, targets, in_r, here_s)

def split_shell_segments(cmd):
    results = []
    def walk(evts):
        for e in evts:
            if e[0] == "seg" and (argv := strip_redirections(e[1])[0]):
                results.append([t.value for t in argv])
            elif e[0] == "isolated":
                walk(e[1])
    walk(_lex(cmd, 0, 0)[0])
    return results


def strip_wrappers(tokens, eff_dir, depth=0, full_sens=False):
    seg_env, dir_spans, extra_evts = {}, [], []
    cur, i, env_s_n, cond_delta, brace_opens, dir_unc, env_unc = list(tokens), 0, 0, 0, 0, False, False
    def ret(rem, is_lkp=False, err=""):
        return (rem, seg_env, eff_dir, dir_spans, is_lkp, extra_evts, cond_delta, brace_opens, dir_unc, env_unc, err)
    def has_sens(pos):
        return any(os.path.basename(t.value) in ("git", "gh") or _is_dyn(t) for t in cur[pos:])
    def set_env(tok, val):
        nonlocal env_unc
        k, v = val.split("=", 1)
        seg_env[k] = v
        env_unc = env_unc or (k in ("GIT_DIR", "GIT_WORK_TREE") and _is_dyn_path(tok))
    def apply_env_flag(kind, vtok, rval, pref, nxt):
        nonlocal cur, i, eff_dir, dir_unc, env_s_n
        if kind in ("--unset", "u", "P", "a"):
            i = nxt
            return ""
        if kind in ("--chdir", "C"):
            if _is_dyn_path(vtok):
                dir_unc = True
            else:
                eff_dir = resolve_dir(eff_dir, rval)
                if sp := _mask_span(vtok, f"{pref}<dir>", depth):
                    dir_spans.append(sp)
            i = nxt
            return ""
        env_s_n += 1
        tail, sens = cur[nxt:], full_sens or text_mentions_sensitive(rval) or has_sens(nxt)
        if env_s_n > MAX_ENV_S or (_is_dyn(vtok) and sens):
            return "Unsupported or overly nested env -S."
        segs = []
        for evt in _lex(rval, 0, depth + 1)[0]:
            if evt[0] == "syntax_error":
                return f"Unsupported syntax in env -S: {evt[1]}" if sens else ""
            if evt[0] == "isolated":
                extra_evts.append(evt)
            elif evt[0] == "seg":
                segs.append(strip_redirections(evt[1])[0])
            elif evt[0] in ("push_scope", "pop_scope") and sens:
                return "Unsupported subshell syntax in env -S."
        if len(segs) > 1:
            return "Unsupported multi-segment env -S." if sens else ""
        cur, i = (segs[0] if segs else []) + tail, 0
        return ""

    while i < len(cur):
        tok, val = cur[i], cur[i].value
        if not tok.has_quote and val in PREFIX_KW:
            cond_delta, brace_opens, i = cond_delta + (val in COND_OPEN_KW), brace_opens + (val == "{"), i + 1
        elif not tok.has_quote and val == "time":
            i += 1
            while i < len(cur) and cur[i].value in ("-p", "--"):
                dd, i = cur[i].value == "--", i + 1
                if dd:
                    break
        elif not tok.starts_quoted and ENV_ASSIGN_RE.match(val):
            set_env(tok, val)
            i += 1
        elif (prog := os.path.basename(val)) == "env":
            i += 1
            while i < len(cur):
                etok, ev = cur[i], cur[i].value
                if ev == "--":
                    i += 1
                    break
                if ENV_ASSIGN_RE.match(ev):
                    set_env(etok, ev)
                    i += 1
                elif ev in ("-", "--ignore-environment", "--null", "--debug"):
                    i += 1
                elif (res := _take_long(cur, i, ("--unset", "--chdir", "--split-string"), "env")) is not None:
                    fl, vtok, rval, pref, nxt, err = res
                    if err := ("" if (err and fl == "--unset") else (err or apply_env_flag(fl, vtok, rval, pref, nxt))):
                        return ret([], err=err)
                    if res[5]:
                        return ret([])
                elif ev.startswith("-") and not ev.startswith("--") and len(ev) > 1:
                    for k, c in enumerate(ev[1:], 1):
                        if c in "i0v":
                            continue
                        if c in "uPaCS":
                            vtok, rval, pref, nxt, err = _take_short(cur, i, k, "env")
                            if err:
                                return ret([], err="" if c in "uPa" else err)
                            if err := apply_env_flag(c, vtok, rval, pref, nxt):
                                return ret([], err=err)
                            break
                        if has_sens(i + 1):
                            return ret([], err=f"Unsupported env flag '{ev}'.")
                        i += 1
                        break
                    else:
                        i += 1
                elif ev.startswith("-"):
                    if has_sens(i + 1):
                        return ret([], err=f"Unsupported env flag '{ev}'.")
                    i += 1
                else:
                    break
        elif prog in ("command", "exec"):
            i += 1
            while i < len(cur) and cur[i].value.startswith("-"):
                cv = cur[i].value
                if cv == "--":
                    i += 1
                    break
                if prog == "command" and not cv.startswith("--") and len(cv) > 1 and (set(cv[1:]) & {"v", "V"}):
                    return ret([], is_lkp=True)
                if (prog == "command" and not cv.startswith("--") and len(cv) > 1 and set(cv[1:]) <= {"p"}) or (prog == "exec" and cv in ("-c", "-l")):
                    i += 1
                elif prog == "exec" and cv.startswith("-a"):
                    if (res_a := _take_short(cur, i, 1, "exec"))[4]:
                        return ret([])
                    i = res_a[3]
                elif has_sens(i + 1):
                    return ret([], err=f"Unsupported {prog} flag '{cv}'.")
                else:
                    i += 1
        else:
            break
    return ret(cur[i:])


def _collect_files(captured, file_flags, base_dir, depth, label):
    files, stdin_used = [], False
    for fl, ftok, rpath, pref in captured:
        if fl in file_flags:
            st, ferr = _add_file_arg(files, ftok, rpath, base_dir, f"{pref}<file>", depth, f"{label} {fl}")
            if ferr:
                return ([], False, ferr)
            stdin_used = stdin_used or st
    return (files, stdin_used, "")

def parse_git_command(tokens, base_dir, full_sens=False, seg_env=None, depth=0):
    toks = [t if isinstance(t, Token) else Token(t) for t in tokens]
    sub_tok, next_i, captured, err = _scan_flags(toks, 1, GIT_BOOL_LONG, "pPhv", GIT_VAL_LONG, "Cc", "git", sens_words=("commit", "push"), optional_long=("--exec-path",), allow_bool_eq=False)
    if err:
        return GitCommand(unsupported_reason=err)
    env_map = seg_env or {}
    repo_dir, raw_gd, raw_wt = base_dir, env_map.get("GIT_DIR", ""), env_map.get("GIT_WORK_TREE", "")
    has_abs, dyn_dir, dir_spans = bool(raw_gd and os.path.isabs(os.path.expanduser(raw_gd))), False, []
    for fl, mtok, fval, pref in captured:
        if fl not in ("-C", "--git-dir", "--work-tree"):
            continue
        if _is_dyn_path(mtok):
            dyn_dir = True
            continue
        if fl == "-C":
            has_abs, repo_dir = has_abs or os.path.isabs(os.path.expanduser(fval)), resolve_dir(repo_dir, fval)
        elif fl == "--git-dir":
            raw_gd, has_abs = fval, has_abs or os.path.isabs(os.path.expanduser(fval))
        else:
            raw_wt = fval
        if sp := _mask_span(mtok, f"{pref}<dir>", depth):
            dir_spans.append(sp)
    sub = sub_tok.value if sub_tok is not None else ""
    if sub_tok is not None and _is_dyn(sub_tok) and (full_sens or any(t.value in ("commit", "push") or _is_dyn(t) for t in toks[next_i:])):
        return GitCommand(unsupported_reason=f"Dynamic git subcommand '{sub}' is not supported.")
    if dyn_dir and sub in ("commit", "push"):
        return GitCommand(unsupported_reason="Dynamic git directory flag is not supported.")
    git_dir, work_tree = (resolve_dir(repo_dir, raw_gd) if raw_gd else ""), (resolve_dir(repo_dir, raw_wt) if raw_wt else "")
    sub_args, cfiles, stdin_used = tuple(toks[next_i:]), [], False
    if sub == "commit":
        _, _, ccap, cerr = _scan_flags(sub_args, 0, (), "", GIT_COMMIT_VAL_LONG, "FtCcm", "git commit", stop_short="Su", stop_at_pos=False, unknown_is_bool=True)
        cfiles, stdin_used, cerr = ([], False, cerr) if cerr else _collect_files(ccap, ("--file", "--template", "-F", "-t"), repo_dir, depth, "git commit")
        if cerr:
            return GitCommand(unsupported_reason=cerr)
    return GitCommand(sub, sub_args, repo_dir, git_dir, work_tree, has_abs, tuple(dir_spans), tuple(cfiles), stdin_used)

def _parse_gh_api(args, base_dir, depth):
    _, _, cap, err = _scan_flags(args, 0, GH_API_BOOL_LONG, "ih", GH_API_VAL_LONG, "XFfHqtp", "gh api", strip_short_eq=True, stop_at_pos=False, strict_unknown=True)
    if err:
        return GhCommand(group="api", unsupported_reason=err)
    is_write, stdin_used, pfiles = False, False, []
    for fl, vtok, rval, pref in cap:
        if fl in ("--method", "-X"):
            if not rval:
                return GhCommand(group="api", unsupported_reason=f"Empty value for gh api {fl}.")
            is_write = is_write or rval.upper() not in ("GET", "HEAD")
        elif fl in ("--input", "--field", "-F", "--raw-field", "-f"):
            is_write = True
            if fl == "--input":
                st, ferr = _add_file_arg(pfiles, vtok, rval, base_dir, f"{pref}<file>", depth, "gh api --input")
            elif fl in ("--field", "-F"):
                if "=" not in rval:
                    st, ferr = (False, "Dynamic gh api field is not supported." if _is_dyn(vtok) else "")
                else:
                    key, rhs = rval.split("=", 1)
                    if rhs.startswith("@"):
                        st, ferr = _add_file_arg(pfiles, vtok, rhs[1:], base_dir, f"{pref}{key}=@<file>", depth, "gh api field")
                    else:
                        st, ferr = (False, "Dynamic gh api field value could expand to @file." if (_is_dyn(vtok) and (rhs.startswith(("$", "`")) or "$" in key or "`" in key)) else "")
            else:
                st, ferr = (False, "")
            if ferr:
                return GhCommand(group="api", unsupported_reason=ferr)
            stdin_used = stdin_used or st
    return GhCommand(group="api", is_post=is_write, post_files=tuple(pfiles), uses_stdin=stdin_used)

def parse_gh_command(tokens, base_dir, depth=0):
    toks = [t if isinstance(t, Token) else Token(t) for t in tokens]
    gtok, next_i, _, err = _scan_flags(toks, 1, ("--help", "--version"), "h", ("--repo", "--hostname"), "R", "gh", sens_words=GH_GROUPS, strip_short_eq=True)
    if err or gtok is None:
        return GhCommand(unsupported_reason=err)
    if _is_dyn(gtok):
        return GhCommand(unsupported_reason=f"Dynamic gh command group '{gtok.value}' is not supported.")
    group, rest = gtok.value, toks[next_i:]
    if group not in GH_GROUPS:
        return GhCommand(group=group)
    if group == "api":
        return _parse_gh_api(rest, base_dir, depth)
    vl, vs, al, as_, bl, bs = GH_MID_SPECS[group]
    sens = GH_SENS_VERBS[group]
    vtok, _, _, err = _scan_flags(rest, 0, bl | al, bs | as_, vl, vs, f"gh {group}", sens_words=sens, strip_short_eq=True)
    verb = vtok.value if vtok is not None else ""
    if verb not in sens:
        v2, _, _, err2 = _scan_flags(rest, 0, bl, bs, vl | al, vs | as_, f"gh {group}", sens_words=sens, strip_short_eq=True)
        if not err2 and v2 is not None and (v2.value in sens or _is_dyn(v2)):
            vtok, verb, err = v2, v2.value, ""
    if err or (vtok is not None and _is_dyn(vtok)):
        return GhCommand(group=group, unsupported_reason=err or f"Dynamic gh {group} subcommand '{verb}' is not supported.")
    gact = ("force_ask", "gh workflow run requires confirmation.") if (group == "workflow" and verb == "run") else (("force_ask", f"gh release {verb} requires confirmation.") if (group == "release" and verb in GH_GUARD_VERBS["release"]) else None)
    is_post, pfiles, stdin_used = verb in GH_POST_VERBS[group], [], False
    if is_post:
        bs_s, vs_s, fs_s = GH_POST_SHORT.get((group, verb), ("h", "R", "F"))
        vlong = GH_POST_VAL_LONG if (group, verb) == ("pr", "review") else (GH_POST_VAL_LONG | {"--comment"})
        _, _, pcap, ferr = _scan_flags(rest, 0, (), bs_s, vlong, vs_s + fs_s, "gh", strip_short_eq=True, stop_at_pos=False)
        pfiles, stdin_used, ferr = ([], False, ferr) if ferr else _collect_files(pcap, GH_POST_FILE_LONG | {"-" + c for c in fs_s}, base_dir, depth, "gh")
        if ferr:
            return GhCommand(group=group, verb=verb, is_post=True, guard_action=gact, unsupported_reason=ferr)
    return GhCommand(group, verb, is_post, gact, tuple(pfiles), stdin_used)


def _extract_shell_c(tokens):
    i, n, has_c = 1, len(tokens), False
    while i < n and tokens[i].value.startswith(("-", "+")) and len(tokens[i].value) > 1:
        v = tokens[i].value
        if v == "--":
            i += 1
            break
        if v in ("-o", "+o", "-O", "+O", "--rcfile", "--init-file"):
            i += 2
        elif v.startswith("-") and not v.startswith("--"):
            has_c, i = has_c or ("c" in v[1:]), i + (2 if v[1:].endswith(("o", "O")) else 1)
        else:
            i += 1
    return tokens[i] if (has_c and i < n) else None

def _parse_cd(tokens, track_dir, prev_dir, depth):
    i = 1
    while i < len(tokens) and tokens[i].value in ("-L", "-P", "-e", "-@", "--"):
        dd, i = tokens[i].value == "--", i + 1
        if dd:
            break
    if i >= len(tokens):
        return (os.path.expanduser("~"), track_dir, [], False, True)
    tt = tokens[i]
    if tt.value == "-" or _is_dyn_path(tt):
        return (prev_dir if tt.value == "-" else track_dir, track_dir if tt.value == "-" else prev_dir, [], (not prev_dir) if tt.value == "-" else True, False)
    sp = _mask_span(tt, "<dir>", depth)
    return (resolve_dir(track_dir, tt.value), track_dir, [sp] if sp else [], False, os.path.isabs(os.path.expanduser(tt.value)))

def apply_masks(cmd, spans):
    out, cur = [], 0
    for s in sorted((x for x in spans if 0 <= x.start <= x.end <= len(cmd)), key=lambda x: (x.start, x.end)):
        if s.start >= cur:
            out.extend((cmd[cur:s.start], s.replacement))
            cur = s.end
    return "".join(out) + cmd[cur:]

def analyze_command(cmd, cwd=""):
    if not isinstance(cmd, str):
        return Analysis(outcome=ERROR, reason="Command must be a string.")
    base_cwd = cwd or os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()
    if not cmd.strip():
        return Analysis(outcome=NO_SCAN, masked_command=cmd, event_cwd=base_cwd)
    full_sens, cmds, dspans, ctargets, cfile_c, pfile_c = text_mentions_sensitive(cmd), [], [], [], [], []
    needs_c, needs_p, unsup = False, False, ""
    def set_unsup(msg):
        nonlocal unsup
        unsup = unsup or msg
    def attach_stdin(dest, in_r, hds, hss, prev_op, eff_dir, d_unc, stdin_unc, depth):
        if in_r:
            for it in in_r:
                if _is_dyn_path(it):
                    return set_unsup("Dynamic stdin redirection file is not supported.")
                if d_unc and not os.path.isabs(os.path.expanduser(it.value)):
                    return set_unsup("Relative stdin redirection file after uncertain directory change.")
                if cand := _file_cand(it.value, eff_dir, it, "<file>", depth):
                    dest.append(cand)
        elif not (hds or hss) and (prev_op in ("|", "|&") or stdin_unc):
            set_unsup("Piped or redirected stdin for commit/post file flag is not supported.")

    def walk(evts, state, depth):
        nonlocal needs_c, needs_p
        if depth > MAX_DEPTH:
            return set_unsup("Command nesting exceeds supported depth.")
        t_dir, p_dir, t_env, d_unc, e_unc, st_unc = state[0], state[1], dict(state[2]), state[3], state[4], state[5]
        stack, b_stack, cdepth, prev_op = [], [], 0, ""
        def run_child(sub_evts, cdir, cenv, cdu, ceu, csu, penv=None):
            cmds.append(ParsedCommand(scope_op="push", seg_env=dict(penv or {})))
            walk(sub_evts, (cdir, p_dir, cenv, cdu, ceu, csu), depth + 1)
            cmds.append(ParsedCommand(scope_op="pop"))

        for idx, evt in enumerate(evts):
            k = evt[0]
            if k != "seg":
                if k == "syntax_error" and (full_sens or text_mentions_sensitive(evt[2])):
                    set_unsup(f"Unsupported shell syntax in sensitive command: {evt[1]}")
                elif k == "op":
                    prev_op = evt[1]
                elif k in ("case_start", "case_end"):
                    cdepth = cdepth + 1 if k == "case_start" else max(0, cdepth - 1)
                elif k == "push_scope":
                    stack.append((t_dir, p_dir, dict(t_env), d_unc, e_unc, st_unc))
                    cmds.append(ParsedCommand(scope_op="push"))
                    prev_op = ""
                elif k == "pop_scope":
                    if stack:
                        t_dir, p_dir, t_env, d_unc, e_unc, st_unc = stack.pop()
                    cmds.append(ParsedCommand(scope_op="pop"))
                    prev_op = ""
                elif k == "isolated":
                    run_child(evt[1], t_dir, t_env, d_unc, e_unc, st_unc)
                continue

            seg_t, seg_hd = evt[1], evt[2]
            nxt_op = evts[idx + 1][1] if (idx + 1 < len(evts) and evts[idx + 1][0] == "op") else ""
            in_pipe, in_cond, op_before, prev_op = prev_op in ("|", "|&") or nxt_op in ("|", "|&"), cdepth > 0 or prev_op in ("&&", "||"), prev_op, ""
            argv, rtgts, in_r, hss = strip_redirections(seg_t)
            rtuple = tuple(rtgts)
            rem, s_env_m, eff_d, w_sp, is_lkp, x_evts, c_del, b_open, w_du, w_eu, w_err = strip_wrappers(argv, t_dir, depth, full_sens)
            cdepth, in_cond = cdepth + c_del, in_cond or c_del > 0
            b_stack.extend([in_cond] * b_open)
            cdepth += b_open if in_cond else 0
            dspans.extend(w_sp)
            if x_evts:
                run_child(x_evts, eff_d, {**t_env, **s_env_m}, d_unc or w_du, e_unc or w_eu, st_unc, s_env_m)
            if w_err:
                set_unsup(w_err)
                continue
            if is_lkp or not rem:
                if is_lkp:
                    cmds.append(ParsedCommand("command", tuple(t.value for t in argv), s_env_m, eff_d, is_lookup=True, redir_targets=rtuple, in_conditional=in_cond))
                else:
                    st_unc = st_unc or (bool(in_r) and not in_pipe)
                    if s_env_m and not in_pipe:
                        cmds.append(ParsedCommand("", (), s_env_m, eff_d, is_pure_env=True, redir_targets=rtuple, in_conditional=in_cond))
                continue
            if not rem[0].has_quote and rem[0].value in ("for", "select", "fi", "done", "}"):
                rv = rem[0].value
                cdepth = cdepth + 1 if rv in ("for", "select") else (max(0, cdepth - 1) if (rv in COND_CLOSE_KW or (b_stack and b_stack.pop())) else cdepth)
                continue

            prog, tvals = os.path.basename(rem[0].value), tuple(t.value for t in rem)
            eff_env, s_du, s_eu, gi, ghi = {**t_env, **s_env_m}, d_unc or w_du, e_unc or w_eu, None, None
            if in_pipe:
                cmds.append(ParsedCommand(scope_op="push"))
            if _is_dyn(rem[0]) and ((depth > 0 and full_sens) or any(v in ("commit", "push") or v in GH_GROUPS for v in tvals[1:])):
                set_unsup("Dynamic command name referencing sensitive git/gh command.")
            elif prog in ("export", "unset") and not in_pipe:
                for t in rem[1:]:
                    ek, has_eq, ev = t.value.partition("=")
                    if ek in ("GIT_DIR", "GIT_WORK_TREE") and (prog == "unset" or has_eq):
                        if in_cond or (prog == "export" and _is_dyn_path(t)):
                            e_unc = True
                        elif prog == "export":
                            t_env[ek] = ev
                        else:
                            t_env.pop(ek, None)
            elif prog == "cd":
                nd, np, csp, cdu, cabs = _parse_cd(rem, t_dir, p_dir, depth)
                dspans.extend(csp)
                if not in_pipe:
                    d_unc = True if (in_cond or cdu) else (False if cabs else d_unc)
                    if not (in_cond or cdu):
                        t_dir, p_dir = nd, np
                eff_d = t_dir
            elif prog == "git":
                gi = parse_git_command(rem, eff_d, full_sens, eff_env, depth)
                dspans.extend(gi.dir_spans)
                if gi.unsupported_reason:
                    set_unsup(gi.unsupported_reason)
                elif gi.subcmd in ("commit", "push") and ((s_du and not gi.has_abs_root) or s_eu):
                    set_unsup("Uncertain directory or GIT_DIR for git commit/push.")
                elif gi.subcmd == "commit":
                    needs_c = True
                    if (tgt := {"dir": gi.repo_dir, "git_dir": gi.git_dir, "work_tree": gi.work_tree}) not in ctargets:
                        ctargets.append(tgt)
                    cfile_c.extend(gi.commit_files)
                    if gi.uses_stdin:
                        attach_stdin(cfile_c, in_r, seg_hd, hss, op_before, eff_d, s_du, st_unc, depth)
            elif prog == "gh":
                ghi = parse_gh_command(rem, eff_d, depth)
                if ghi.unsupported_reason:
                    set_unsup(ghi.unsupported_reason)
                elif ghi.is_post:
                    if s_du and any(c.is_relative for c in ghi.post_files):
                        set_unsup("Relative gh post file path after uncertain directory change.")
                    needs_p = True
                    pfile_c.extend(ghi.post_files)
                    if ghi.uses_stdin:
                        attach_stdin(pfile_c, in_r, seg_hd, hss, op_before, eff_d, s_du, st_unc, depth)
            cmds.append(ParsedCommand(prog, tvals, s_env_m, eff_d, git_info=gi, gh_info=ghi, redir_targets=rtuple, in_conditional=in_cond))
            if prog in SHELL_PROGS:
                scripts = [st.value] if (st := _extract_shell_c(rem)) is not None else []
                if not scripts and any(_is_dyn(t) for t in rem[1:]) and (full_sens or text_mentions_sensitive(" ".join(tvals[1:]))):
                    set_unsup("Dynamic shell options with sensitive git/gh command.")
                for hs in hss:
                    set_unsup("Dynamic here-string fed to shell interpreter.") if (_is_dyn(hs) and (full_sens or text_mentions_sensitive(hs.value))) else scripts.append(hs.value)
                for scr in scripts + [body for body, _ in seg_hd]:
                    run_child(_lex(scr, 0, depth + 1)[0], eff_d, eff_env, s_du, s_eu, st_unc, s_env_m)
            elif prog == "eval":
                ea = rem[2:] if len(rem) > 1 and rem[1].value == "--" else rem[1:]
                if (joined := " ".join(t.value for t in ea)) and (full_sens or text_mentions_sensitive(joined)):
                    walk(_lex(joined, 0, depth + 1)[0], (eff_d, p_dir, eff_env, s_du, s_eu, st_unc), depth + 1)
            if in_pipe:
                cmds.append(ParsedCommand(scope_op="pop"))

    walk(_lex(cmd, 0, 0)[0], (base_cwd, None, {}, False, False, False), 0)
    all_paths = tuple(dict.fromkeys(c.path for c in cfile_c + pfile_c))
    if unsup:
        return Analysis(UNSUPPORTED, False, False, unsup, cmd, commands=tuple(cmds), all_file_paths=all_paths, event_cwd=base_cwd)
    mspans, cfiles, pfiles = list(dspans), [], []
    for cands, dest in ((cfile_c, cfiles), (pfile_c, pfiles)):
        for c in cands:
            if os.path.isfile(c.path):
                if c.path not in dest:
                    dest.append(c.path)
                if c.mask_span is not None:
                    mspans.append(c.mask_span)
    out = SCAN_POST if needs_p else (SCAN_COMMIT if needs_c else NO_SCAN)
    return Analysis(out, needs_c, needs_p, "", apply_masks(cmd, mspans) if (needs_c or needs_p) else cmd, tuple(ctargets), tuple(cfiles), tuple(pfiles), tuple(cmds), all_paths, base_cwd)

def classify_command(cmd, cwd=""):
    return analyze_command(cmd, cwd).to_dict()

def classify_hook_payload(raw_text):
    try:
        data = json.loads(raw_text)
    except Exception:
        return Analysis(outcome=ERROR, reason="Malformed hook JSON.").to_dict()
    if not isinstance(data, dict) or not isinstance(data.get("tool_input"), dict):
        return Analysis(outcome=ERROR, reason="Hook JSON must be an object with object tool_input.").to_dict()
    ti, cwd = data["tool_input"], data.get("cwd")
    if "command" not in ti or not isinstance(ti["command"], str) or (cwd is not None and not isinstance(cwd, str)):
        return Analysis(outcome=ERROR, reason="Hook JSON command and optional cwd must be strings.").to_dict()
    return classify_command(ti["command"], cwd or "")

def _emit_result_dir(res, out_dir):
    out, nc, np = res.get("outcome"), res.get("needs_commit"), res.get("needs_post")
    fields = {k: res.get(k, "") for k in ("reason", "masked_command", "event_cwd")}
    if out not in OUTCOMES or not isinstance(nc, bool) or not isinstance(np, bool) or not all(isinstance(v, str) for v in fields.values()):
        raise ValueError("Invalid classifier fields")
    if (out == NO_SCAN and (nc or np)) or (out in (SCAN_COMMIT, SCAN_POST) and not (nc or np)):
        raise ValueError("Inconsistent outcome flags")
    for name, txt in [("outcome", out), ("needs_commit", "1" if nc else "0"), ("needs_post", "1" if np else "0"), *fields.items()]:
        with open(os.path.join(out_dir, name), "w", encoding="utf-8") as fh:
            fh.write(txt)
    target_vals = [item.get(k, "") for item in res.get("commit_targets", []) for k in ("dir", "git_dir", "work_tree")]
    for name, vals in (("commit_targets", target_vals), ("commit_files", res.get("commit_files", [])), ("post_files", res.get("post_files", []))):
        with open(os.path.join(out_dir, name), "wb") as fh:
            for v in vals:
                if not isinstance(v, str):
                    raise ValueError(f"Invalid {name} entry")
                fh.write(v.encode("utf-8") + b"\0")

def main(argv=None):
    p = argparse.ArgumentParser(description="Shared shell command classifier.")
    p.add_argument("--hook-json", action="store_true", help="Read PreToolUse hook JSON from stdin.")
    p.add_argument("--emit-dir", default="", help="Write unpacked classification fields into this directory.")
    args = p.parse_args(argv)
    if not args.hook_json:
        p.error("--hook-json is required")
    try:
        res = classify_hook_payload(sys.stdin.read())
    except Exception as exc:
        res = Analysis(outcome=ERROR, reason=f"Classifier error: {exc}").to_dict()
    _emit_result_dir(res, args.emit_dir) if args.emit_dir else print(json.dumps(res))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
