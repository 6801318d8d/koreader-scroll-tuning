-- KOReader plugin (koreader/plugins/ on the device), written 2026-11-27 for v2026.07.1. On touch screens that are not
-- eInk (Android phones and tablets), it makes continuous-mode scrolling respond sooner and redraw more often:
-- * the pan threshold, the distance a finger or pen must move before a touch becomes a pan (scaleByDPI(35) in
--   GestureDetector:init, about 7 mm on a 270 ppi tablet), is halved;
-- * the cap on scroll redraws, fixed at 30 per second in ReaderUI:init (pan_rate) and copied into ReaderRolling,
--   ReaderPaging (pan_interval) and ReaderScrolling (inertial scroll step), goes to 120 per second. The cap is only
--   checked when a move event arrives, so on a 120 Hz Android tablet 30 gave about 23 frames per second, 60 gave 37
--   and 120 gave 56 (a 3 s drag, frame times from SurfaceFlinger).
-- Not on eInk screens, where KOReader caps redraws on purpose (low_pan_rate).
local Device = require("device")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local time = require("ui/time")

local PAN_RATE = 120         -- scroll redraws per second (KOReader: 30)
local PAN_THRESHOLD_DP = 17  -- density-independent pixels (KOReader: 35)

local ScrollTuning = WidgetContainer:extend{ name = "scrolltuning" }

function ScrollTuning:init()
    if Device:hasEinkScreen() or not Device:isTouchDevice() then return end
    -- The gesture detector is one object for the whole app; set again at every reader or file-manager start, since
    -- it is cheap and survives a reinit of the detector
    Device.input.gesture_detector.PAN_THRESHOLD = Device.screen:scaleByDPI(PAN_THRESHOLD_DP)
    local ui = self.ui
    if not ui then return end
    for _, module in ipairs{ ui.rolling, ui.paging } do
        if module then
            module.pan_rate = PAN_RATE
            module.pan_interval = time.s(1 / PAN_RATE)
        end
    end
    if ui.scrolling and ui.scrolling._inertial_scroll_supported then
        ui.scrolling.pan_rate = PAN_RATE
        ui.scrolling._inertial_scroll_interval = 1 / PAN_RATE
    end
end

return ScrollTuning
