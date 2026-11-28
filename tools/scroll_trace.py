# /// script
# dependencies = ["numpy"]
# ///
"""How far the page moved between consecutive frames of a screen recording of KOReader.

    uv run scroll_trace.py <video> <out.csv> [crop=w:h:x:y] [fps=60]

The video is resampled to a constant rate (a frame where nothing changed counts as a still frame), cropped to the
text column, and each frame is matched against the previous one over vertical shifts of up to 120 rows. The match
uses the whole 2D image: the average of each row alone mistakes one line of text for the next. Writes one row per
frame (time, shift, matching error) and prints the stretches where the page moved and where it stood still.
Shifts are in rows of the half-height crop, so 1 = 2 pixels of the video; the sign gives the direction.
"""
import subprocess
import sys

import numpy as np

video, out = sys.argv[1], sys.argv[2]
crop = sys.argv[3] if len(sys.argv) > 3 else "1200:1040:250:0"  # text column of a 1920x1080 scrcpy recording
fps = float(sys.argv[4]) if len(sys.argv) > 4 else 60.0
W, H = 480, int(crop.split(":")[1]) // 2
MAX_SHIFT = 120
cmd = ["ffmpeg", "-v", "error", "-i", video, "-vf", f"fps={fps},crop={crop},scale={W}:{H},format=gray",
       "-f", "rawvideo", "-"]
p = subprocess.Popen(cmd, stdout=subprocess.PIPE)
prev, rows, i = None, [], 0
print(f"reading {video} at {fps:g} frames per second", file=sys.stderr, flush=True)
while True:
    buf = p.stdout.read(W * H)
    if len(buf) < W * H:
        break
    frame = np.frombuffer(buf, np.uint8).reshape(H, W).astype(np.float32)
    cur = frame.reshape(H, W // 4, 4).mean(axis=2)  # columns averaged in groups of 4: faster, still 2D
    cur -= cur.mean()
    shift, err = 0, 0.0
    if prev is not None:
        err, shift = min(
            (float(np.mean((prev[max(0, s):H + min(0, s)] - cur[max(0, -s):H - max(0, s)]) ** 2)), s)
            for s in range(-MAX_SHIFT, MAX_SHIFT + 1))  # cur[y] = prev[y + s]
    rows.append((i, i / fps, shift, err))
    prev, i = cur, i + 1
    if i % 300 == 0:
        print(f"{i} frames", file=sys.stderr, flush=True)
p.wait()
with open(out, "w") as fh:
    fh.write("frame,t,shift,err\n")
    fh.writelines(f"{n},{t:.3f},{s},{e:.2f}\n" for n, t, s, e in rows)

runs = []  # [moving, start, end, distance, frames]
for _, t, s, _ in rows[1:]:
    moving = s != 0
    if runs and runs[-1][0] == moving:
        runs[-1][2] = t
        runs[-1][3] += s
        runs[-1][4] += 1
    else:
        runs.append([moving, t, t, s, 1])
for moving, t0, t1, d, n in runs:
    if moving:
        print(f"moved  {t0:6.2f}-{t1:6.2f} s  {n:4d} frames  {d:+5d}")
    elif n * 1000 / fps >= 100:  # shorter gaps are the rate of the recording or of the touch events, not a stall
        print(f"still  {t0:6.2f}-{t1:6.2f} s  {n:4d} frames  ({n * 1000 / fps:.0f} ms)")
