-- KOReader plugin (koreader/plugins/ on the device), written 2026-11-27 for v2026.07.1. In continuous mode:
-- * a touch that has started scrolling keeps scrolling. KOReader takes a pan's direction from the point where the
--   touch started (Contact:getPath) and scrolls only on "north" and "south"; when the finger comes back near the
--   starting height, or drifts sideways, the direction turns diagonal or horizontal, the page freezes, and it jumps
--   when the finger is far enough again (0.55 s and 240 px on the 340 ppi tablet, 2026-11-28). On every touch screen.
-- On touch screens that are not eInk (Android phones and tablets), it also makes scrolling respond sooner and redraw
-- more often:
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

-- ReaderRolling and ReaderPaging set _pan_started on the first vertical pan in scroll mode and clear it on release,
-- swipe or multiswipe. While it is set, a later event of the same touch (same start_pos) counts as vertical.
local function keepVertical(module)
    local onPan = module.onPan
    module.onPan = function(this, arg, ges)
        local start = ges and not ges.mousewheel_direction and ges.start_pos
        if start and this._pan_started and ges.direction ~= "north" and ges.direction ~= "south"
                and this._scrolltuning_x == start.x and this._scrolltuning_y == start.y then
            ges.direction = ges.relative.y < 0 and "north" or "south"
        end
        local handled = onPan(this, arg, ges)
        if start and this._pan_started then
            this._scrolltuning_x, this._scrolltuning_y = start.x, start.y
        end
        return handled
    end
end

function ScrollTuning:init()
    if not Device:isTouchDevice() then return end
    local ui = self.ui
    -- by name: a reader has either rolling (EPUB...) or paging (PDF...), and ipairs{ nil, x } stops at the nil
    local modules = {}
    for _, name in ipairs{ "rolling", "paging" } do
        if ui and ui[name] then table.insert(modules, ui[name]) end
    end
    for _, module in ipairs(modules) do keepVertical(module) end
    if Device:hasEinkScreen() then return end
    -- The gesture detector is one object for the whole app; set again at every reader or file-manager start, since
    -- it is cheap and survives a reinit of the detector
    Device.input.gesture_detector.PAN_THRESHOLD = Device.screen:scaleByDPI(PAN_THRESHOLD_DP)
    for _, module in ipairs(modules) do
        module.pan_rate = PAN_RATE
        module.pan_interval = time.s(1 / PAN_RATE)
    end
    if not ui then return end
    if ui.scrolling and ui.scrolling._inertial_scroll_supported then
        ui.scrolling.pan_rate = PAN_RATE
        ui.scrolling._inertial_scroll_interval = 1 / PAN_RATE
    end
end

return ScrollTuning
