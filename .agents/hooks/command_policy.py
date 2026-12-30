"""Cooperative-agent shell command classifier shared by Antigravity, Codex, and Claude Code.

PreToolUse guardrail for cooperative agents (NOT a hostile-code sandbox). Catches accidental
privacy leaks, pushes to main, TV swipes, and signing-credential reads/writes without executing
commands (Python 3.9+ stdlib). Fails closed on malformed input, broken classifier, scanner I/O
errors, and ambiguous sensitive git/gh commands (eval, env -S, dynamic paths/options). Hard
enforcement stays in .githooks/, main branch ruleset, CI privacy checks, and the host sandbox.
Carries the same oversight protection as guard.py and .claude/hooks/privacy_check.sh.
"""
import argparse, io, json, os, re, shlex, sys
from types import SimpleNamespace
from typing import Dict, List, NamedTuple, Optional, Sequence, Tuple

NO_SCAN, SCAN_COMMIT, SCAN_POST, UNSUPPORTED, ERROR = "NO_SCAN", "SCAN_COMMIT", "SCAN_POST", "UNSUPPORTED", "ERROR"
OUTCOMES = (NO_SCAN, SCAN_COMMIT, SCAN_POST, UNSUPPORTED, ERROR)
_S = lambda s: frozenset(s.split())
ENV_ASSIGN_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
SENSITIVE_RE = re.compile(r"(?:^|[^A-Za-z0-9_])(git|gh|adb|key\.properties|settings|swipe|reboot|pm)(?:[^A-Za-z0-9_]|$)|\.(?:jks|keystore)(?:\W|$)", re.I)
RAW_PARTS_RE, ARITH_RE = re.compile(r"'[^']*'|\"(?:\\.|[^\"])*\"|\\.|[^'\"\\]+"), re.compile(r"\(\((?:[^()]*|\([^()]*\))*\)\)")
SHELLS, SHELL_VAL = _S("sh bash zsh dash ksh"), _S("-o +o -O +O --rcfile --init-file")
PREFIX_KW, COND_OPEN, COND_CLOSE = _S("{ } ! if then elif else do while until time"), _S("if while until for case"), _S("fi done esac")
REDIR_OPS = _S("<<< << &>> &> >> >| >& <> <& > <")
GIT_VAL = _S("-C -c --git-dir --work-tree --namespace --super-prefix --config-env --attr-source")
GIT_BOOL = _S("--no-pager -p --paginate -P --bare -h --help -v --version --exec-path")
GIT_COMMIT_VAL = _S("--message --file --template --reuse-message --reedit-message --fixup --squash --author --date --cleanup --pathspec-from-file --trailer")
GH_GROUPS, GH_REL_GUARD = _S("pr issue release workflow api"), _S("create edit delete delete-asset upload download")
GH_POST = {"pr": _S("create edit comment review merge close reopen"), "issue": _S("create edit comment close reopen"), "release": _S("create edit")}
GH_KNOWN = GH_POST["pr"] | GH_REL_GUARD | _S("list view status diff checks checkout ready lock unlock delete run enable disable verify verify-asset")
_PI = _S("--body -b --body-file -F --title -t --base -B --head -H --label -l --assignee -a --milestone -m")
GH_MID_VAL = {"workflow": _S("--ref"), "pr": _PI, "issue": _PI, "release": _S("--archive -A --pattern --dir -D --target -t --title --notes -n --notes-file -F")}
GH_NONAPI_VAL = _S("--body --title --repo --hostname --label --add-label --remove-label --assignee --add-assignee --remove-assignee --reviewer --add-reviewer --remove-reviewer --project --add-project --remove-project --milestone --base --head --template --notes --notes-start-tag --target --discussion-category --subject --author-email --match-head-commit --recover")
GH_API_VAL, GH_API_BOOL = _S("--header --jq --template --preview --cache --hostname"), _S("--include --paginate --slurp --silent --verbose --help")
Token = NamedTuple("Token", [("value", str), ("raw", str), ("start", int), ("end", int), ("quoted", bool), ("has_expansion", bool), ("has_glob", bool), ("is_redir", bool)])

class _Rec(SimpleNamespace):
    _d: Dict[str, object] = {}
    def __init__(self, **kw):
        d = {k: (list(v) if isinstance(v, list) else dict(v) if isinstance(v, dict) else v) for k, v in self._d.items()}
        d.update(kw); super().__init__(**d)
class GitCommand(_Rec): _d = dict(subcmd="", repo_dir="", git_dir="", work_tree="", subcmd_args=[], files=[], unsupported_reason="")
class GhCommand(_Rec): _d = dict(group="", verb="", is_post=False, guard_action=None, files=[], unsupported_reason="")
class ParsedCommand(_Rec): _d = dict(prog="", tokens=[], seg_env={}, effective_dir="", redir_targets=[], is_pure_env=False, is_lookup=False, in_conditional=False, in_subshell_or_bg=False, scope_op="", git_info=None, gh_info=None)
class Analysis(_Rec): _d = dict(outcome=NO_SCAN, reason="", event_cwd="", masked_command="", needs_commit=False, needs_post=False, commit_targets=[], commit_files=[], post_files=[], post_dirs=[], all_file_paths=[], commands=[])

def resolve_dir(base: str, target: str) -> str:
    """Resolve target against base without lexical normpath (preserves symlinks like link/..)."""
    exp = os.path.expanduser(target)
    return base if not exp else (exp if os.path.isabs(exp) or not base else os.path.join(base, exp))

def _scan_subst(s: str, i: int, dq: bool, substs: List[str]) -> int:
    n = len(s)
    if s[i] == "`":
        j = i + 1
        while j < n and s[j] != "`": j += 2 if s[j] == "\\" and j + 1 < n else 1
        substs.append(re.sub(r'\\([\\$`"])' if dq else r"\\([\\$`])", r"\1", s[i + 1:j]))
        return min(j + 1, n)
    arith = s[i:i + 3] == "$((" or s[i:i + 2] == "(("
    st = i + (3 if s[i:i + 3] == "$((" else 2 if s[i:i + 2] in ("$(", "((") else 1)
    j, depth, isq, idq = st, (2 if arith else 1), False, False
    while j < n and depth > 0:
        c = s[j]
        if isq: isq, j = c != "'", j + 1
        elif c == "\\" and j + 1 < n: j += 2
        elif c == '"': idq, j = not idq, j + 1
        elif not idq and c == "'": isq, j = True, j + 1
        elif s[j:j + 3] == "$((" or s[j:j + 2] == "$(" or c == "`": j = _scan_subst(s, j, idq, substs if arith else [])
        elif not idq and c in "()": depth, j = depth + (1 if c == "(" else -1), j + 1
        else: j += 1
    if not arith: substs.append(s[st:j - (1 if j > st and s[j - 1] == ")" else 0)])
    return j

def _split_segments(text: str) -> List[dict]:
    segs, substs, hd_q, n, i, s0, sq, dq, prev = [], [], [], len(text), 0, 0, False, False, ""
    mk = lambda t, off, sb, sa, sub: {"t": t, "off": off, "sb": sb, "sa": sa, "sub": sub, "hd": [], "uhd": False, "bg": False}
    def flush(end: int, sep: str) -> None:
        nonlocal substs, prev
        raw = text[s0:end]; st = raw.strip(" \t\r")
        if st or substs: segs.append(mk(st, s0 + len(raw) - len(raw.lstrip(" \t\r")), prev, sep, substs))
        elif segs and sep: segs[-1]["sa"] = segs[-1]["sa"] or sep
        k = len(segs) - 1 if sep == "&" else -1
        while k >= 0 and segs[k]["t"] not in ("(", ")"):
            segs[k]["bg"] = True; k = -1 if segs[k]["sb"] in ("", ";", "\n", "&", "(", ")") else k - 1
        substs, prev = [], sep
    while i < n:
        c = text[i]
        if sq: sq, i = c != "'", i + 1
        elif c == "\\" and i + 1 < n: i += 2
        elif c == '"': dq, i = not dq, i + 1
        elif text[i:i + 3] == "$((" or text[i:i + 2] == "$(" or c == "`": i = _scan_subst(text, i, dq, substs)
        elif dq: i += 1
        elif c == "'": sq, i = True, i + 1
        elif c == "#" and (i == s0 or text[i - 1] in " \t\r\n;|&()"): i = n if (nl := text.find("\n", i)) == -1 else nl
        elif c == "(" and ((text[i:i + 2] == "((" and ARITH_RE.match(text[i:])) or (i > s0 and text[i - 1] in "<>")): i = _scan_subst(text, i, False, substs)
        elif text[i:i + 3] == "<<<": i += 3
        elif text[i:i + 2] == "<<":
            m = re.match(r"<<(-?)[ \t]*([^\s;|&()<>]+)", text[i:])
            dl = re.sub(r"['\"\\]", "", m[2]) if m else ""
            if m and dl: hd_q.append((dl, bool(m[1]), len(segs))); i += m.end()
            else: i += 2
        elif text[i:i + 2] in ("&&", "||"): flush(i, text[i:i + 2]); i = s0 = i + 2
        elif c in ";|\n()":
            flush(i, c); (segs.append(mk(c, i, c, c, [])) if c in "()" else None); i += 1
            if c == "\n" and hd_q:
                for dl, st_t, tidx in hd_q:
                    me = re.search(rf"(?m)^(?:\t*){re.escape(dl)}$" if st_t else rf"(?m)^{re.escape(dl)}$", text[i:])
                    if me and 0 <= tidx < len(segs): segs[tidx]["hd"].append(text[i:i + me.start()]); i = min(i + me.end() + 1, n)
                    else: i = n; (segs[tidx].update(uhd=True) if 0 <= tidx < len(segs) else None)
                hd_q.clear()
            s0 = i
        elif c == "&" and not ((i > s0 and text[i - 1] in "<>") or (i + 1 < n and text[i + 1] == ">")): flush(i, "&"); i = s0 = i + 1
        else: i += 1
    flush(n, "")
    for _, _, tidx in hd_q: (segs[tidx].update(uhd=True) if 0 <= tidx < len(segs) else None)
    return segs

def _tokenize_and_strip(seg: str, off: int):
    buf = io.StringIO(seg); lx = shlex.shlex(buf, posix=True, punctuation_chars="<>&|"); lx.whitespace_split, lx.commenters = True, ""
    raw_toks: List[Token] = []
    while (p0 := buf.tell() - len(lx._pushback_chars)) >= 0 and (val := lx.get_token()) is not None:
        chunk = seg[p0:buf.tell() - len(lx._pushback_chars)]; raw = chunk.strip(); st = (off + p0 + len(chunk) - len(chunk.lstrip())) if off >= 0 else -1
        parts = RAW_PARTS_RE.findall(raw); q = any(p[0] in "'\"\\" for p in parts)
        raw_toks.append(Token(val, raw, st, (st + len(raw)) if st >= 0 else -1, q,
                              any(p[0] not in "'\\" and re.search(r"(?<!\\)[$`]", p) for p in parts),
                              any(p[0] not in "'\"\\" and any(c in p for c in "*?[") for p in parts), (not q) and val in REDIR_OPS))
    argv, stdin_f, hstr, rtgts, i = [], [], [], [], 0
    while i < len(raw_toks):
        t = raw_toks[i]
        if not t.is_redir: argv.append(t); i += 1; continue
        fd = argv.pop().value if argv and not argv[-1].quoted and argv[-1].raw.isdigit() and argv[-1].end == t.start else ""
        j = i + (2 if t.value == "<<" and i + 1 < len(raw_toks) and raw_toks[i + 1].raw == "-" and raw_toks[i + 1].start == t.end else 1)
        tgt = raw_toks[j] if j < len(raw_toks) and not raw_toks[j].is_redir else None
        if tgt is not None:
            if t.value == "<" and fd in ("", "0"): stdin_f.append(tgt)
            (hstr if t.value == "<<<" else rtgts).append(tgt.value) if t.value not in ("<<", ">&", "<&") else None
        i = j + (1 if tgt is not None else 0)
    return argv, stdin_f, hstr, rtgts

def split_shell_segments(cmd: str) -> List[List[str]]:
    out: List[List[str]] = []
    for s in _split_segments(cmd):
        if s["t"] not in ("", "(", ")"):
            try: argv, _, _, _ = _tokenize_and_strip(s["t"], -1); out.extend([[t.value for t in argv]] if argv else [])
            except ValueError: out.append(s["t"].split())
        for sub in s["sub"]: out.extend(split_shell_segments(sub))
    return out

def _flag_val(toks: List[Token], i: int):
    t, v = toks[i], toks[i].value
    if v.startswith("--") and "=" in v: return t, v.split("=", 1)[1], (t.raw.find("=") + 1 if "=" in t.raw else 0), 1
    if not v.startswith("--") and len(v) > 2: return t, v[2:], (2 if t.raw.startswith(v[:2]) else 0), 1
    return (toks[i + 1], toks[i + 1].value, 0, 2) if i + 1 < len(toks) else (None, "", 0, 1)

def _mask(ctx: dict, tok: Token, tag: str, pfx: int = 0) -> None:
    if ctx["d"] == 0 and tok.start >= 0 and not tok.has_expansion and "$" not in tok.raw and "`" not in tok.raw and tok.start + pfx < tok.end:
        ctx["spans"].append((tok.start + pfx, tok.end, tag)); ctx["mids"].add(id(tok))

def _add_file(ctx: dict, val: str, tok: Token, base_dir: str, out: List[str], pfx: int = 0, chk_unc: bool = True) -> str:
    def rec(v: str, tk: Token, bd: str, pf: int, chk: bool) -> str:
        if tk.has_expansion or tk.has_glob: return "Dynamic or glob file path is unsupported."
        if chk and ctx["unc"] and not os.path.isabs(os.path.expanduser(v)): return "Ambiguous cwd for relative file."
        r = resolve_dir(bd, v); ctx["paths"].append(r)
        if os.path.isfile(r): out.append(r); _mask(ctx, tk, "<file>", pf); return ""
        return "Non-regular file path is unsupported." if os.path.exists(r) else ""
    if val != "-": return rec(val, tok, base_dir, pfx, chk_unc)
    if not ctx["stdin"]: return "" if ctx["inline"] else "Piped or unredirected stdin ('-') is unsupported."
    return next((e for sf in ctx["stdin"] if (e := rec(sf.value, sf, ctx["sdir"], 0, True))), "")

def _iter_opts(toks: List[Token], long_v, short_v, *, att_only=(), ok_long=None, ok_short=None):
    i = 0
    while i < len(toks) and toks[i].value != "--":
        t, v = toks[i], toks[i].value
        if v.startswith("--"):
            fl, eq, ev = v.partition("=")
            if ok_long is not None and fl not in ok_long: yield ("ERR", t, f"Unsupported flag '{fl}'.", 0); return
            if fl not in long_v: yield (fl, t, "", 0); i += 1
            elif eq: yield (fl, t, ev, t.raw.find("=") + 1 if "=" in t.raw else 0); i += 1
            elif i + 1 < len(toks): yield (fl, toks[i + 1], toks[i + 1].value, 0); i += 2
            else: yield ("ERR", t, f"Missing value for {fl}.", 0); return
        elif v.startswith("-") and len(v) >= 2:
            for pos, ch in enumerate(v[1:]):
                rs = v[2 + pos:]
                if ok_short is not None and ch not in ok_short: yield ("ERR", t, f"Unsupported flag '-{ch}'.", 0); return
                if ch in short_v:
                    if rs: yield ("-" + ch, t, rs, 2 + pos if t.raw.startswith(v[:2 + pos]) else 0)
                    elif i + 1 < len(toks): yield ("-" + ch, toks[i + 1], toks[i + 1].value, 0); i += 1
                    else: yield ("ERR", t, f"Missing value for -{ch}.", 0); return
                    break
                yield ("-" + ch, t, rs if ch in att_only else "", 0)
                if ch in att_only: break
            i += 1
        else: yield ("", t, v, 0); i += 1

_def_ctx = lambda b: {"spans": [], "mids": set(), "paths": [], "d": 1, "stdin": [], "inline": False, "sdir": b, "unc": False}
_as_toks = lambda xs: [t if isinstance(t, Token) else Token(str(t), str(t), -1, -1, False, False, False, False) for t in xs]
_dyn_opt = lambda t: t.has_expansion and (t.raw.startswith("$") or t.raw.startswith('"$'))
_skip_gh = lambda a, k: (((k + 2, "") if k + 1 < len(a) else (k, f"Missing value for gh {a[k].value}.")) if a[k].value in ("-R", "--repo", "--hostname") else ((k + 1, "") if a[k].value.startswith(("-R", "--repo=", "--hostname=")) and len(a[k].value) > 2 else (-1, "")))

def parse_git_command(raw_tokens: Sequence, base_dir: str = "", *, seg_env=None, exp_git=None, seg_g_unc=False, ctx=None) -> GitCommand:
    toks, ctx, seg_env, exp_git = _as_toks(raw_tokens), ctx or _def_ctx(base_dir), seg_env or {}, exp_git or {}
    repo_dir, raw_gd, raw_wt, dyn_dir, has_abs, i = base_dir, None, None, False, False, 1
    while i < len(toks) and toks[i].value != "--":
        v = toks[i].value; fl = v.split("=", 1)[0] if v.startswith("--") else (v[:2] if v.startswith(("-C", "-c")) and len(v) > 2 else v)
        if fl in GIT_VAL or v.startswith("--exec-path="):
            vt, val, pfx, step = _flag_val(toks, i)
            if vt is None: return GitCommand(unsupported_reason=f"Missing value for git {fl}.")
            i += step
            if fl in ("-C", "--git-dir", "--work-tree"):
                if vt.has_expansion or vt.has_glob: dyn_dir = True
                else:
                    if fl == "-C": repo_dir, has_abs = resolve_dir(repo_dir, val), has_abs or os.path.isabs(os.path.expanduser(val))
                    elif fl == "--git-dir": raw_gd, has_abs = val, has_abs or os.path.isabs(os.path.expanduser(val))
                    else: raw_wt = val
                    _mask(ctx, vt, "<dir>", pfx)
        elif v in GIT_BOOL: i += 1
        elif v.startswith("-"):
            if any(x.value in ("commit", "push") or x.has_expansion for x in toks[i + 1:]): return GitCommand(unsupported_reason=f"Unsupported git option '{v}'.")
            i += 1
        else: break
    i += 1 if i < len(toks) and toks[i].value == "--" else 0
    if i >= len(toks): return GitCommand(repo_dir=repo_dir)
    subcmd, sub_args, explicit_gd = toks[i].value, toks[i + 1:], raw_gd is not None
    git_unc = seg_g_unc or ("GIT_DIR" in exp_git and exp_git["GIT_DIR"] is None and "GIT_DIR" not in seg_env)
    raw_gd = raw_gd if explicit_gd else seg_env.get("GIT_DIR", exp_git.get("GIT_DIR"))
    raw_wt = raw_wt if raw_wt is not None else seg_env.get("GIT_WORK_TREE", exp_git.get("GIT_WORK_TREE"))
    if subcmd in ("commit", "push"):
        err = (f"Dynamic dir flag on git {subcmd}." if dyn_dir else
               f"Ambiguous cwd for git {subcmd}." if ctx["unc"] and not (has_abs or (raw_gd and os.path.isabs(os.path.expanduser(raw_gd)))) else
               f"Ambiguous GIT_DIR for git {subcmd}." if git_unc and not explicit_gd else "")
        if err: return GitCommand(subcmd=subcmd, unsupported_reason=err)
    gd, wt, files = (resolve_dir(repo_dir, raw_gd) if raw_gd else ""), (resolve_dir(repo_dir, raw_wt) if raw_wt else ""), []
    if subcmd == "commit":
        for fl, vt, val, pfx in _iter_opts(sub_args, GIT_COMMIT_VAL, set("FtmCc"), att_only=("u", "S")):
            err = val if fl == "ERR" else (_add_file(ctx, val, vt, repo_dir, files, pfx, False) if fl in ("-F", "--file", "-t", "--template") else "")
            if err: return GitCommand(subcmd=subcmd, unsupported_reason=err)
    return GitCommand(subcmd=subcmd, repo_dir=repo_dir, git_dir=gd, work_tree=wt, subcmd_args=sub_args, files=files)

def parse_gh_command(raw_tokens: Sequence, base_dir: str = "", *, ctx: Optional[dict] = None) -> GhCommand:
    toks, ctx, i = _as_toks(raw_tokens), ctx or _def_ctx(base_dir), 1
    while i < len(toks) and toks[i].value != "--":
        nxt, err = _skip_gh(toks, i)
        if err: return GhCommand(unsupported_reason=err)
        if nxt != -1: i = nxt; continue
        if toks[i].value in ("-h", "--help", "--version"): return GhCommand()
        if not toks[i].value.startswith("-"): break
        if any(t.value in GH_GROUPS or t.has_expansion for t in toks[i + 1:]): return GhCommand(unsupported_reason=f"Unsupported gh flag '{toks[i].value}'.")
        i += 1
    i += 1 if i < len(toks) and toks[i].value == "--" else 0
    if i >= len(toks): return GhCommand()
    group, rest = toks[i].value, toks[i + 1:]
    if _dyn_opt(toks[i]): return GhCommand(unsupported_reason="Dynamic gh subcommand is unsupported.")
    if group not in GH_GROUPS: return GhCommand(group=group)
    if group == "api":
        is_w, files, lv = False, [], _S("--method --raw-field --field --input") | GH_API_VAL
        for fl, vt, val, pfx in _iter_opts(rest, lv, set("XfFHqtp"), ok_long=lv | GH_API_BOOL, ok_short=set("XfFHqtpih")):
            err = val if fl == "ERR" else ("Dynamic option-like token on gh api." if fl == "" and _dyn_opt(vt) else "")
            if not err and fl in ("-X", "--method"): err, is_w = ("Dynamic gh api method.", is_w) if (not val or vt.has_expansion) else ("", is_w or val.upper() not in ("GET", "HEAD"))
            elif not err and fl in ("-f", "--raw-field"): is_w = True
            elif not err and fl in ("-F", "--field"):
                is_w = True
                if "=" in val:
                    _, rhs = val.split("=", 1); eq = vt.raw.find("=", pfx)
                    if rhs.startswith("@"): err = _add_file(ctx, rhs[1:], vt, base_dir, files, (at + 1) if (at := vt.raw.find("@", eq + 1 if eq != -1 else pfx)) != -1 else 0)
                    elif vt.has_expansion and eq != -1 and re.match(r'^["\']?\$', vt.raw[eq + 1:]): err = "Dynamic rhs in gh api -F/--field."
            elif not err and fl == "--input": is_w, err = True, _add_file(ctx, val, vt, base_dir, files, pfx)
            if err: return GhCommand(group="api", is_post=is_w, unsupported_reason=err)
        return GhCommand(group="api", is_post=is_w, files=files)
    mid_v, verb, kept, j = GH_MID_VAL[group], "", [], 0
    while j < len(rest):
        t, v = rest[j], rest[j].value
        if v == "--": kept.extend(rest[j:]); break
        nxt, err = _skip_gh(rest, j)
        if err: return GhCommand(group=group, unsupported_reason=err)
        if nxt != -1: j = nxt; continue
        if v.startswith("-"):
            kept.append(t)
            if "=" not in v and j + 1 < len(rest) and rest[j + 1].value not in GH_KNOWN and (v in mid_v or (group == "release" and v == "-p" and any(x.value == "download" for x in rest[j + 2:]))):
                kept.append(rest[j + 1]); j += 2
            else: j += 1
        else:
            if t.has_expansion: return GhCommand(group=group, unsupported_reason=f"Dynamic gh {group} verb.")
            verb = v; kept.extend(rest[j + 1:]); break
    sens = GH_POST.get(group, frozenset()) | (_S("run") if group == "workflow" else frozenset()) | (GH_REL_GUARD if group == "release" else frozenset())
    if verb and verb not in GH_KNOWN and any(x.value in sens for x in kept): return GhCommand(group=group, unsupported_reason=f"Ambiguous flag before gh {group} verb.")
    action = ("force_ask", "gh workflow run requires confirmation.") if group == "workflow" and verb == "run" else (("force_ask", f"gh release {verb} requires confirmation.") if group == "release" and verb in GH_REL_GUARD else None)
    is_post, files = verb in GH_POST.get(group, ()), []
    if is_post:
        vshort = set("FbtRlamnBHT") | ({"c"} if group in ("pr", "issue") and verb in ("close", "reopen") else set()) | ({"r", "p"} if group in ("pr", "issue") and verb in ("create", "edit") else set())
        vlong = _S("--body-file --notes-file --input") | GH_NONAPI_VAL | (_S("--comment") if verb in ("close", "reopen") else frozenset())
        pos_c, prev_dyn = 0, False
        for fl, vt, val, pfx in _iter_opts(kept, vlong, vshort):
            err = val if fl == "ERR" else (_add_file(ctx, val, vt, base_dir, files, pfx) if fl in ("-F", "--body-file", "--notes-file", "--input") else "")
            if not err and fl == "": err, prev_dyn, pos_c = ("Dynamic flag-like token on gh post." if (prev_dyn or (pos_c > 0 and _dyn_opt(vt))) else ""), _dyn_opt(vt), pos_c + 1
            elif fl != "": prev_dyn = False
            if err: return GhCommand(group=group, verb=verb, is_post=True, guard_action=action, unsupported_reason=err)
    return GhCommand(group=group, verb=verb, is_post=is_post, guard_action=action, files=files)

def _unwrap(argv: List[Token], raw_text: str, seg_env: dict, seg_dir: str, seg_unc: bool, ctx: dict):
    is_lookup = seg_g_unc = False
    while argv and os.path.basename(argv[0].value) in ("env", "command", "exec"):
        b, j = os.path.basename(argv[0].value), 1
        while j < len(argv) and argv[j].value.startswith("-") and argv[j].value != "-":
            tv = argv[j].value
            if tv == "--": j += 1; break
            if b == "env" and (tv in ("-i", "--ignore-environment", "-0", "--null", "-v", "--debug") or (not tv.startswith("--") and set(tv[1:]) <= {"i", "0", "v"})):
                if "i" in tv or tv == "--ignore-environment": seg_env.update({"ANDROID_SERIAL": "", "GIT_DIR": None, "GIT_WORK_TREE": None})
                j += 1
            elif b == "env" and (tv in ("-u", "--unset") or tv.startswith(("--unset=", "-u"))):
                _, u, _, step = _flag_val(argv, j); j += step
                if u in ("ANDROID_SERIAL", "GIT_DIR", "GIT_WORK_TREE"): seg_env[u] = "" if u == "ANDROID_SERIAL" else None
            elif b == "env" and (tv in ("-C", "--chdir") or tv.startswith(("--chdir=", "-C"))):
                dt, dv, pfx, step = _flag_val(argv, j); j += step
                if dt is None or dt.has_expansion or dt.has_glob: seg_unc = True
                else: seg_dir, seg_unc = resolve_dir(seg_dir, dv), (False if os.path.isabs(os.path.expanduser(dv)) else seg_unc); _mask(ctx, dt, "<dir>", pfx)
            elif b == "command" and not tv.startswith("--") and set(tv[1:]) <= {"p", "v", "V"}: is_lookup, j = is_lookup or ("v" in tv[1:] or "V" in tv[1:]), j + 1
            elif b == "exec" and (tv == "-a" or tv.startswith("-a") or tv in ("-c", "-l")): j += 2 if tv == "-a" else 1
            else: return [], seg_dir, seg_unc, False, False, (f"Unsupported {b} option '{tv}'." if SENSITIVE_RE.search(raw_text) else "")
        if is_lookup: return argv, seg_dir, seg_unc, True, seg_g_unc, ""
        while b == "env" and j < len(argv) and ENV_ASSIGN_RE.match(argv[j].value):
            k, v = argv[j].value.split("=", 1); seg_env[k] = v; seg_g_unc = seg_g_unc or (k in ("GIT_DIR", "GIT_WORK_TREE") and (argv[j].has_expansion or argv[j].has_glob)); j += 1
        argv = argv[j:]
    return argv, seg_dir, seg_unc, is_lookup, seg_g_unc, ""

def analyze_command(cmd: str, cwd: str = "") -> Analysis:
    res = Analysis(event_cwd=cwd or "")
    if not cmd or not cmd.strip(): return res
    spans, mids, extras, unsup = [], set(), [], []
    fail = lambda m: unsup.append(m) if (m and not unsup) else None
    add_u = lambda lst, xs: [lst.append(x) for x in xs if x and x not in lst]
    def walk(text: str, start_dir: str, depth: int) -> None:
        segs, cond_d, brace_c, stack, sd = _split_segments(text), 0, [], [], {"dir": start_dir, "d_unc": False, "and_cd": False, "exp": {}}
        def walk_sub(body: str, bdir: str, env=None) -> None:
            res.commands.append(ParsedCommand(scope_op="push", seg_env=env or {})); walk(body, bdir, depth + 1); res.commands.append(ParsedCommand(scope_op="pop"))
        for idx, seg in enumerate(segs):
            st = seg["t"]
            if st == "(": stack.append({**sd, "exp": dict(sd["exp"])}); res.commands.append(ParsedCommand(scope_op="push")); continue
            if st == ")":
                if stack: sd = stack.pop(); res.commands.append(ParsedCommand(scope_op="pop"))
                continue
            if sd["and_cd"] and seg["sb"] not in ("&&", "|"): sd["d_unc"], sd["and_cd"] = True, False
            for sub in seg["sub"]: walk_sub(sub, sd["dir"])
            if not st: continue
            if seg["uhd"] and SENSITIVE_RE.search(st): fail("Unclosed heredoc on sensitive command."); continue
            try: argv, stdin_f, hstr, rtgts = _tokenize_and_strip(st, seg["off"] if depth == 0 else -1)
            except ValueError as exc: fail(f"Unparseable sensitive command ({exc}).") if SENSITIVE_RE.search(st) or SENSITIVE_RE.search(text) else None; continue
            while argv and not argv[0].quoted and argv[0].value in (COND_CLOSE | COND_OPEN | PREFIX_KW):
                kw, argv = argv[0].value, argv[1:]
                if kw == "{": brace_c.append(cond_d > 0 or seg["sb"] in ("&&", "||") or any(brace_c))
                elif kw == "}": brace_c.pop() if brace_c else None
                elif kw in COND_CLOSE: cond_d = max(0, cond_d - 1)
                elif kw in ("for", "case"): cond_d += 1; argv = []; break
                elif kw in COND_OPEN: cond_d += 1
                elif kw == "time":
                    while argv and argv[0].value in ("-p", "--"): argv = argv[1:]
            if not argv: continue
            in_sub, in_cond = (seg["sb"] == "|" or seg["sa"] == "|" or seg["bg"]), (cond_d > 0 or seg["sb"] == "||" or any(brace_c))
            cond_eff, seg_env, env_toks, seg_g_unc = (in_cond or seg["sb"] == "&&"), {}, [], False
            while argv and ENV_ASSIGN_RE.match(argv[0].value) and not argv[0].raw.startswith(("'", '"')):
                k, v = argv[0].value.split("=", 1); seg_env[k] = v; env_toks.append(argv[0])
                seg_g_unc = seg_g_unc or (k in ("GIT_DIR", "GIT_WORK_TREE") and (argv[0].has_expansion or argv[0].has_glob)); argv = argv[1:]
            if not argv:
                for t in ([] if in_sub else env_toks):
                    k, v = t.value.split("=", 1)
                    if k in sd["exp"]: sd["exp"][k] = None if (cond_eff or t.has_expansion) else v
                res.commands.append(ParsedCommand(seg_env=seg_env, effective_dir=sd["dir"], is_pure_env=True, in_conditional=cond_eff, in_subshell_or_bg=in_sub)); continue
            ctx = {"spans": spans, "mids": mids, "paths": res.all_file_paths, "d": depth, "stdin": stdin_f, "inline": bool(seg["hd"] or hstr), "sdir": sd["dir"], "unc": sd["d_unc"]}
            argv, seg_dir, seg_unc, is_lookup, u_g_unc, err = _unwrap(argv, st, seg_env, sd["dir"], sd["d_unc"], ctx)
            seg_g_unc = seg_g_unc or u_g_unc
            if err or not argv: fail(err); continue
            if is_lookup: res.commands.append(ParsedCommand(is_lookup=True, effective_dir=seg_dir)); continue
            ctx["sdir"], ctx["unc"], prog, tok_vals = seg_dir, seg_unc, os.path.basename(argv[0].value), [t.value for t in argv]
            if prog == "cd" and not in_sub:
                ca = [t for t in argv[1:] if t.value not in ("-L", "-P")]
                ca = ca[1:] if ca and ca[0].value == "--" else ca
                if not ca: sd["d_unc"], sd["dir"] = (True, sd["dir"]) if in_cond else (False, os.path.expanduser("~"))
                elif ca[0].value == "-" or ca[0].has_expansion or ca[0].has_glob or in_cond: sd["d_unc"] = True
                else: sd["dir"], sd["d_unc"], sd["and_cd"] = resolve_dir(sd["dir"], ca[0].value), (False if os.path.isabs(os.path.expanduser(ca[0].value)) else sd["d_unc"]), (sd["and_cd"] or seg["sb"] == "&&"); _mask(ctx, ca[0], "<dir>")
                continue
            if prog == "cd": continue
            if prog in ("export", "unset"):
                unexp = prog == "unset"
                for t in ([] if in_sub else argv[1:]):
                    if prog == "export" and t.value == "-n": unexp = True; continue
                    if t.value.startswith("-"): continue
                    k, eq, v = t.value.partition("=")
                    if k not in ("GIT_DIR", "GIT_WORK_TREE"): continue
                    if unexp: (sd["exp"].update({k: None}) if cond_eff and k in sd["exp"] else (sd["exp"].pop(k, None) if not cond_eff else None))
                    else: sd["exp"][k] = v if (eq and not cond_eff and not t.has_expansion) else None
                res.commands.append(ParsedCommand(prog=prog, tokens=tok_vals, effective_dir=seg_dir, in_conditional=cond_eff, in_subshell_or_bg=in_sub)); continue
            if prog == "eval": fail("Unsupported eval with sensitive command.") if SENSITIVE_RE.search(" ".join(tok_vals[1:])) else None; continue
            if prog in SHELLS:
                sc_t, j = None, 1
                while j < len(argv) and argv[j].value != "--" and argv[j].value.startswith(("-", "+")):
                    t, v = argv[j], argv[j].value
                    if v in SHELL_VAL: j += 2; continue
                    if v.startswith("-") and t.has_expansion: fail("Unsupported dynamic shell option.") if SENSITIVE_RE.search(st) else None; sc_t = None; break
                    if v in ("-c", "--command") or (v.startswith("-") and not v.startswith("--") and "c" in v[1:]): sc_t = argv[j + 1] if j + 1 < len(argv) else None; break
                    j += 1
                c_env, bodies = {k: v for k, v in seg_env.items() if v is not None}, ([sc_t.value] if sc_t is not None else [b for b in seg["hd"] + hstr if SENSITIVE_RE.search(b)])
                for b in bodies: walk_sub(b, seg_dir, c_env)
                if not bodies and seg["sb"] == "|" and idx > 0 and SENSITIVE_RE.search(segs[idx - 1]["t"]): fail("Unsupported piped shell input with sensitive command.")
                if rtgts: res.commands.append(ParsedCommand(prog=prog, tokens=tok_vals, effective_dir=seg_dir, redir_targets=rtgts))
                continue
            git_info = parse_git_command(argv, seg_dir, seg_env=seg_env, exp_git=sd["exp"], seg_g_unc=seg_g_unc, ctx=ctx) if prog == "git" else None
            gh_info = parse_gh_command(argv, seg_dir, ctx=ctx) if prog == "gh" else None
            if git_info and git_info.unsupported_reason: fail(git_info.unsupported_reason)
            elif git_info and git_info.subcmd == "commit": res.needs_commit = True; add_u(res.commit_targets, [(git_info.repo_dir, git_info.git_dir, git_info.work_tree)]); add_u(res.commit_files, git_info.files); extras.extend(t.value for t in argv if id(t) not in mids)
            if gh_info and gh_info.unsupported_reason: fail(gh_info.unsupported_reason)
            elif gh_info and gh_info.is_post: res.needs_post = True; add_u(res.post_dirs, [seg_dir]); add_u(res.post_files, gh_info.files); extras.extend(t.value for t in argv if id(t) not in mids)
            res.commands.append(ParsedCommand(prog=prog, tokens=tok_vals, seg_env={k: v for k, v in seg_env.items() if v is not None}, effective_dir=seg_dir, redir_targets=rtgts, in_conditional=cond_eff, in_subshell_or_bg=in_sub, git_info=git_info, gh_info=gh_info))
    walk(cmd, cwd or "", 0)
    if res.needs_post: add_u(res.post_dirs, [res.event_cwd])
    parts, cur = [], 0
    for s, e, tag in sorted(spans, key=lambda x: (x[0], -x[1])):
        if s >= cur: parts.extend((cmd[cur:s], tag)); cur = e
    masked = "".join(parts) + cmd[cur:]
    res.masked_command = masked + ("\n" + "\n".join(u) if (u := [v for v in extras if v and v not in masked]) else "")
    res.outcome = UNSUPPORTED if unsup else (SCAN_COMMIT if res.needs_commit else (SCAN_POST if res.needs_post else NO_SCAN))
    if unsup: res.reason, res.needs_commit, res.needs_post = unsup[0], False, False
    return res

def analyze_hook_json(raw_text: str) -> Analysis:
    try: data = json.loads(raw_text)
    except Exception as exc: return Analysis(outcome=ERROR, reason=f"Malformed hook JSON: {exc}")
    if not isinstance(data, dict) or not isinstance(data.get("tool_input"), dict): return Analysis(outcome=ERROR, reason="Hook JSON requires object root and tool_input.")
    ti = data["tool_input"]
    if "command" not in ti or not isinstance(ti["command"], str): return Analysis(outcome=ERROR, reason="Missing or non-string tool_input.command.")
    if "cwd" in data and not isinstance(data["cwd"], str): return Analysis(outcome=ERROR, reason="Non-string cwd in hook JSON.")
    return analyze_command(ti["command"], data.get("cwd", ""))

_FIELDS = ("outcome", "reason", "needs_commit", "needs_post", "masked_command", "event_cwd", "commit_targets", "commit_files", "post_files", "post_dirs")
def emit_dir(a: Analysis, out_dir: str) -> None:
    enc = {"needs_commit": "1" if a.needs_commit else "0", "needs_post": "1" if a.needs_post else "0",
           "commit_targets": "".join(f"{d}\0{g}\0{w}\0" for d, g, w in a.commit_targets),
           "commit_files": "".join(f"{f}\0" for f in a.commit_files), "post_files": "".join(f"{f}\0" for f in a.post_files),
           "post_dirs": "".join(f"{d}\0" for d in a.post_dirs)}
    for k in _FIELDS:
        with open(os.path.join(out_dir, k), "w", encoding="utf-8") as fh: fh.write(enc.get(k, getattr(a, k)))

def main(argv: Optional[Sequence[str]] = None) -> int:
    ap = argparse.ArgumentParser(add_help=False); ap.add_argument("--hook-json", action="store_true", required=True); ap.add_argument("--emit-dir", default="")
    ns = ap.parse_args(argv); a = analyze_hook_json(sys.stdin.read())
    if ns.emit_dir: emit_dir(a, ns.emit_dir)
    print(json.dumps({k: ([list(t) for t in getattr(a, k)] if k == "commit_targets" else getattr(a, k)) for k in _FIELDS}))
    return 0
if __name__ == "__main__": raise SystemExit(main())
