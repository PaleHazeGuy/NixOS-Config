local s = require("modules.settings")

hl.config({
	general = {
		gaps_in = s.gaps_in,
		gaps_out = s.gaps_out,
		border_size = 2,
		layout = "dwindle",
	},
	decoration = {
		rounding = 8,
	},
	dwindle = {
		preserve_split = true,
	},
	misc = {
		force_default_wallpaper = 0,
	},
})
