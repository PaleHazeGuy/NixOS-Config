import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Effects

Scope {
	id: root

	Colors { id: colors }
	Assets { id: assets }
	SystemClock { id: clock; precision: SystemClock.Minutes }

	Process { id: dispatch }

	property var alerted: ({})
	property string layout: "EN"

	readonly property var sink: Pipewire.defaultAudioSink
	readonly property var audio: sink !== null ? sink.audio : null

	readonly property bool wifiUp: Networking.devices.values.some(d => d.type === DeviceType.Wifi && d.connected)
	readonly property bool bluetoothUp: Bluetooth.defaultAdapter !== null && Bluetooth.defaultAdapter.enabled

	PwObjectTracker { objects: [root.sink] }

	function layoutCode(name) {
		for (const language of Object.keys(assets.languages)) {
			if (name.includes(language))
				return assets.languages[language]
		}
		return name.slice(0, 2).toUpperCase()
	}

	Process {
		running: true
		command: ["hyprctl", "devices", "-j"]
		stdout: StdioCollector {
			onStreamFinished: {
				const main = JSON.parse(text).keyboards.find(k => k.main)
				if (main)
					root.layout = root.layoutCode(main.active_keymap)
			}
		}
	}

	Connections {
		target: Hyprland

		function onRawEvent(event) {
			if (event.name === "activelayout") {
				root.layout = root.layoutCode(event.data.split(",").slice(1).join(","))
				return
			}
			if (event.name !== "openwindow")
				return
			const id = parseInt(event.data.split(",")[1])
			const focused = Hyprland.focusedWorkspace
			if (isNaN(id) || (focused !== null && focused.id === id))
				return
			const next = Object.assign({}, alerted)
			next[id] = true
			alerted = next
		}

		function onFocusedWorkspaceChanged() {
			const focused = Hyprland.focusedWorkspace
			if (focused === null || !alerted[focused.id])
				return
			const next = Object.assign({}, alerted)
			delete next[focused.id]
			alerted = next
		}
	}

	readonly property var battery: UPower.displayDevice

	Variants {
		model: Quickshell.screens

		PanelWindow {
			id: win
			required property var modelData
			screen: modelData
			anchors { top: true; left: true; right: true }
			implicitHeight: 34
			color: "transparent"

			readonly property real strip: 6

			Item {
				anchors.fill: parent
				opacity: assets.opacity
				layer.enabled: true
				layer.smooth: true
				layer.samples: 4

				Rectangle {
					x: leftTab.x
					width: rightTab.x + rightTab.width - leftTab.x
					height: win.strip
					color: colors.background
				}

				TabBody { tab: leftTab; strip: win.strip; leftFlare: false }
				TabBody { tab: centerTab; strip: win.strip }
				TabBody { tab: rightTab; strip: win.strip; rightFlare: false }
			}

			Item {
				id: leftTab
				height: 34
				anchors.left: parent.left
				anchors.leftMargin: assets.gap
				width: left.implicitWidth + 28

				Row {
					id: left
					anchors.centerIn: parent
					spacing: 14

					Item {
						width: 20
						height: 20
						anchors.verticalCenter: parent.verticalCenter

						Image {
							id: logo
							anchors.fill: parent
							source: assets.logo
							sourceSize.width: 40
							sourceSize.height: 40
							visible: false
						}
						MultiEffect {
							anchors.fill: logo
							source: logo
							colorization: 1
							colorizationColor: colors.primary
						}
					}

					Row {
						spacing: 6
						anchors.verticalCenter: parent.verticalCenter

						Repeater {
							model: 10

							Rectangle {
								required property int index
								readonly property int id: index + 1
								readonly property bool active: Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace.id === id
								readonly property var ws: Hyprland.workspaces.values.find(w => w.id === id)
								readonly property bool exists: ws !== undefined
								readonly property bool alert: !active && exists && (ws.urgent || alerted[id] === true)

								visible: id <= 5 || exists

								width: active ? 22 : 7
								height: 7
								radius: 3.5
								color: active ? colors.primary : alert ? colors.error : Qt.alpha(colors.text, 0.45)
								anchors.verticalCenter: parent.verticalCenter

								Behavior on width { NumberAnimation { duration: 150 } }

								MouseArea {
									anchors.fill: parent
									anchors.margins: -4
									onClicked: {
										dispatch.command = ["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + parent.id + " })"]
										dispatch.running = true
									}
								}
							}
						}
					}
				}
			}

			Item {
				id: centerTab
				height: 34
				anchors.horizontalCenter: parent.horizontalCenter
				width: center.implicitWidth + 32

				Row {
					id: center
					anchors.centerIn: parent
					spacing: 12

					Text {
						font.family: assets.font
						text: Qt.formatDateTime(clock.date, "ddd d MMM  h:mm AP")
						color: colors.text
						font.pixelSize: 13
						font.weight: Font.DemiBold
						anchors.verticalCenter: parent.verticalCenter
					}

					Text {
						readonly property var focused: ToplevelManager.activeToplevel
						readonly property string app: focused ? focused.appId.split(".").pop() : ""

						visible: app !== ""
						font.family: assets.font
						text: app.charAt(0).toUpperCase() + app.slice(1)
						color: colors.textDim
						font.pixelSize: 13
						elide: Text.ElideRight
						width: Math.min(implicitWidth, 240)
						anchors.verticalCenter: parent.verticalCenter
					}
				}
			}

			Item {
				id: rightTab
				height: 34
				anchors.right: parent.right
				anchors.rightMargin: assets.gap
				width: right.implicitWidth + 32

				Row {
					id: right
					anchors.centerIn: parent
					spacing: 16

					Text {
						text: root.layout
						color: colors.primary
						font.family: assets.font
						font.pixelSize: 13
						font.weight: Font.DemiBold
						anchors.verticalCenter: parent.verticalCenter
						anchors.verticalCenterOffset: -1
					}

					Text {
						visible: root.wifiUp
						text: String.fromCodePoint(0xF1EB)
						color: colors.primary
						font.family: "FiraMono Nerd Font"
						font.pixelSize: 14
						anchors.verticalCenter: parent.verticalCenter
					}

					Text {
						visible: root.bluetoothUp
						text: String.fromCodePoint(0xF294)
						color: colors.primary
						font.family: "FiraMono Nerd Font"
						font.pixelSize: 14
						anchors.verticalCenter: parent.verticalCenter
					}

					Text {
						visible: root.audio !== null
						readonly property real level: root.audio === null || root.audio.muted ? 0 : root.audio.volume
						text: String.fromCodePoint(root.audio !== null && root.audio.muted ? 0xF075F : level < 0.34 ? 0xF057F : level < 0.67 ? 0xF0580 : 0xF057E)
						color: colors.primary
						font.family: "FiraMono Nerd Font"
						font.pixelSize: 16
						anchors.verticalCenter: parent.verticalCenter
					}

					Row {
						visible: battery !== null && battery.percentage > 0
						spacing: 7
						anchors.verticalCenter: parent.verticalCenter

						Item {
							readonly property bool charging: [UPowerDeviceState.Charging, UPowerDeviceState.FullyCharged, UPowerDeviceState.PendingCharge].includes(battery.state)
							readonly property int level: Math.min(10, Math.floor(battery.percentage * 10))
							readonly property var icons: [0xF008E, 0xF007A, 0xF007B, 0xF007C, 0xF007D, 0xF007E, 0xF007F, 0xF0080, 0xF0081, 0xF0082, 0xF0079]

							width: cell.implicitWidth
							height: cell.implicitHeight
							anchors.verticalCenter: parent.verticalCenter

							Text {
								id: cell
								visible: false
								text: String.fromCodePoint(parent.icons[parent.level])
								color: battery.percentage < 0.2 && !parent.charging ? colors.error : colors.primary
								font.family: "FiraMono Nerd Font"
								font.pixelSize: 17
							}

							Item {
								id: hole
								visible: false
								layer.enabled: true
								layer.smooth: true
								layer.textureSize: Qt.size(width * 8, height * 8)
								width: cell.width
								height: cell.height

								Text {
									anchors.centerIn: parent
									anchors.horizontalCenterOffset: 0.5
									anchors.verticalCenterOffset: 0.5
									text: String.fromCodePoint(0xF140B)
									color: "white"
									font.family: "FiraMono Nerd Font"
									font.pixelSize: 12
									scale: 11 / 12
								}
							}

							MultiEffect {
								anchors.fill: cell
								source: cell
								maskEnabled: parent.charging
								maskSource: hole
								maskInverted: true
							}
						}
						Text {
							font.family: assets.font
							text: Math.round(battery.percentage * 100) + "%"
							color: colors.primary
							font.pixelSize: 13
							font.weight: Font.DemiBold
							anchors.verticalCenter: parent.verticalCenter
							anchors.verticalCenterOffset: -1
						}
					}

				}
			}
		}
	}
}
