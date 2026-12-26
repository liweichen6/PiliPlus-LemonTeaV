#!/usr/bin/env python3
"""Summarise the [m13] lines of each run named on the command line.

Usage: M12_RUNS=... ./tool/tv_m13/steps.py RUN_NAME...

All times in ms. `work` is the app's own share of a step: decide + build +
raster. `total` runs from Android's key event to the end of raster for the frame
that shows the ring. `input`, `ring` and `wait` are medians, and `no move` counts
keys that moved no ring, such as at the edge of a list. The frame columns are
over the whole run, and `engine` is the focus engine's work on every frame.

A second table has the engine's work alone, also for a run without a step, such
as fullscreen with no key pressed: over the frames (the median window's p50 and
p90, and the longest), and over the 0.5 s after each Select press, where `sum`
is all of it and `longest` the longest piece (M27.12). A pass after a Select
runs once the frame is built, so the frame's build time doesn't have it.
"""
import os
import re
import statistics as st
import sys

RUNS = os.environ["M12_RUNS"]
FRAME_BUDGET_MS = 16.667
RUN_DIR_RE = re.compile(r"^[0-9]{8}-[0-9]{6}-(.+)$")
STEP = re.compile(
    r"\[m13\] step key=\w+ rep=(\d) moved=1 handled=\d input=(-?\d+) decide=(\d+) "
    r"ring=(\d+) wait=(\d+) build=(\d+) raster=(\d+) total=(-?\d+)"
)
NO_MOVE = re.compile(r"\[m13\] step key=\w+ rep=\d moved=0")
WINDOW = re.compile(
    r"\[m13\] frames=(\d+) over16ms=(\d+) build p50=(\d+) p90=\d+ p99=\d+ max=\d+ "
    r"raster p50=(\d+) p90=\d+ p99=\d+ max=\d+ total p50=\d+ p90=\d+ p99=\d+ max=\d+"
    r"(?: engine p50=(\d+) p90=(\d+) p99=\d+ max=(\d+))?"
)
SELECT = re.compile(
    r"\[m13\] select frames=(\d+) passes=(\d+) engine=(\d+) max=(\d+)"
)


def pct(values, p):
    ordered = sorted(values)
    return ordered[round((len(ordered) - 1) * p)]


print(f"{'run':<20}{'steps':>6}{'no move':>8}{'work p50':>9}{'p90':>7}{'p99':>7}"
      f"{'total p50':>10}{'p90':>7}{'p99':>7}{'max':>7}{'input':>7}{'decide':>7}"
      f"{'ring':>6}{'wait':>6}{'over1f':>8}{'over16':>8}{'engine':>7}{'p90':>6}")
engine_rows = []
for name in sys.argv[1:]:
    paths = sorted(
        os.path.join(RUNS, entry)
        for entry in os.listdir(RUNS)
        if (m := RUN_DIR_RE.match(entry))
        and m.group(1) == name
        and os.path.isdir(os.path.join(RUNS, entry))
    )
    if not paths:
        print(name, "no run")
        continue
    steps, windows, selects, no_move = [], [], [], 0
    with open(f"{paths[-1]}/logcat.txt", errors="replace") as f:
        for line in f:
            if m := STEP.search(line):
                steps.append([int(x) / 1000 for x in m.groups()[1:]])
            elif NO_MOVE.search(line):
                no_move += 1
            elif m := WINDOW.search(line):
                windows.append(m.groups())
            elif m := SELECT.search(line):
                selects.append([int(x) / 1000 for x in m.groups()[2:]])
    engine = [w for w in windows if w[4] is not None]
    engine_rows.append((name, engine, selects))
    if not steps:
        print(name, "no step lines")
        continue
    work = [s[1] + s[4] + s[5] for s in steps]
    total = [s[6] for s in steps]
    med = lambda i: st.median(s[i] for s in steps)
    frames = sum(int(w[0]) for w in windows)
    over = sum(int(w[1]) for w in windows)
    print(f"{name:<20}{len(steps):>6}{no_move:>8}"
          f"{st.median(work):>9.1f}{pct(work, .9):>7.1f}{pct(work, .99):>7.1f}"
          f"{st.median(total):>10.1f}{pct(total, .9):>7.1f}{pct(total, .99):>7.1f}{max(total):>7.1f}"
          f"{med(0):>7.1f}{med(1):>7.1f}{med(2):>6.1f}{med(3):>6.1f}"
          f"{100 * sum(w > FRAME_BUDGET_MS for w in work) / len(work):>7.1f}%"
          f"{100 * over / frames if frames else 0:>7.1f}%"
          f"{st.median(int(w[4]) for w in engine) / 1000 if engine else 0:>7.2f}"
          f"{max(int(w[5]) for w in engine) / 1000 if engine else 0:>6.1f}")

print(f"\n{'run':<20}{'windows':>8}{'engine p50':>11}{'p90':>7}{'max':>7}"
      f"{'selects':>9}{'sum p50':>9}{'p90':>7}{'longest p50':>13}{'p90':>7}{'max':>7}")
for name, engine, selects in engine_rows:
    row = f"{name:<20}{len(engine):>8}"
    if engine:
        row += (f"{st.median(int(w[4]) for w in engine) / 1000:>11.3f}"
                f"{st.median(int(w[5]) for w in engine) / 1000:>7.3f}"
                f"{max(int(w[6]) for w in engine) / 1000:>7.2f}")
    else:
        row += f"{'-':>11}{'-':>7}{'-':>7}"
    row += f"{len(selects):>9}"
    if selects:
        total = [s[0] for s in selects]
        longest = [s[1] for s in selects]
        row += (f"{st.median(total):>9.2f}{pct(total, .9):>7.2f}"
                f"{st.median(longest):>13.2f}{pct(longest, .9):>7.2f}{max(longest):>7.2f}")
    print(row)
