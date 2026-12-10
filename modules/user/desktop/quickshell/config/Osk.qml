import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

Scope {
	id: root

	Colors { id: colors }
	Assets { id: assets }

	property bool open: false
	property string screenName: ""
	property string layout: "EN"
	signal displayRequested()

	property var physical: ({})
	readonly property bool shiftNow: held.shift || physical.LEFTSHIFT === true || physical.RIGHTSHIFT === true

	property var held: ({ shift: false, caps: false, ctrl: false, alt: false, logo: false, fn: false })

	function toggle(name) {
		if (open) {
			open = false
			return
		}
		const monitor = Hyprland.focusedMonitor
		screenName = name !== undefined ? name : monitor !== null ? monitor.name : Quickshell.screens[0].name
		open = true
	}

	function physicalEvent(line) {
		const m = /KEYBOARD_KEY\s+\S+\s+KEY_(\w+)\s+\(\d+\)\s+(pressed|released)/.exec(line)
		if (m === null)
			return
		const next = Object.assign({}, physical)
		if (m[2] === "pressed") {
			next[m[1]] = true
			idle.restart()
			if (m[1] === "CAPSLOCK")
				flip("caps")
		} else {
			delete next[m[1]]
		}
		physical = next
	}

	onOpenChanged: {
		if (!open) {
			physical = ({})
			idle.stop()
		}
	}

	Timer {
		id: idle
		interval: 3000
		onTriggered: root.open = false
	}

	Process {
		running: root.open
		command: [assets.stdbuf, "-oL", assets.libinput, "debug-events", "--show-keycodes"]
		stdout: SplitParser {
			onRead: line => root.physicalEvent(line)
		}
	}

	function flip(mod) {
		const next = Object.assign({}, held)
		next[mod] = !next[mod]
		held = next
	}

	function isLetter(key) {
		return key.t !== undefined && /^[a-z]$/.test(key.t)
	}

	function shown(c) {
		return /^[\u0E31\u0E34-\u0E3A\u0E47-\u0E4E]$/.test(c) ? "\u25CC" + c : c
	}

	function send(args) {
		Quickshell.execDetached([assets.wtype].concat(args))
	}

	function press(key) {
		idle.stop()
		if (key.mod !== undefined) {
			flip(key.mod)
			return
		}
		if (held.fn && key.fnAction !== undefined) {
			if (key.fnAction === "display")
				displayRequested()
			else
				Quickshell.execDetached([assets.fnkeys, key.fnAction])
			return
		}
		if (key.action === "hide") {
			open = false
			return
		}

		const mods = ["ctrl", "alt", "logo"].filter(m => held[m])
		const upper = shiftNow || (held.caps && isLetter(key))
		const name = held.fn && key.fnName !== undefined ? key.fnName : key.name !== undefined ? key.name : key.k

		if (mods.length > 0 || key.name !== undefined) {
			if (shiftNow)
				mods.push("shift")
			let args = []
			mods.forEach(m => args.push("-M", m))
			args.push("-k", name)
			mods.slice().reverse().forEach(m => args.push("-m", m))
			send(args)
		} else {
			send(["--", upper ? key.s : key.t])
		}

		held = Object.assign({}, held, { shift: false, ctrl: false, alt: false, logo: false })
	}

	readonly property var rows: {
		const symbols = { grave: "GRAVE", minus: "MINUS", equal: "EQUAL", bracketleft: "LEFTBRACE", bracketright: "RIGHTBRACE", backslash: "BACKSLASH", semicolon: "SEMICOLON", apostrophe: "APOSTROPHE", comma: "COMMA", period: "DOT", slash: "SLASH" }
		const specials = { Escape: "ESC", Return: "ENTER", BackSpace: "BACKSPACE", Prior: "PAGEUP", Next: "PAGEDOWN" }
		const sides = { shift: ["LEFTSHIFT", "RIGHTSHIFT"], caps: ["CAPSLOCK"], ctrl: ["LEFTCTRL", "RIGHTCTRL"], alt: ["LEFTALT", "RIGHTALT"], logo: ["LEFTMETA", "RIGHTMETA"], fn: ["FN"] }
		const thai = {
			grave: ["_", "%"], "1": ["ๅ", "+"], "2": ["/", "๑"], "3": ["-", "๒"], "4": ["ภ", "๓"], "5": ["ถ", "๔"], "6": ["ุ", "ู"],
			"7": ["ึ", "฿"], "8": ["ค", "๕"], "9": ["ต", "๖"], "0": ["จ", "๗"], minus: ["ข", "๘"], equal: ["ช", "๙"],
			q: ["ๆ", "๐"], w: ["ไ", "\""], e: ["ำ", "ฎ"], r: ["พ", "ฑ"], t: ["ะ", "ธ"], y: ["ั", "ํ"], u: ["ี", "๊"], i: ["ร", "ณ"],
			o: ["น", "ฯ"], p: ["ย", "ญ"], bracketleft: ["บ", "ฐ"], bracketright: ["ล", ","], backslash: ["ฃ", "ฅ"],
			a: ["ฟ", "ฤ"], s: ["ห", "ฆ"], d: ["ก", "ฏ"], f: ["ด", "โ"], g: ["เ", "ฌ"], h: ["้", "็"], j: ["่", "๋"], k: ["า", "ษ"],
			l: ["ส", "ศ"], semicolon: ["ว", "ซ"], apostrophe: ["ง", "."],
			z: ["ผ", "("], x: ["ป", ")"], c: ["แ", "ฉ"], v: ["อ", "ฮ"], b: ["ิ", "ฺ"], n: ["ื", "์"], m: ["ท", "?"],
			comma: ["ม", "ฒ"], period: ["ใ", "ฬ"], slash: ["ฝ", "ฦ"],
		}
		const isThai = root.layout === "TH"
		const ch = (t, s, k, w) => ({ t: isThai ? thai[k][0] : t, s: isThai ? thai[k][1] : s, k: k, w: w || 1, ev: [symbols[k] || k.toUpperCase()] })
		const named = (l, name, w, repeat) => ({ l: l, name: name, w: w, dark: true, repeat: repeat === true, ev: [specials[name] || name.toUpperCase()] })
		const arrow = (l, name, fnL, fnName) => Object.assign(named(l, name, 1.1, true), { fnL: fnL, fnName: fnName })
		const mod = (l, m, w) => ({ l: l, mod: m, w: w, dark: true, ev: sides[m] })
		const letters = s => s.split("").map(c => ch(c, c.toUpperCase(), c))
		const actions = ["mute", "volume-down", "volume-up", "mic-mute", "profile", "screenshot", "brightness-down", "brightness-up", "display", "touchpad", "kbd-light", "airplane"]
		const names = ["Mute", "Vol-", "Vol+", "Mic", "Mode", "Shot", "Bri-", "Bri+", "Disp", "Pad", "Light", "Air"]
		const fn = n => Object.assign(named("F" + n, "F" + n, 0.72, [2, 3, 7, 8].includes(n)), { compact: true, fnL: names[n - 1], fnAction: actions[n - 1] })
		return [
			{ h: 40, keys: [named("Esc", "Escape", 1.3)]
				.concat([1, 2, 3, 4, 5, 6].map(fn))
				.concat([{ blank: true, w: 4.6 }])
				.concat([7, 8, 9, 10, 11, 12].map(fn))
				.concat([named("Del", "Delete", 1.3, true)]) },
			{ h: 54, keys: [
				ch("`", "~", "grave"), ch("1", "!", "1"), ch("2", "@", "2"), ch("3", "#", "3"), ch("4", "$", "4"),
				ch("5", "%", "5"), ch("6", "^", "6"), ch("7", "&", "7"), ch("8", "*", "8"), ch("9", "(", "9"),
				ch("0", ")", "0"), ch("-", "_", "minus"), ch("=", "+", "equal"),
				named("Backspace", "BackSpace", 2, true),
			] },
			{ h: 54, keys: [named("Tab", "Tab", 1.5)]
				.concat(letters("qwertyuiop"))
				.concat([ch("[", "{", "bracketleft"), ch("]", "}", "bracketright"), ch("\\", "|", "backslash", 1.5)]) },
			{ h: 54, keys: [mod("Caps", "caps", 1.75)]
				.concat(letters("asdfghjkl"))
				.concat([ch(";", ":", "semicolon"), ch("'", "\"", "apostrophe"), named("Enter", "Return", 2.25)]) },
			{ h: 54, keys: [mod("Shift", "shift", 2.25)]
				.concat(letters("zxcvbnm"))
				.concat([ch(",", "<", "comma"), ch(".", ">", "period"), ch("/", "?", "slash"), mod("Shift", "shift", 2.75)]) },
			{ h: 54, keys: [
				mod("Ctrl", "ctrl", 1.3),
				mod("Fn", "fn", 1.3),
				mod("Super", "logo", 1.3),
				mod("Alt", "alt", 1.3),
				named("", "space", 4.3),
				arrow("←", "Left", "Home", "Home"),
				arrow("↓", "Down", "PgDn", "Next"),
				arrow("↑", "Up", "PgUp", "Prior"),
				arrow("→", "Right", "End", "End"),
				{ l: "Hide", action: "hide", w: 1.3, dark: true },
			] },
		]
	}

	IpcHandler {
		target: "osk"

		function toggle(): void {
			root.toggle()
		}
	}

	Variants {
		model: Quickshell.screens

		PanelWindow {
			id: win
			required property var modelData
			screen: modelData
			visible: root.open && root.screenName === modelData.name
			color: "transparent"
			anchors { bottom: true }
			margins.bottom: assets.gap
			implicitWidth: Math.min(modelData.width - assets.gap * 2, 1500)
			implicitHeight: board.implicitHeight + 24
			WlrLayershell.layer: WlrLayer.Top

			Rectangle {
				anchors.fill: parent
				radius: 14
				color: Qt.alpha(colors.background, assets.opacity)
				border.width: 1
				border.color: Qt.alpha(colors.outline, 0.3)
			}

			Column {
				id: board
				x: 12
				y: 12
				width: parent.width - 24
				spacing: 6

				Repeater {
					model: root.rows

					RowLayout {
						id: line
						required property var modelData

						width: board.width
						height: modelData.h
						spacing: 6

						Repeater {
							model: line.modelData.keys

							OskKey {
								id: oskKey
								required property var modelData

								Layout.preferredWidth: modelData.w * 100
								Layout.fillWidth: true
								Layout.fillHeight: true

								blank: modelData.blank === true
								dark: modelData.dark === true
								repeat: modelData.repeat === true
								compact: modelData.compact === true
								physical: modelData.ev !== undefined && modelData.ev.some(e => root.physical[e] === true)
								lit: modelData.mod !== undefined && root.held[modelData.mod]
								label: {
									if (modelData.l !== undefined)
										return root.held.fn && modelData.fnL !== undefined ? modelData.fnL : modelData.l
									if (modelData.t === undefined)
										return ""
									const up = root.shiftNow || (root.held.caps && root.isLetter(modelData))
									return root.shown(up ? modelData.s : modelData.t)
								}
								hint: modelData.s !== undefined && !root.isLetter(modelData) ? root.shown(root.shiftNow ? modelData.t : modelData.s) : ""
								onTapped: root.press(modelData)
							}
						}
					}
				}
			}
		}
	}
}
