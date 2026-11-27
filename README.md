# Scroll tuning: a KOReader plugin for smoother continuous scrolling on Android

In continuous mode (View mode → continuous), KOReader on Android phones and tablets can feel sluggish: the page starts
to move late and then follows the finger or pen in jerks. Three things add up:

1. **Scroll activation delay.** While the menus can be opened with a swipe (Taps and gestures → Activate menu, the
   default "swipe and tap") or multiswipes are on, KOReader waits 500 ms before a drag scrolls, then jumps by the
   distance covered meanwhile. This one is a setting: Settings (gear) → Taps and gestures → Scrolling → Activation
   delay → 0 ms. Side effect: a swipe that opens a menu moves the page for a moment before it snaps back.
2. **Pan threshold.** A touch becomes a drag only after it has moved `scaleByDPI(35)`: about 7 mm on a 270 ppi tablet.
3. **Redraw cap.** Scrolling redraws at most 30 times per second on every non-eInk device, and the cap is checked only
   when a move event arrives, so the real rate is lower: about 23 frames per second on a 120 Hz tablet.

This plugin changes the last two, which have no setting:

- the pan threshold is halved (17 density-independent pixels instead of 35);
- the redraw cap goes from 30 to 120 per second, for dragging and for inertial scrolling.

Nothing changes on eInk devices, where KOReader keeps its low redraw rate on purpose.

## Measured

A 3-second drag over the same page of an EPUB, continuous mode, KOReader v2026.07.1 (F-Droid build) on a 120 Hz
Android tablet, frames counted from SurfaceFlinger's frame times (`dumpsys SurfaceFlinger --latency`):

| Redraw cap | Frames per second | Median time between frames |
|---|---|---|
| 30 (KOReader) | 23 | 50 ms |
| 60 | 37 | 25 ms |
| 120 (this plugin) | 56 | 16.7 ms |

## Install

1. Download this repository (Code → Download ZIP) and copy the folder `scrolltuning.koplugin` into
   `koreader/plugins/` on the device's internal storage, next to the other `.koplugin` folders.
2. Restart KOReader.

Being a plugin, it also works on the F-Droid build, which does not run user patches. To undo it: Tools → More tools →
Plugin management → untick "Scroll tuning" and restart KOReader, or delete the folder.

## Limits

- With a smaller pan threshold, a tap whose finger slides a little may be taken as a short drag. Pen taps are steady;
  if finger taps misfire, raise `PAN_THRESHOLD_DP` at the top of `main.lua` (KOReader's value is 35).
- More redraws mean more CPU work while you scroll. On a slow device the rate will be limited by drawing, not by the
  cap.
- It sets KOReader's internal fields (`pan_rate`, `pan_interval`, `_inertial_scroll_interval`, `PAN_THRESHOLD`), so a
  future KOReader version may need an update.

## Licence

AGPL-3.0, like KOReader.
