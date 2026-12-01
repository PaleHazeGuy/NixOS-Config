local s = require("modules.settings")

hl.config({
	input = {
		kb_layout = s.kb_layout,
		kb_options = s.kb_options,
		follow_mouse = 1,
		touchpad = {
			natural_scroll = true,
		},
	},
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
