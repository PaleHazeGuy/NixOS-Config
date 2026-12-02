local s = require("modules.settings")

local function apply()
	if s.wallpaper then
		hl.exec_cmd(s.wallpaper)
	end
end

hl.on("hyprland.start", apply)
hl.on("config.reloaded", apply)
