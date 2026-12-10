local s = require("modules.settings")

hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("GDK_BACKEND", "wayland,x11")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("SDL_VIDEODRIVER", "wayland")

if s.cursor then
	hl.env("XCURSOR_THEME", s.cursor.name)
	hl.env("XCURSOR_SIZE", tostring(s.cursor.size))
	hl.env("HYPRCURSOR_THEME", s.cursor.name)
	hl.env("HYPRCURSOR_SIZE", tostring(s.cursor.size))

	hl.on("hyprland.start", function()
		hl.exec_cmd("hyprctl setcursor " .. s.cursor.name .. " " .. s.cursor.size)
	end)
end
