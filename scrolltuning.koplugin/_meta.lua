local _ = require("gettext")
return {
    fullname = _("Scroll tuning"),
    description = _([[Continuous mode: scrolling starts after half the usual movement and redraws up to 120 times per second instead of 30. Not on eInk.]]),
}
