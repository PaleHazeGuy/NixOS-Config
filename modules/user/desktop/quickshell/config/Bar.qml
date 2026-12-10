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

	Launcher { id: launcher }
	Notifs { id: notifService; suppressed: root.centerOpen }
	MediaState { id: mediaState }
	Gestures { onSwipeUp: if (!root.oskOpen) root.toggleOsk() }
	Display { id: display }
	Osd { }
	Osk { id: osk; layout: root.layout; onDisplayRequested: display.toggle() }

	readonly property bool oskOpen: osk.open
	readonly property var notifs: notifService
	readonly property var media: mediaState
	readonly property var mics: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio !== null)
	readonly property bool micMuted: mics.length > 0 && mics.every(n => n.audio.muted)

	PwObjectTracker { objects: root.mics }

	function toggleMic() {
		Quickshell.execDetached([assets.fnkeys, "mic-mute"])
	}

	function openDisplay() {
		display.toggle()
	}

	function toggleOsk(screenName) {
		osk.toggle(screenName)
	}

	property var alerted: ({})
	property string layout: "EN"
	property bool panelOpen: false
	property string panelView: "main"
	property string panelScreen: ""
	property real lastClosed: 0
	property bool centerOpen: false
	property string centerScreen: ""

	property bool hoverMode: false
	property var tabs: ({})

	function setTabs(name, center, quick) {
		const next = Object.assign({}, tabs)
		next[name] = { center: center, quick: quick }
		tabs = next
	}

	Timer {
		id: hoverOpen
		property string kind
		property string screen
		interval: 200
		onTriggered: root.openByHover(kind, screen)
	}

	Timer {
		id: hoverClose
		interval: 120
		onTriggered: root.closeByHover()
	}

	function openByHover(kind, screenName) {
		if (panelOpen || centerOpen)
			return
		hoverMode = true
		if (kind === "quick") {
			panelScreen = screenName
			panelView = "main"
			panelOpen = true
		} else {
			centerScreen = screenName
			centerOpen = true
		}
	}

	function closeByHover() {
		if (!hoverMode)
			return
		panelOpen = false
		centerOpen = false
		hoverMode = false
	}

	function tabHover(kind, screenName, hovered) {
		if (!hovered) {
			hoverOpen.stop()
			return
		}
		if (panelOpen || centerOpen)
			return
		hoverOpen.kind = kind
		hoverOpen.screen = screenName
		hoverOpen.restart()
	}

	function hoverPointer(inside) {
		if (!hoverMode)
			return
		if (inside)
			hoverClose.stop()
		else if (!hoverClose.running)
			hoverClose.start()
	}

	function togglePanel(screenName) {
		if (Date.now() - lastClosed < 250)
			return
		hoverMode = false
		panelScreen = screenName
		panelView = "main"
		panelOpen = !panelOpen
	}

	function toggleCenter(screenName) {
		if (Date.now() - lastClosed < 250)
			return
		hoverMode = false
		centerScreen = screenName
		centerOpen = !centerOpen
	}

	IpcHandler {
		target: "notifications"

		function toggle(): void {
			const monitor = Hyprland.focusedMonitor
			root.toggleCenter(monitor !== null ? monitor.name : Quickshell.screens[0].name)
		}
	}

	IpcHandler {
		target: "nightlight"

		function toggle(): void {
			root.toggleNightLight()
		}
	}

	IpcHandler {
		target: "panel"

		function toggle(): void {
			const monitor = Hyprland.focusedMonitor
			root.togglePanel(monitor !== null ? monitor.name : Quickshell.screens[0].name)
		}

		function view(name: string): void {
			const monitor = Hyprland.focusedMonitor
			root.panelScreen = monitor !== null ? monitor.name : Quickshell.screens[0].name
			root.panelView = name
			root.panelOpen = true
		}
	}

	Variants {
		model: Quickshell.screens

		QuickPanel {
			required property var modelData
			screen: modelData
			shell: root
			open: root.panelOpen && root.panelScreen === modelData.name
			centerOpen: root.centerOpen && root.centerScreen === modelData.name
			hoverMode: root.hoverMode
			quickTab: root.tabs[modelData.name] ? root.tabs[modelData.name].quick : Qt.rect(0, 0, 0, 0)
			centerTab: root.tabs[modelData.name] ? root.tabs[modelData.name].center : Qt.rect(0, 0, 0, 0)
			onPointerMoved: inside => root.hoverPointer(inside)
			onStickRequested: {
				hoverClose.stop()
				root.hoverMode = false
			}
			onDismissed: {
				root.panelOpen = false
				root.centerOpen = false
				root.hoverMode = false
				root.panelView = "main"
				root.lastClosed = Date.now()
			}
		}
	}

	readonly property var sink: Pipewire.defaultAudioSink
	readonly property var audio: sink !== null ? sink.audio : null

	readonly property bool wifiRadio: Networking.wifiEnabled
	readonly property bool airplane: !wifiRadio && !bluetoothUp
	readonly property bool nightLight: sunset.running
	readonly property bool charging: battery !== null && [UPowerDeviceState.Charging, UPowerDeviceState.FullyCharged, UPowerDeviceState.PendingCharge].includes(battery.state)
	readonly property int profileIcon: PowerProfiles.profile === PowerProfile.PowerSaver ? 0xF032A : PowerProfiles.profile === PowerProfile.Performance ? 0xF0820 : 0xF0680

	readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/quickshell"

	function toggleNightLight() {
		const on = !sunset.running
		sunset.running = on
		Quickshell.execDetached(["sh", "-c", "echo \"$0\" > \"$1\"", on ? "on" : "off", nightState.path])
	}

	FileView {
		id: nightState
		path: root.stateDir + "/nightlight"
		onLoaded: sunset.running = text().trim() === "on"
	}

	Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", stateDir])

	Process {
		id: sunset
		command: ["sh", "-c", "pkill -x hyprsunset; exec \"$0\" -t 4000", assets.hyprsunset]
	}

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
		id: layoutProbe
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
				layoutProbe.running = true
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

			function publish() {
				root.setTabs(modelData.name, Qt.rect(centerTab.x, centerTab.y, centerTab.width, centerTab.height), Qt.rect(rightTab.x, rightTab.y, rightTab.width, rightTab.height))
			}

			Component.onCompleted: publish()
			onWidthChanged: publish()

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
					color: colors.bar
				}

				TabBody { tab: leftTab; strip: win.strip; leftFlare: false }
				TabBody { tab: centerTab; strip: win.strip }
				TabBody { tab: rightTab; strip: win.strip; rightFlare: false }
			}

			Item {
				id: leftTab
				height: 34
				anchors.left: parent.left
				anchors.leftMargin: 5.3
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
							colorizationColor: colors.barAccent
						}

						MouseArea {
							anchors.fill: parent
							anchors.margins: -6
							cursorShape: Qt.PointingHandCursor
							onClicked: launcher.toggle(win.modelData.name)
						}
					}

					Row {
						spacing: 6
						anchors.verticalCenter: parent.verticalCenter

						Repeater {
							model: 10

							Rectangle {
								id: dot
								required property int index
								readonly property int id: index + 1
								readonly property bool active: Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace.id === id
								readonly property var ws: Hyprland.workspaces.values.find(w => w.id === id)
								readonly property bool exists: ws !== undefined
								readonly property bool alert: !active && exists && (ws.urgent || alerted[id] === true)

								visible: id <= 5 || exists

								width: active || area.containsMouse ? 22 : 7
								height: 7
								radius: 3.5
								color: active ? colors.barAccent : alert ? colors.error : Qt.alpha(colors.barText, 0.45)
								anchors.verticalCenter: parent.verticalCenter

								Behavior on width { NumberAnimation { duration: 150 } }

								MouseArea {
									id: area
									anchors.fill: parent
									anchors.margins: -4
									hoverEnabled: true
									onContainsMouseChanged: if (containsMouse) Hyprland.refreshToplevels()
									onClicked: {
										dispatch.command = ["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + parent.id + " })"]
										dispatch.running = true
									}
								}

								PopupWindow {
									id: tip

									readonly property var windows: dot.ws ? dot.ws.toplevels.values : []
									readonly property var screenInfo: dot.ws && dot.ws.monitor ? dot.ws.monitor.lastIpcObject : null
									readonly property real scale: screenInfo && screenInfo.scale ? screenInfo.scale : 1
									readonly property real screenW: screenInfo && screenInfo.width ? screenInfo.width / scale : 1920
									readonly property real screenH: screenInfo && screenInfo.height ? screenInfo.height / scale : 1080
									readonly property real previewW: 320
									readonly property var reserved: screenInfo && screenInfo.reserved ? screenInfo.reserved : [0, 0, 0, 0]
									readonly property real areaX: (screenInfo ? screenInfo.x : 0) + reserved[0]
									readonly property real areaY: (screenInfo ? screenInfo.y : 0) + reserved[1]
									readonly property real areaW: screenW - reserved[0] - reserved[2]
									readonly property real areaH: screenH - reserved[1] - reserved[3]
									readonly property real ratio: previewW / areaW
									readonly property real drop: 4.35

									visible: area.containsMouse
									color: "transparent"
									implicitWidth: previewW + 16
									implicitHeight: areaH * ratio + 14.1 + drop
									anchor.item: dot
									anchor.rect: Qt.rect(6.85, 0, dot.width, dot.height + 13)
									anchor.edges: Edges.Bottom
									anchor.gravity: Edges.Bottom

									Rectangle {
										y: tip.drop
										width: parent.width
										height: parent.height - tip.drop
										radius: 10
										color: colors.background
										opacity: assets.opacity
										border.width: 1
										border.color: Qt.alpha(colors.outline, 0.5)
									}

									Item {
										x: 8
										y: 8 + tip.drop
										width: tip.previewW
										height: tip.areaH * tip.ratio
										clip: true

										Text {
											visible: tip.windows.length === 0
											anchors.centerIn: parent
											font.family: assets.font
											text: "Empty"
											color: colors.textDim
											font.pixelSize: 13
										}

										Repeater {
											model: tip.windows

											ScreencopyView {
												required property var modelData
												readonly property var info: modelData.lastIpcObject

												captureSource: modelData.wayland
												live: tip.visible
												x: info.at ? (info.at[0] - tip.areaX) * tip.ratio : 0
												y: info.at ? (info.at[1] - tip.areaY) * tip.ratio : 0
												width: info.size ? info.size[0] * tip.ratio : 0
												height: info.size ? info.size[1] * tip.ratio : 0
											}
										}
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
				onWidthChanged: win.publish()

				MouseArea {
					anchors.fill: parent
					hoverEnabled: true
					onContainsMouseChanged: root.tabHover("center", win.modelData.name, containsMouse)
					onClicked: root.toggleCenter(win.modelData.name)
				}

				Row {
					id: center
					anchors.centerIn: parent
					spacing: 12

					Text {
						font.family: assets.font
						text: Qt.formatDateTime(clock.date, "ddd d MMM  h:mm AP")
						color: colors.barText
						font.pixelSize: 13
						font.weight: Font.DemiBold
						anchors.verticalCenter: parent.verticalCenter
					}

					Visualizer {
						visible: root.media.playing
						levels: root.media.levels
						color: colors.barAccent
						anchors.verticalCenter: parent.verticalCenter
					}

					Text {
						readonly property var focused: ToplevelManager.activeToplevel
						readonly property string app: focused ? focused.appId.split(".").pop() : ""

						visible: app !== ""
						font.family: assets.font
						text: app.charAt(0).toUpperCase() + app.slice(1)
						color: colors.barTextDim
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
				anchors.rightMargin: 5.3
				width: right.implicitWidth + 32
				onWidthChanged: win.publish()

				Row {
					id: right
					anchors.centerIn: parent
					spacing: 16

					Text {
						text: root.layout
						color: colors.barAccent
						font.family: assets.font
						font.pixelSize: 13
						font.weight: Font.DemiBold
						anchors.verticalCenter: parent.verticalCenter
						anchors.verticalCenterOffset: -1
					}

					Text {
						visible: root.airplane
						text: String.fromCodePoint(0xF072)
						color: colors.barAccent
						font.family: "FiraMono Nerd Font"
						font.pixelSize: 14
						anchors.verticalCenter: parent.verticalCenter
					}

					Text {
						visible: root.nightLight
						text: String.fromCodePoint(0xF186)
						color: colors.barAccent
						font.family: "FiraMono Nerd Font"
						font.pixelSize: 14
						anchors.verticalCenter: parent.verticalCenter
					}

					Text {
						visible: PowerProfiles.profile !== PowerProfile.Balanced
						text: String.fromCodePoint(root.profileIcon)
						color: colors.barAccent
						font.family: "FiraMono Nerd Font"
						font.pixelSize: 14
						anchors.verticalCenter: parent.verticalCenter
					}

					Text {
						visible: root.wifiUp
						text: String.fromCodePoint(0xF1EB)
						color: colors.barAccent
						font.family: "FiraMono Nerd Font"
						font.pixelSize: 14
						anchors.verticalCenter: parent.verticalCenter
					}

					Text {
						visible: root.bluetoothUp
						text: String.fromCodePoint(0xF294)
						color: colors.barAccent
						font.family: "FiraMono Nerd Font"
						font.pixelSize: 14
						anchors.verticalCenter: parent.verticalCenter
					}

					Text {
						visible: root.audio !== null
						readonly property real level: root.audio === null || root.audio.muted ? 0 : root.audio.volume
						text: String.fromCodePoint(root.audio !== null && root.audio.muted ? 0xF075F : level < 0.34 ? 0xF057F : level < 0.67 ? 0xF0580 : 0xF057E)
						color: colors.barAccent
						font.family: "FiraMono Nerd Font"
						font.pixelSize: 16
						anchors.verticalCenter: parent.verticalCenter
					}

					Text {
						visible: root.micMuted
						text: String.fromCodePoint(0xF036D)
						color: colors.barAccent
						font.family: "FiraMono Nerd Font"
						font.pixelSize: 16
						anchors.verticalCenter: parent.verticalCenter
					}

					Row {
						visible: battery !== null && battery.percentage > 0
						spacing: 7
						anchors.verticalCenter: parent.verticalCenter

						BatteryIcon {
							percentage: battery.percentage
							charging: root.charging
							color: battery.percentage < 0.2 && !root.charging ? colors.error : colors.barAccent
							anchors.verticalCenter: parent.verticalCenter
						}
						Text {
							font.family: assets.font
							text: Math.round(battery.percentage * 100) + "%"
							color: colors.barAccent
							font.pixelSize: 13
							font.weight: Font.DemiBold
							anchors.verticalCenter: parent.verticalCenter
							anchors.verticalCenterOffset: -1
						}
					}

				}

				MouseArea {
					anchors.fill: parent
					hoverEnabled: true
					onContainsMouseChanged: root.tabHover("quick", win.modelData.name, containsMouse)
					onClicked: root.togglePanel(win.modelData.name)
				}
			}
		}
	}
}
