#!/usr/bin/env bash
# One touch that drags down and then back up past its starting height, with the slight sideways drift of a real
# finger, injected with `input motionevent` (about 40 ms per event) while the tablet records its screen. A second,
# straight touch then drags the page back to where it was, pausing before the lift so no inertial scroll starts.
# usage: back_and_forth.sh <out.mp4> [x0=1400] [y0=900] [reach=400] [drift=60]
set -u
out=$1; x0=${2:-1400}; y0=${3:-900}; reach=${4:-400}; drift=${5:-60}
adbs() { MSYS_NO_PATHCONV=1 timeout 60 adb ${ANDROID_SERIAL:+-s "$ANDROID_SERIAL"} shell "$@"; }
step=20
n1=$(( reach / step )); n2=$(( 2 * reach / step ))
cmds="input motionevent DOWN $x0 $y0;"
for i in $(seq 1 "$n1"); do  # out, drifting sideways
  cmds+="input motionevent MOVE $(( x0 + drift * i / n1 )) $(( y0 + step * i ));"
done
for i in $(seq 1 "$n2"); do  # back past the starting height, as far on the other side
  cmds+="input motionevent MOVE $(( x0 + drift )) $(( y0 + reach - step * i ));"
done
x1=$(( x0 + drift )); y1=$(( y0 - reach ))
cmds+="sleep 0.4; input motionevent UP $x1 $y1;"
secs=$(( (n1 + n2) * 45 / 1000 + 4 ))
adbs "rm -f /sdcard/drag_rec.mp4; (screenrecord --size 1472x920 --bit-rate 20000000 --time-limit $secs /sdcard/drag_rec.mp4 &); sleep 1; $cmds sleep $(( secs - (n1 + n2) * 45 / 1000 - 1 ))"
sleep 2
MSYS_NO_PATHCONV=1 timeout 60 adb ${ANDROID_SERIAL:+-s "$ANDROID_SERIAL"} pull /sdcard/drag_rec.mp4 "$out" >/dev/null && echo "pulled $out"
# restore: one straight touch back by the net distance, still for 0.4 s before the lift
back="input motionevent DOWN $x1 $y1;"
for i in $(seq 1 "$(( reach / step ))"); do back+="input motionevent MOVE $x1 $(( y1 + step * i ));"; done
adbs "$back sleep 0.4; input motionevent UP $x1 $y0"
