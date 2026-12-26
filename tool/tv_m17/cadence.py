#!/usr/bin/env python3
"""Frame cadence of the video layer, from `dumpsys SurfaceFlinger --latency`.
stdin: the dump. Prints how many intervals ran long against 1.5x the median
(25.0 ms at 60 fps, 50.0 ms at 30 fps)."""
import statistics as st
import sys
rows = [l.split() for l in sys.stdin if len(l.split()) == 3]
t = [int(r[2]) for r in rows if int(r[2]) not in (0, 9223372036854775807)]
d = [(b - a) / 1e6 for a, b in zip(t, t[1:]) if b > a]
if len(d) < 20:
    print(f"cadence: only {len(d)} intervals")
    sys.exit()
med = st.median(d)
limit = 1.5 * med
late = sum(1 for x in d if x > limit)
print(f"cadence: {len(d)} intervals, median {med:.1f} ms, over {limit:.1f} ms {late} ({100 * late / len(d):.1f}%), worst {max(d):.0f} ms, fps {1000 * len(d) / sum(d):.1f}")
