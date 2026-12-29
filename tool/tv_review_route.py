"""Advise the coordinator on one bounded review. No model or packet transport."""
import argparse
from datetime import datetime
import json
import re
import subprocess
import sys
import tempfile
import time

WINDOWS = {300: "5h", 10080: "weekly"}
CLOCK_SKEW_SECONDS = 5
BAD_DATA = (ValueError, TypeError, KeyError, AttributeError, OverflowError, RecursionError)


def unique(items):
    result = dict(items)
    if len(result) != len(items):
        raise ValueError("duplicate field")
    return result


def number(value, limit=100):
    if type(value) not in (float, int) or not 0 <= value <= limit:
        raise ValueError("invalid percentage")
    return value


def check_reset(reset, now, minutes):
    if not now < reset <= now + minutes * 60 + CLOCK_SKEW_SECONDS:
        raise ValueError("invalid reset time")


def codex_usage(snapshot, now):
    if snapshot.get("ordinaryUsageAllowed") is not True:
        raise ValueError("account denied")
    if "rateLimitsByLimitId" in snapshot:
        limits = snapshot["rateLimitsByLimitId"]["codex"]
    else:
        limits = snapshot["rateLimits"]
    for limit in (limits, snapshot.get("rateLimits") or {}):
        if (limit.get("rateLimitReachedType") is not None
                or (limit.get("credits") or {}).get("spendControlReached", False) is not False):
            raise ValueError("account limited")
    used = {}
    for key in ("primary", "secondary"):
        bucket = limits[key]
        minutes = bucket["windowDurationMins"]
        window = WINDOWS[minutes]
        check_reset(bucket["resetsAt"], now, minutes)
        used[window] = number(bucket["usedPercent"])
    if used.keys() != set(WINDOWS.values()):
        raise ValueError("missing window")
    return used


def agy_usage(response, family, now):
    command = response["command"]
    if response["status"] != "SUCCESS" or command["name"] != "usage":
        raise ValueError("usage refused")
    groups = command["data"]["groups"]
    name = "Gemini Models" if family == "gemini" else "Claude and GPT models"
    group, = [g for g in groups if g["name"].lower() == name.lower()]
    used = {}
    ids = set()
    for bucket in group["buckets"]:
        window = bucket["window"]
        minutes, = [m for m, w in WINDOWS.items() if w == window]
        remaining = number(bucket["remaining_fraction"], 1)
        # An unused bucket may have no running reset clock.
        if remaining != 1 or "reset_time" in bucket:
            reset = datetime.fromisoformat(bucket["reset_time"].replace("Z", "+00:00"))
            if not reset.tzinfo:
                raise ValueError("missing reset timezone")
            check_reset(reset.timestamp(), now, minutes)
        if not isinstance(bucket["id"], str) or not bucket["id"].strip():
            raise ValueError("missing bucket ID")
        if bucket["id"] in ids or window in used:
            raise ValueError("ambiguous window")
        ids.add(bucket["id"])
        used[window] = 100 * (1 - remaining)
    if used.keys() != set(WINDOWS.values()):
        raise ValueError("unexpected windows")
    return used


def candidate(listing, family, difficult):
    choices = {}
    for line in listing.splitlines():
        if not line.strip() or line.strip() == "Fetching available models...":
            continue
        slug, label = line.split("\t")
        if not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9_.-]*", slug) or slug in choices:
            raise ValueError("ambiguous model")
        choices[slug] = label.lower()
    ranked = []
    for slug, label in choices.items():
        if not label.startswith(family + " ") or "orchestrator" in label:
            continue
        xhigh = label.endswith(" (xhigh)")
        high = label.endswith(" (high)")
        if not (high or xhigh):
            continue
        if difficult and family == "gemini" and not xhigh:
            continue
        model = label.split()[1]
        if family == "gemini":
            preferred = model in ("neon", "helium")
        else:
            preferred = difficult and model == "opus"
        # Sort by effort, then model preference, then stable live identifier.
        ranked.append((xhigh != difficult, not preferred, slug))
    return min(ranked)[2] if ranked else None


def metadata(*args):
    # No repo, prompt, model invocation or interactive fallback.
    with tempfile.TemporaryDirectory() as work:
        return subprocess.run(["agy", *args], cwd=work, stdin=subprocess.DEVNULL,
                              stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                              timeout=10, check=True, text=True).stdout


def fits(used, estimate):
    # Conservative upper bound in percentage points for each window.
    return (number(estimate) > 0 and used["5h"] < 90 and used["weekly"] < 95
            and used["5h"] + estimate < 100 and used["weekly"] + estimate < 95)


def advise(snapshot, native, verify, external, difficult=False, claude=False):
    result = dict(native="hold", external="incomplete", candidate=None)
    try:
        used = codex_usage(snapshot, time.time())
        if not fits(used, verify):
            return result
        if fits(used, native) and native >= verify:
            result["native"] = "fresh tv-reviewer (inherit)"
    except BAD_DATA:
        return result

    try:
        if not number(external):
            return result
        family = "claude" if claude else "gemini"
        listing = metadata("models")
        response = json.loads(metadata("usage", "--json"), object_pairs_hook=unique)
        now = time.time()
        if fits(agy_usage(response, family, now), external):
            result["candidate"] = candidate(listing, family, difficult)
    except (OSError, subprocess.SubprocessError, *BAD_DATA):
        pass  # Metadata failures never stand in for a review.
    try:
        codex_usage(snapshot, time.time())  # A reset may have crossed discovery.
    except BAD_DATA:
        result.update(native="hold", candidate=None)
    return result


def valid_report(raw, revisions):
    """Offline schema check only. A well-formed reply grants no authority."""
    try:
        if len(raw) > 8192:
            return False
        data = json.loads(raw, object_pairs_hook=unique)
        if (set(data) != {"status", "revisions", "findings", "risks"}
                or data["status"] != "complete" or data["revisions"] != revisions
                or set(revisions) != {"base", "ancestor", "head"}
                or not all(re.fullmatch("[a-f0-9]{40}", sha) for sha in revisions.values())
                or not isinstance(data["risks"], str) or not data["risks"].strip()
                or not isinstance(data["findings"], list)):
            return False
        for finding in data["findings"]:
            if (set(finding) != {"severity", "file", "line", "trigger", "expected",
                                 "observed", "evidence", "test"}
                    or finding["severity"] not in ("high", "medium", "low")
                    or type(finding["line"]) is not int or finding["line"] <= 0
                    or not all(isinstance(v, str) and v.strip()
                               for k, v in finding.items() if k != "line")):
                return False
        return True
    except BAD_DATA:
        return False


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    for option in ("native", "verify", "external"):
        parser.add_argument("--" + option, type=float, required=True)
    parser.add_argument("--difficult", action="store_true")
    parser.add_argument("--claude-requested", action="store_true")
    options = parser.parse_args()
    try:
        usage = json.load(sys.stdin, object_pairs_hook=unique)
        print(json.dumps(advise(usage, options.native, options.verify, options.external,
                                options.difficult, options.claude_requested)))
    except (KeyboardInterrupt, *BAD_DATA):
        sys.exit("Hold dispatch. Review incomplete.")
