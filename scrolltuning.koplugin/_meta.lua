local _ = require("gettext")
return {
    fullname = _("Scroll tuning"),
    description = _([[Continuous mode: a drag that comes back past its starting point keeps scrolling instead of freezing. Not on eInk: scrolling also starts after half the usual movement and redraws up to 120 times per second instead of 30.]]),
}
