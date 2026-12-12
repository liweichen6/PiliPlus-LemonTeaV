#!/usr/bin/env python3
"""Summarise M18.2's download benchmark from a logcat (tool/tv_m18/bench.patch).

Usage: ./tool/tv_m18/bench.py LOGCAT...

For each mode and connection count: the runs, the median Mbit/s, the median
CPU seconds per MB with the idle baseline taken off (cpuPerMB), the median
share of the main thread and of the benchmark's JVM threads, and failures.
`dart` is Dart's HttpClient on the main isolate, `jvm` the JVM's
HttpURLConnection on its own threads, `proxy` the Dart ripper read over
loopback, and `kproxy` the Kotlin ripper (M18.5) read the same way.
"""
import re
import statistics as st
import sys
from collections import defaultdict

RUN = re.compile(
    r"\[m18bench\] run mode=(\w+) conns=(\d+) bytes=(\d+) failures=(\d+) "
    r"secs=([\d.]+) mbps=([\d.]+) cpu=([-\d.]+) cpuNet=([-\d.]+) "
    r"main=([-\d.]+) jvm=([-\d.]+) cpuPerMB=([-\d.]+) top=(\S*)"
)
runs = defaultdict(list)
for path in sys.argv[1:]:
    with open(path, errors="replace") as f:
        for line in f:
            if "[m18bench]" not in line:
                continue
            if m := RUN.search(line):
                g = m.groups()
                runs[(g[0], int(g[1]))].append(
                    dict(mb=int(g[2]) / 2**20, fail=int(g[3]), secs=float(g[4]),
                         mbps=float(g[5]), net=float(g[7]), main=float(g[8]),
                         jvm=float(g[9]), top=g[11]))
            elif " run " not in line:
                print(line.split("[m18bench] ", 1)[1].rstrip())

print(f"{'mode':<7}{'conns':>6}{'runs':>6}{'MB':>7}{'Mbit/s':>8}{'cpu/MB':>8}"
      f"{'cores':>7}{'main/s':>8}{'jvm/s':>7}{'fail':>6}")
for (mode, conns), rs in sorted(runs.items()):
    med = lambda k: st.median(r[k] for r in rs)
    per_mb = st.median(r["net"] / r["mb"] for r in rs if r["mb"] > 0) if any(r["mb"] > 0 for r in rs) else 0
    cores = st.median(r["net"] / r["secs"] for r in rs)
    print(f"{mode:<7}{conns:>6}{len(rs):>6}{med('mb'):>7.1f}{med('mbps'):>8.1f}"
          f"{per_mb:>8.3f}{cores:>7.2f}{st.median(r['main'] / r['secs'] for r in rs):>8.2f}"
          f"{st.median(r['jvm'] / r['secs'] for r in rs):>7.2f}{sum(r['fail'] for r in rs):>6}")
    for r in rs:
        print(f"    top: {r['top']}")
