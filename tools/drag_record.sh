#!/usr/bin/env bash
# A steady straight drag injected with `input swipe` while the device records its own screen; pulls the recording,
# then drags back by the same distance. Analyse the recording with scroll_trace.py.
# usage: drag_record.sh <out.mp4> <x1> <y1> <x2> <y2> <ms>   (ANDROID_SERIAL picks the device if several)
set -u
out=$1; x1=$2; y1=$3; x2=$4; y2=$5; ms=$6
adbs() { MSYS_NO_PATHCONV=1 timeout 40 adb ${ANDROID_SERIAL:+-s "$ANDROID_SERIAL"} shell "$@"; }
secs=$(( ms / 1000 + 3 ))
adbs "rm -f /sdcard/drag_rec.mp4; (screenrecord --size 1472x920 --bit-rate 20000000 --time-limit $secs /sdcard/drag_rec.mp4 &); sleep 1; input swipe $x1 $y1 $x2 $y2 $ms; sleep 2"
sleep $(( secs - ms / 1000 - 1 ))
MSYS_NO_PATHCONV=1 timeout 60 adb ${ANDROID_SERIAL:+-s "$ANDROID_SERIAL"} pull /sdcard/drag_rec.mp4 "$out" >/dev/null && echo "pulled $out"
sleep 1
adbs "input swipe $x2 $y2 $x1 $y1 $ms"
