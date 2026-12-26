#!/usr/bin/env bash
# ==============================================================================
# PiliPlus-LemonTeaV: Is the TV's Media Service Healthy? (M17 Soak)
# ==============================================================================
# M16 once left the media service stuck: `dumpsys media.player` timed out, and
# every new process hung on the codec list until the TV was restarted.
#
#   ./tool/tv_m17/health.sh quick   one line: media.player's answer time and
#                                   early hang signs from logcat
#   ./tool/tv_m17/health.sh         for the soak: that, the uptime and boot
#                                   reason, and the dev app's last exits and
#                                   why (crash, ANR, low memory, force stop)
#   --log-file <path>               check a saved logcat offline (no adb or
#                                   ANDROID_SERIAL needed; or set HEALTH_LOG_FILE)
#
# Reads only. Live mode needs ANDROID_SERIAL.
# ==============================================================================
set -uo pipefail
PKG="${PKG:-com.lemontea.piliplus.tv.dev}"
QUICK=0
LOG_FILE="${HEALTH_LOG_FILE:-}"
while [[ $# -gt 0 ]]; do
  case "$1" in
    quick)
      QUICK=1
      shift
      ;;
    --log-file)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "Error: --log-file requires a path" >&2
        exit 2
      fi
      LOG_FILE="$2"
      shift 2
      ;;
    --log-file=*)
      LOG_FILE="${1#*=}"
      if [[ -z "${LOG_FILE}" ]]; then
        echo "Error: --log-file requires a path" >&2
        exit 2
      fi
      shift
      ;;
    *)
      echo "Usage: $0 [quick] [--log-file <path>]" >&2
      exit 2
      ;;
  esac
done

check_early_hang_signs() {
  local launcher_pids="$1"
  local app_pids="$2"
  local file_path="$3"
  python3 -I - "${launcher_pids}" "${app_pids}" "${file_path}" <<'PY'
import datetime
import re
import sys

launcher_pids = set(sys.argv[1].split())
app_pids = set(sys.argv[2].split())
log_path = sys.argv[3]

TS_PID_RE = re.compile(
    r"^(\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{3})\s+(\d+)\s+(\d+)\s"
)
LAUNCHER_PKG_RE = re.compile(
    r"(?:com\.google\.android\.apps\.tv\.launcherx|com\.google\.android\.tvlauncher)"
)
START_PROC_LAUNCHER_RE = re.compile(
    r"Start proc (\d+):(?:com\.google\.android\.apps\.tv\.launcherx|com\.google\.android\.tvlauncher)(?:[:/\s]|$)"
)

def parse_ts(ts_str, year_ref):
    dt = datetime.datetime.strptime(f"{year_ref[0]}-{ts_str}", "%Y-%m-%d %H:%M:%S.%f")
    t = dt.timestamp()
    if year_ref[1] is not None and year_ref[1] - t > 300 * 86400:
        year_ref[0] += 1
        dt = datetime.datetime.strptime(f"{year_ref[0]}-{ts_str}", "%Y-%m-%d %H:%M:%S.%f")
        t = dt.timestamp()
    year_ref[1] = t
    return t

reclaim_events = []
dequeue_spans = {}
max_dequeue_span = 0.0
max_dequeue_count = 0
max_dequeue_key = None
year_ref = [2026, None]

with open(log_path, "r", errors="replace") as fh:
    for raw in fh:
        line = raw.rstrip("\r\n")
        if "launcherx" in line or "tvlauncher" in line:
            sp = START_PROC_LAUNCHER_RE.search(line)
            if sp:
                launcher_pids.add(sp.group(1))
            elif "SurfaceView[" in line and LAUNCHER_PKG_RE.search(line):
                m = TS_PID_RE.match(line)
                if m:
                    launcher_pids.add(m.group(2))
        if "MediaCodec::reclaim(" in line and "keep callback message for reclaim" not in line:
            m = TS_PID_RE.match(line)
            if m:
                reclaim_events.append((m.group(2), m.group(1), line))
            elif LAUNCHER_PKG_RE.search(line):
                reclaim_events.append(("", "", line))
        if "cannot dequeue buffer -19" in line:
            m = TS_PID_RE.match(line)
            if not m:
                continue
            t = parse_ts(m.group(1), year_ref)
            key = (m.group(2), m.group(3))
            cur = dequeue_spans.get(key)
            if cur is None or t - cur[1] > 5.0:
                dequeue_spans[key] = [t, t, 1]
            else:
                cur[1] = t
                cur[2] += 1
                span = cur[1] - cur[0]
                if span > max_dequeue_span:
                    max_dequeue_span = span
                    max_dequeue_count = cur[2]
                    max_dequeue_key = key

reasons = []
launcher_reclaims = [
    ev for ev in reclaim_events
    if (ev[0] not in app_pids) and (
        ev[0] in launcher_pids or LAUNCHER_PKG_RE.search(ev[2]) is not None
    )
]
if launcher_reclaims:
    first_pid, first_ts, _ = launcher_reclaims[0]
    where = f"pid {first_pid}" if first_pid else "launcher"
    at = f" at {first_ts}" if first_ts else ""
    reasons.append(f"launcher MediaCodec::reclaim x{len(launcher_reclaims)} ({where}{at})")

if max_dequeue_span > 5.0:
    who = f" (pid {max_dequeue_key[0]}/{max_dequeue_key[1]})" if max_dequeue_key else ""
    reasons.append(
        f"cannot dequeue buffer -19 for {max_dequeue_span:.1f} s "
        f"({max_dequeue_count} lines{who})"
    )

if reasons:
    print("; ".join(reasons))
    sys.exit(1)
sys.exit(0)
PY
}

if [[ -n "${LOG_FILE}" ]]; then
  if [[ ! -r "${LOG_FILE}" ]]; then
    echo "Error: cannot read log file: ${LOG_FILE}" >&2
    exit 2
  fi
  warn="$(check_early_hang_signs "" "" "${LOG_FILE}")"
  warn_rc=$?
  if [[ "${warn_rc}" -ne 0 ]]; then
    echo "media.player: WARN (early hang sign): ${warn}"
    exit 1
  fi
  echo "media.player: ok (log check)"
  exit 0
fi

: "${ANDROID_SERIAL:?set ANDROID_SERIAL}"

t0=$(perl -MTime::HiRes=time -e 'print time')
out="$(timeout 15 adb shell 'dumpsys -t 6 media.player 2>&1' 2>&1)"
adb_rc=$?
t1=$(perl -MTime::HiRes=time -e 'print time')
secs="$(perl -e "printf '%.2f', ${t1} - ${t0}")"
timeouts="$(printf '%s\n' "${out}" | tr -d '\r' | grep -c 'TIMEOUT' || true)"
if [[ "${timeouts}" -gt 0 ]]; then
  echo "media.player: HANG (timed out, ${secs} s); the TV needs a restart"
  rc=1
elif [[ "${adb_rc}" -ne 0 || ! "${out}" =~ [^[:space:]] ]]; then
  echo "media.player: no answer over adb after ${secs} s (asleep, shut down, or adb dropped)"
  rc=1
else
  tmp_log="$(mktemp "${TMPDIR:-/tmp}/tv_health_log.XXXXXX")" || tmp_log=""
  if [[ -n "${tmp_log}" ]]; then
    trap 'rm -f "${tmp_log:-}"' EXIT
    timeout 15 adb shell 'logcat -d -v threadtime 2>&1' > "${tmp_log}" 2>&1
    log_rc=$?
  else
    log_rc=1
  fi
  if [[ "${log_rc}" -eq 0 && -s "${tmp_log}" ]]; then
    launcher_pids="$(timeout 5 adb shell 'pidof com.google.android.apps.tv.launcherx com.google.android.tvlauncher 2>/dev/null || true' 2>/dev/null | tr -d '\r')"
    app_pids="$(timeout 5 adb shell "pidof ${PKG} 2>/dev/null || true" 2>/dev/null | tr -d '\r')"
    warn="$(check_early_hang_signs "${launcher_pids}" "${app_pids}" "${tmp_log}")"
    warn_rc=$?
    if [[ "${warn_rc}" -ne 0 ]]; then
      echo "media.player: WARN (dumpsys ok, ${secs} s): ${warn}"
      rc=1
    else
      echo "media.player: ok, ${secs} s"
      rc=0
    fi
  else
    echo "media.player: ok, ${secs} s"
    rc=0
  fi
fi
[[ "${QUICK}" -eq 1 ]] && exit "${rc}"

up="$(adb shell 'read up rest < /proc/uptime; echo ${up%.*}' 2>/dev/null | tr -d '\r')"
[[ -n "${up}" ]] && echo "uptime: $((up / 86400))d $((up % 86400 / 3600))h $((up % 3600 / 60))m, boot reason $(adb shell getprop sys.boot.reason | tr -d '\r')"
echo "dev app: pid $(adb shell pidof "${PKG}" 2>/dev/null | tr -d '\r' || true), $(adb shell dumpsys package "${PKG}" 2>/dev/null | grep -m 1 -oE 'versionName=[^ ]+' | tr -d '\r')"
# This TV keeps no dropbox entries, so read the app's exit history instead:
# CRASH, CRASH_NATIVE, ANR and LOW_MEMORY are what the soak looks for;
# SIGNALED (status 9) with importance 400 is the system reclaiming a cached app.
adb shell dumpsys activity exit-info "${PKG}" 2>/dev/null | tr -d '\r' \
  | awk '/timestamp=/ { t = $1 " " $2; sub(/timestamp=/, "", t) }
         / reason=/ { r = $0; sub(/.* reason=/, "", r); sub(/ subreason=[0-9]+/, "", r); sub(/ status=.*/, "", r) }
         /importance=/ { i = $1; sub(/importance=/, "", i); print "exit: " t " " r " importance=" i }' \
  | head -n "${EXITS:-10}"
exit "${rc}"
