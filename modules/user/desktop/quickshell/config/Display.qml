import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

Scope {
	id: root

	Colors { id: colors }
	Assets { id: assets }

	property bool open: false
	property string screenName: ""
	property var monitors: []
	property int current: 0

	readonly property var internal: monitors.find(m => m.name.startsWith("eDP")) || monitors[0]
	readonly property var externals: monitors.filter(m => m !== internal)
	readonly property bool hasExternal: externals.length > 0
	readonly property var choices: [
		{ title: "PC screen only", detail: "Use only the built-in display", mode: "internal" },
		{ title: "Duplicate", detail: "Show the same thing on both", mode: "mirror" },
		{ title: "Extend", detail: "Use both as one bigger desktop", mode: "extend" },
		{ title: "Second screen only", detail: "Turn the built-in display off", mode: "external" },
	]

	function toggle() {
		if (open) {
			open = false
			return
		}
		const monitor = Hyprland.focusedMonitor
		screenName = monitor !== null ? monitor.name : Quickshell.screens[0].name
		current = 0
		probe.running = true
		open = true
	}

	function usable(choice) {
		return choice.mode === "internal" || hasExternal
	}

	function choose(index) {
		const choice = choices[index]
		if (!usable(choice) || !internal)
			return

		const spec = m => assets.monitors.find(c => c.output === m.name) || assets.monitors.find(c => c.output === "") || { mode: "preferred", position: "auto", scale: "auto" }
		const on = (m, extra) => `hl.monitor({ output = "${m.name}", mode = "${spec(m).mode}", position = "${spec(m).position}", scale = "${spec(m).scale}"${extra || ""} })`
		const off = m => `hl.monitor({ output = "${m.name}", disabled = true })`
		let lines = []
		if (choice.mode === "external") {
			lines.push(off(internal))
			externals.forEach(m => lines.push(on(m)))
		} else {
			lines.push(on(internal))
			externals.forEach(m => lines.push(choice.mode === "internal" ? off(m) : on(m, choice.mode === "mirror" ? `, mirror = "${internal.name}"` : "")))
		}
		Quickshell.execDetached(["hyprctl", "eval", lines.join("; ")])
		open = false
	}

	IpcHandler {
		target: "display"

		function toggle(): void {
			root.toggle()
		}
	}

	Process {
		id: probe
		command: ["hyprctl", "monitors", "all", "-j"]
		stdout: StdioCollector {
			onStreamFinished: root.monitors = JSON.parse(text)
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
			anchors { top: true; left: true; right: true; bottom: true }
			exclusionMode: ExclusionMode.Ignore
			WlrLayershell.layer: WlrLayer.Overlay
			WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

			onVisibleChanged: {
				if (visible)
					Qt.callLater(card.forceActiveFocus)
			}

			MouseArea {
				anchors.fill: parent
				onClicked: root.open = false
			}

			Rectangle {
				id: card
				anchors.centerIn: parent
				width: 420
				height: column.implicitHeight + 32
				radius: 14
				color: Qt.alpha(colors.background, assets.opacity)
				border.width: 1
				border.color: Qt.alpha(colors.outline, 0.3)
				focus: true

				Keys.onEscapePressed: root.open = false
				Keys.onUpPressed: root.current = Math.max(root.current - 1, 0)
				Keys.onDownPressed: root.current = Math.min(root.current + 1, root.choices.length - 1)
				Keys.onReturnPressed: root.choose(root.current)
				Keys.onEnterPressed: root.choose(root.current)

				MouseArea {
					anchors.fill: parent
				}

				Column {
					id: column
					x: 16
					y: 16
					width: parent.width - 32
					spacing: 6

					Text {
						font.family: assets.font
						text: "Project"
						color: colors.text
						font.pixelSize: 15
						font.weight: Font.DemiBold
					}

					Text {
						visible: !root.hasExternal
						font.family: assets.font
						text: "No second display connected"
						color: colors.textDim
						font.pixelSize: 12
					}

					Repeater {
						model: root.choices

						Rectangle {
							id: row
							required property var modelData
							required property int index

							readonly property bool picked: root.current === index && root.usable(modelData)

							width: column.width
							height: 52
							radius: 10
							color: picked ? colors.primary : "transparent"
							opacity: root.usable(modelData) ? 1 : 0.4

							Column {
								anchors.verticalCenter: parent.verticalCenter
								x: 14

								Text {
									font.family: assets.font
									text: row.modelData.title
									color: row.picked ? colors.primaryText : colors.text
									font.pixelSize: 14
									font.weight: Font.DemiBold
								}

								Text {
									font.family: assets.font
									text: row.modelData.detail
									color: row.picked ? Qt.alpha(colors.primaryText, 0.75) : colors.textDim
									font.pixelSize: 11
								}
							}

							MouseArea {
								anchors.fill: parent
								hoverEnabled: true
								onEntered: root.current = row.index
								onClicked: root.choose(row.index)
							}
						}
					}
				}
			}
		}
	}
}
