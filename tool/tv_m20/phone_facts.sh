#!/usr/bin/env bash
# ==============================================================================
# PiliPlus-LemonTeaV: A Phone's Facts for M20 (Task M20.1)
# ==============================================================================
# Reads, over adb, what M20 needs to know about a phone or tablet: the model,
# the SoC, the Android version, ABIs and heap, the screen, the display's HDR
# types and HDR/SDR ratio, Dolby Vision hints, and every decoder
# (tool/tv_codecs.sh all).
#
#   mkdir -p .scratch/m20
#   ANDROID_SERIAL=<phone> ./tool/tv_m20/phone_facts.sh > .scratch/m20/phone_facts.txt
#
# Reads only. tv_codecs.sh pushes a small dex to /data/local/tmp and removes
# it. The serial isn't printed; keep it and the address out of the repository.
# ==============================================================================
set -uo pipefail
: "${ANDROID_SERIAL:?set ANDROID_SERIAL}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

section() { printf '\n== %s\n' "$1"; }
prop() { printf '%-34s %s\n' "$1" "$(adb shell getprop "$1" | tr -d '\r')"; }

section "Device"
for p in ro.product.manufacturer ro.product.model ro.product.device \
  ro.soc.manufacturer ro.soc.model ro.hardware ro.board.platform \
  ro.build.version.release ro.build.version.sdk ro.product.cpu.abilist \
  dalvik.vm.heapgrowthlimit dalvik.vm.heapsize; do
  prop "${p}"
done

section "Screen"
adb shell wm size | tr -d '\r'
adb shell wm density | tr -d '\r'

section "Display: HDR types (1 Dolby Vision, 2 HDR10, 3 HLG, 4 HDR10+), luminance, HDR/SDR ratio, refresh rates"
adb shell dumpsys display | tr -d '\r' | grep -oE \
  '(mSupportedHdrTypes|supportedHdrTypes|mHdrTypes)=\[[^]]*\]|mMaxLuminance=[0-9.]+|mMaxAverageLuminance=[0-9.]+|mMinLuminance=[0-9.]+|[Hh]drSdrRatio[=:] ?[0-9.NaInfty]+|isHdrSdrRatioAvailable[=:] ?[a-z]+|supportedColorModes=\[[^]]*\]|fps=[0-9.]+' \
  | sort | uniq -c

section "SurfaceFlinger: wide colour and HDR"
adb shell dumpsys SurfaceFlinger | tr -d '\r' | grep -iE 'hdr|wide.?colou?r|color ?mode|dataspace' | head -40

section "Dolby Vision properties"
adb shell getprop | tr -d '\r' | grep -iE 'dolby|dovi' | head -20

section "Decoders (tool/tv_codecs.sh all)"
"${SCRIPT_DIR}/../tv_codecs.sh" all
