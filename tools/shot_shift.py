# /// script
# dependencies = ["numpy", "pillow"]
# ///
"""Vertical offset between two screenshots of the reader, to check that a test left the page where it was.

    adb exec-out screencap -p > a.png   (before)   ...   adb exec-out screencap -p > b.png   (after)
    uv run shot_shift.py a.png b.png

Matches the middle of the screen (the status bar and the footer left out) over shifts of up to 600 pixels;
"shift 0 px, mse 0.0" means the page did not move.
"""
import sys

import numpy as np
from PIL import Image


def middle(path):
    img = np.asarray(Image.open(path).convert("L"), np.float32)
    h, w = img.shape
    return img[h // 20:h - h // 10, w // 8:w - w // 8]


a, b = middle(sys.argv[1]), middle(sys.argv[2])
err, shift = min((float(np.mean((a[max(0, s):len(a) + min(0, s)] - b[max(0, -s):len(b) - max(0, s)]) ** 2)), s)
                 for s in range(-600, 601))
print(f"shift {shift} px, mse {err:.1f}")
