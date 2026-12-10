local s = require("modules.settings")

hl.config({
	general = {
		gaps_in = s.gaps_in,
		gaps_out = s.gaps_out,
		border_size = 2,
		layout = "dwindle",
		col = {
			active_border = s.colors.primary,
			inactive_border = s.colors.outline,
		},
	},
	decoration = {
		rounding = 8,
	},
	xwayland = {
		use_nearest_neighbor = false,
	},
	dwindle = {
		preserve_split = true,
	},
	misc = {
		force_default_wallpaper = 0,
		disable_hyprland_logo = true,
		disable_splash_rendering = true,
		background_color = s.colors.background,
	},
})
