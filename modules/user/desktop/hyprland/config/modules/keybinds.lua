local s = require("modules.settings")

local mod = "SUPER"

hl.bind(mod .. " + Q", hl.dsp.exec_cmd(s.terminal))
hl.bind(mod .. " + E", hl.dsp.exec_cmd(s.explorer))
hl.bind(mod .. " + Tab", hl.dsp.exec_cmd("qs ipc call launcher toggle"))
hl.bind(mod .. " + W", hl.dsp.window.close())
hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mod .. " + SHIFT + M", hl.dsp.exit())

hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd(s.screenshot .. " -z -m region"))
hl.bind(mod .. " + Print", hl.dsp.exec_cmd(s.screenshot .. " -m output -m active"))
hl.bind(mod .. " + CTRL + Print", hl.dsp.exec_cmd(s.screenshot .. " -z -m window"))

for _, direction in ipairs({ "left", "right", "up", "down" }) do
	hl.bind(mod .. " + " .. direction, hl.dsp.focus({ direction = direction }))
end

for i = 1, 10 do
	local key = i % 10
	hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
	hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

local held = { locked = true, repeating = true }
local locked = { locked = true }

local function fnkey(keys, action, opts)
	for _, key in ipairs(keys) do
		hl.bind(key, hl.dsp.exec_cmd(s.fnkeys .. " " .. action), opts or locked)
	end
end

fnkey({ "XF86AudioMute" }, "mute")
fnkey({ "XF86AudioLowerVolume" }, "volume-down", held)
fnkey({ "XF86AudioRaiseVolume" }, "volume-up", held)
fnkey({ "XF86AudioMicMute" }, "mic-mute")
fnkey({ "XF86Launch3", "XF86Launch4", "F15" }, "profile")
fnkey({ "Print", "code:642" }, "screenshot")
fnkey({ "XF86MonBrightnessDown" }, "brightness-down", held)
fnkey({ "XF86MonBrightnessUp" }, "brightness-up", held)
fnkey({ "XF86TouchpadToggle", "F21" }, "touchpad")
fnkey({ "XF86TouchpadOn", "code:538" }, "touchpad-on")
fnkey({ "XF86TouchpadOff", "code:539" }, "touchpad-off")
fnkey({ "XF86KbdLightOnOff" }, "kbd-light")
fnkey({ "XF86KbdBrightnessUp" }, "kbd-light-up")
fnkey({ "XF86KbdBrightnessDown" }, "kbd-light-down")
fnkey({ "XF86RFKill", "XF86WLAN" }, "airplane")

hl.bind("XF86Display", hl.dsp.exec_cmd("qs ipc call display toggle"), locked)
hl.bind(mod .. " + P", hl.dsp.exec_cmd("qs ipc call display toggle"))
hl.bind(mod .. " + N", hl.dsp.exec_cmd("qs ipc call notifications toggle"))
