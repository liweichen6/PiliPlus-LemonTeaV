#!/usr/bin/env bash
# ==============================================================================
# PiliPlus-LemonTeaV: Every Upstream File the Fork Changed Is Analyzed
# ==============================================================================
# The architecture review's S9 (docs/tv/TV_PHONE_REVIEW.md, M20.8). The fork
# keeps its hooks in upstream's Dart files small, and CI analyzes each file
# that has one. A file changed without joining the list went unchecked: in
# 2026-12 seven did. This fails when a Dart file under lib/ differs from the
# merge base with upstream but isn't on the analyze list in tv-checks.yml,
# either by name or under a listed folder (lib/tv, the thread ripper).
#
# Usage: tool/tv_upstream_hooks.sh [workflow file]
# Needs the repository's history (actions/checkout with fetch-depth: 0) and
# network access to upstream. TV_UPSTREAM_URL overrides upstream's URL.
# ==============================================================================

set -euo pipefail

workflow="${1:-.github/workflows/tv-checks.yml}"
upstream="${TV_UPSTREAM_URL:-https://github.com/bggRGjQaUbCoE/PiliPlus.git}"

git fetch --quiet --no-tags "${upstream}" main
if ! base="$(git merge-base HEAD FETCH_HEAD)"; then
  echo "tv_upstream_hooks: no merge base with upstream; a shallow clone needs fetch-depth: 0" >&2
  exit 1
fi

# The paths on the analyze step's command, one per line.
listed="$(awk '
  /flutter analyze --no-pub/ { on = 1; next }
  on && /^[[:space:]]*$/ { exit }
  on {
    gsub(/[[:space:]\\]/, "")
    if ($0 != "") print
  }
' "${workflow}")"

if [ -z "${listed}" ]; then
  echo "tv_upstream_hooks: no analyze list found in ${workflow}" >&2
  exit 1
fi

missing=0
while IFS= read -r file; do
  [ -n "${file}" ] || continue
  covered=0
  while IFS= read -r path; do
    if [ "${file}" = "${path}" ] || [ "${file#"${path}"/}" != "${file}" ]; then
      covered=1
      break
    fi
  done <<< "${listed}"
  if [ "${covered}" -eq 0 ]; then
    echo "Changed from upstream (${base:0:9}) but not analyzed: ${file}"
    missing=1
  fi
done < <(git diff --name-only --diff-filter=d "${base}" HEAD -- 'lib/*.dart' 'lib/**/*.dart')

if [ "${missing}" -ne 0 ]; then
  echo "Add each file above to the analyze step in ${workflow}." >&2
  exit 1
fi
echo "Every upstream Dart file changed since ${base:0:9} is analyzed."
