import Quickshell
import Quickshell.Io
import QtQuick

Scope {
	id: root

	Assets { id: assets }

	signal swipeUp()

	property var slots: ({})
	property bool fired: false
	readonly property real zone: 78
	readonly property real distance: 10

	function touch(line) {
		if (line.indexOf("TOUCH_CANCEL") >= 0) {
			slots = ({})
			fired = false
			return
		}
		const m = /TOUCH_(DOWN|MOTION|UP)\s+(?:\d+\s+)?\S+\s+(\d+)\s+\(\d+\)(?:\s+([\d.]+)\s*\/\s*([\d.]+))?/.exec(line)
		if (m === null)
			return
		const next = Object.assign({}, slots)
		const id = m[2]
		if (m[1] === "UP") {
			delete next[id]
		} else if (m[4] !== undefined) {
			const y = parseFloat(m[4])
			next[id] = m[1] === "DOWN" ? { y0: y, y: y } : Object.assign({}, next[id], { y: y })
		}
		slots = next

		const ids = Object.keys(next)
		if (ids.length === 0) {
			fired = false
			return
		}
		if (fired || ids.length < 3 || ids.some(k => next[k].y0 === undefined))
			return
		if (ids.every(k => next[k].y0 >= zone && next[k].y0 - next[k].y >= distance)) {
			fired = true
			swipeUp()
		}
	}

	Process {
		running: true
		command: ["sh", "-c", 'for e in /dev/input/event*; do "$1" info "$e" 2>/dev/null | grep -q ID_INPUT_TOUCHSCREEN=1 && exec "$2" -oL "$3" debug-events --device "$e"; done', "sh", assets.udevadm, assets.stdbuf, assets.libinput]
		stdout: SplitParser {
			onRead: line => root.touch(line)
		}
	}
}
