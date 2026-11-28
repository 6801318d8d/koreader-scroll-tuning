#!/usr/bin/env bash
# Measure KOReader scrolling on an Android device: drag the open book by 900 px over DUR ms with `input swipe`, read
# the frames SurfaceFlinger presented for KOReader's layer, then drag back by the same distance to restore the
# position. Prints, per run: frames, span of the frames (ms), frames per second over the span, median interval (ms).
# usage: measure_scroll.sh <label> [runs=2] [dur_ms=3000]
#   (ANDROID_SERIAL picks the device if several; the drag coordinates are for a 2944x1840 screen in landscape)
set -u
label=$1; runs=${2:-2}; dur=${3:-3000}
adbs() { MSYS_NO_PATHCONV=1 timeout 30 adb ${ANDROID_SERIAL:+-s "$ANDROID_SERIAL"} shell "$@"; }
# the buffer layer is the one named exactly "<package>/<activity>#<id>" (a new id after each relaunch)
layer=$(adbs "dumpsys SurfaceFlinger --list" | tr -d '\r' | grep -oE '^(RequestedLayerState\{)?org\.koreader\.launcher\.fdroid/org\.koreader\.launcher\.MainActivity#[0-9]+' | sed 's/^RequestedLayerState{//' | tail -1)
echo "layer: $layer"
[ -n "$layer" ] || { echo "KOReader layer not found"; exit 1; }
for r in $(seq 1 "$runs"); do
  out=$(adbs "dumpsys SurfaceFlinger --latency-clear '$layer'; input swipe 1472 1450 1472 550 $dur; dumpsys SurfaceFlinger --latency '$layer'" | tr -d '\r')
  echo "$out" | awk -v label="$label" -v run="$r" '
    NR>1 && $2>0 && $2<9e18 { t[n++]=$2 }
    END {
      if (n < 2) { printf "%s run %d: fewer than 2 frames\n", label, run; exit }
      for (i=1;i<n;i++) d[i-1]=(t[i]-t[i-1])/1e6
      m=n-1; for (i=0;i<m;i++) for (j=i+1;j<m;j++) if (d[j]<d[i]) {x=d[i]; d[i]=d[j]; d[j]=x}
      span=(t[n-1]-t[0])/1e6
      printf "%s run %d: frames=%d span_ms=%.0f fps=%.1f median_interval_ms=%.1f\n", label, run, n, span, (n-1)*1000/span, d[int(m/2)]
    }'
  sleep 1.5
  adbs "input swipe 1472 550 1472 1450 $dur"
  sleep 2
done
