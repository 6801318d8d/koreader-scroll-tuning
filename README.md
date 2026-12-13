# Scroll tuning: a KOReader plugin for smoother continuous scrolling

In continuous mode (View mode → continuous), KOReader on Android phones and tablets can feel sluggish: the page starts
to move late, follows the finger or pen in jerks, and sometimes freezes in the middle of a drag. Four things add up:

1. **Scroll activation delay.** While the menus can be opened with a swipe (Taps and gestures → Activate menu, the
   default "swipe and tap") or multiswipes are on, KOReader waits 500 ms before a drag scrolls, then jumps by the
   distance covered meanwhile. This one is a setting: Settings (gear) → Taps and gestures → Scrolling → Activation
   delay → 0 ms. Side effect: a swipe that opens a menu moves the page for a moment before it snaps back.
2. **Pan threshold.** A touch becomes a drag only after it has moved `scaleByDPI(35)`: about 7 mm on a 270 ppi tablet.
3. **Redraw cap.** Scrolling redraws at most 30 times per second on every non-eInk device, and the cap is checked only
   when a move event arrives, so the real rate is lower: about 23 frames per second on a 120 Hz tablet.
4. **Freeze when the finger comes back.** KOReader takes a drag's direction from the point where the touch started,
   and scrolls only while that direction is "north" or "south". Drag down and then back up without lifting the
   finger: near the starting height the small sideways movement every finger makes counts as much as the vertical
   one, the direction turns diagonal or horizontal, and the page stops. It jumps when the finger is far enough again.

This plugin changes the last three, which have no setting:

- a touch that has started scrolling keeps scrolling, whatever its angle from the starting point (EPUB and other
  reflowable documents, PDF and other paged documents; on every touch screen, eInk included);
- the pan threshold goes from 35 to 8 density-independent pixels, the touch slop Android's own scrolling views use
  (about 1.5 mm instead of 7);
- the redraw cap goes from 30 to 120 per second, for dragging and for inertial scrolling.

The last two do not apply to eInk devices, where KOReader keeps its low redraw rate on purpose.

It also fixes a bug of continuous mode, on every device: when the top edge of the screen cuts the last line of a
highlight, KOReader stops drawing that highlight while part of the line still shows. KOReader looks up a highlight
only if the top of its last line is below the top of the screen; while it draws the highlights, the plugin makes it
look from the top of the line the screen's edge cuts, and crengine returns only the parts still on screen.

KOReader's development version already has two of these changes, which no release includes yet (the latest is
v2026.07.1): the scrolling that keeps going whatever the angle (PR #16451) and the highlights cut by the top edge
(PR #16498, which replaced the plugin's own proposal, PR #16476). Once a release includes them, the plugin should
keep only the pan threshold and the redraw cap.

## Measured

KOReader v2026.07.1 (F-Droid build) on a 120 Hz Android tablet, an EPUB in continuous mode.

A 3-second drag over the same page, frames counted from SurfaceFlinger's frame times
(`dumpsys SurfaceFlinger --latency`, [`tools/measure_scroll.sh`](tools/measure_scroll.sh)):

| Redraw cap | Frames per second | Median time between frames |
|---|---|---|
| 30 (KOReader) | 23 | 50 ms |
| 60 | 37 | 25 ms |
| 120 (this plugin) | 56 | 16.7 ms |

One touch that drags the page 400 px down and then 800 px up, drifting 60 px sideways, with the screen recorded on the
device ([`tools/back_and_forth.sh`](tools/back_and_forth.sh), analysed with
[`tools/scroll_trace.py`](tools/scroll_trace.py)):

| | Page frozen near the starting height | Jump when it moves again |
|---|---|---|
| KOReader | 0.55 s | about 240 px at once |
| This plugin | none | none |

## Install

1. Download this repository (Code → Download ZIP) and copy the folder `scrolltuning.koplugin` into
   `koreader/plugins/` on the device's internal storage, next to the other `.koplugin` folders.
2. Restart KOReader.

Being a plugin, it also works on the F-Droid build, which does not run user patches. To undo it: Tools → More tools →
Plugin management → untick "Scroll tuning" and restart KOReader, or delete the folder.

## Tools

The scripts used to find and measure these problems, for an Android device connected with `adb` (they run in bash;
the Python ones with [uv](https://docs.astral.sh/uv/), which installs their dependencies; `ANDROID_SERIAL` picks the
device when several are connected):

- [`tools/scroll_trace.py`](tools/scroll_trace.py): how far the page moved between consecutive frames of a screen
  recording (a scrcpy capture or a recording made on the device), with the stretches where it stood still;
- [`tools/drag_record.sh`](tools/drag_record.sh): a steady straight drag injected with `input swipe` while the device
  records its screen;
- [`tools/back_and_forth.sh`](tools/back_and_forth.sh): one touch that goes down and comes back past its starting
  height, injected with `input motionevent`, then a second touch that puts the page back;
- [`tools/shot_shift.py`](tools/shot_shift.py): the offset between two screenshots, to check that a test left the page
  where it was;
- [`tools/measure_scroll.sh`](tools/measure_scroll.sh): frames per second of a drag, from SurfaceFlinger.

The drags move the page of the open document and put it back afterwards; the coordinates in the examples are for a
2944x1840 screen in landscape.

## Limits

- With a smaller pan threshold, a tap whose finger slides a little may be taken as a short drag. Pen taps are steady;
  if finger taps misfire, raise `PAN_THRESHOLD_DP` at the top of `main.lua` (KOReader's value is 35).
- More redraws mean more CPU work while you scroll. On a slow device the rate will be limited by drawing, not by the
  cap.
- It sets KOReader's internal fields (`pan_rate`, `pan_interval`, `_inertial_scroll_interval`, `PAN_THRESHOLD`) and
  wraps the `onPan` handlers of ReaderRolling and ReaderPaging, so a future KOReader version may need an update.

## Licence

AGPL-3.0, like KOReader.
