local s = require("modules.settings")

for _, monitor in ipairs(s.monitors) do
	hl.monitor(monitor)
end
