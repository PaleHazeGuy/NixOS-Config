import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick

PanelWindow {
	id: panel

	Colors { id: colors }
	Assets { id: assets }

	Timer {
		id: popTimer
		interval: 180
		onTriggered: Quickshell.execDetached([assets.fnkeys, "pop"])
	}

	required property var shell
	property bool open: false
	property bool centerOpen: false
	property bool hoverMode: false
	property rect quickTab: Qt.rect(0, 0, 0, 0)
	property rect centerTab: Qt.rect(0, 0, 0, 0)
	signal pointerMoved(bool inside)
	signal stickRequested()
	property real brightness: 0.5
	property string view: "main"
	property var pending: null
	property var attempt: null
	property string promptError: ""
	property bool loading: false
	property bool submitted: false
	readonly property bool needsUser: pending !== null && [WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap, WifiSecurityType.Wpa3SuiteB192].includes(pending.security)

	readonly property var audio: shell.audio
	readonly property var battery: shell.battery
	readonly property var adapter: Bluetooth.defaultAdapter
	readonly property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi)
	readonly property var wifiNetwork: wifiDevice ? wifiDevice.networks.values.find(n => n.connected) : undefined
	readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream)
	readonly property var listItems: {
		if (view === "sound")
			return sinks.map(n => ({ icon: 0xF057E, title: n.description || n.name, subtitle: "", active: Pipewire.defaultAudioSink === n, ref: n }))
		if (view === "wifi" && wifiDevice)
			return wifiDevice.networks.values.slice().sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name)).map(n => ({ icon: 0xF1EB, title: n.name, subtitle: n.connected ? "Connected" : n.known ? "Saved" : "", active: n.connected, ref: n }))
		if (view === "bluetooth" && adapter)
			return adapter.devices.values.filter(d => d.connected || d.paired || d.bonded || !/^([0-9A-Fa-f]{2}[-:]){5}[0-9A-Fa-f]{2}$/.test(d.name)).slice().sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name)).map(d => ({ icon: 0xF294, title: d.name, subtitle: d.connected ? "Connected" : d.paired ? "Paired" : "Available", active: d.connected, ref: d }))
		return []
	}
	readonly property var bluetoothDevice: adapter ? adapter.devices.values.find(d => d.connected) : undefined

	signal dismissed()

	visible: open || centerOpen
	color: "transparent"
	anchors { top: true; left: true; right: true; bottom: true }
	exclusionMode: ExclusionMode.Ignore
	WlrLayershell.layer: WlrLayer.Top
	WlrLayershell.keyboardFocus: open || centerOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

	function zones(tab, item) {
		const left = Math.min(tab.x, item.x)
		const right = Math.max(tab.x + tab.width, item.x + item.width)
		const top = tab.y + tab.height
		return [
			tab,
			Qt.rect(item.x, item.y, item.width, item.height),
			Qt.rect(left, top, right - left, Math.max(0, item.y - top))
		]
	}

	function within(rects, p) {
		return rects.some(r => p.x >= r.x - 2 && p.x <= r.x + r.width + 2 && p.y >= r.y - 2 && p.y <= r.y + r.height + 2)
	}

	function inside(p) {
		let rects = []
		if (open)
			rects = rects.concat(zones(quickTab, card))
		if (centerOpen)
			rects = rects.concat(zones(centerTab, centerCard))
		return within(rects, p)
	}

	function onTab(p) {
		return within([open ? quickTab : centerTab], p)
	}

	HoverHandler {
		enabled: panel.hoverMode
		onPointChanged: panel.pointerMoved(panel.inside(point.position))
		onHoveredChanged: {
			if (!hovered)
				panel.pointerMoved(false)
		}
	}

	onCenterOpenChanged: {
		if (centerOpen)
			centerCard.forceActiveFocus()
	}

	onOpenChanged: {
		if (!open) {
			stopScanning()
			return
		}
		card.forceActiveFocus()
		pending = null
		view = shell.panelView
		startLoading()
		brightnessRead.running = true
	}

	onViewChanged: startLoading()

	function startLoading() {
		if (wifiDevice)
			wifiDevice.scannerEnabled = view === "wifi"
		if (adapter)
			adapter.discovering = view === "bluetooth"
		if (view === "bluetooth")
			scanStop.restart()
		loading = view === "sound" || view === "wifi" || view === "bluetooth"
		if (loading) {
			loadMin.restart()
			loadMax.restart()
		}
	}

	function stopScanning() {
		scanStop.stop()
		if (wifiDevice)
			wifiDevice.scannerEnabled = false
		if (adapter)
			adapter.discovering = false
	}

	function refresh() {
		if (view === "wifi" && wifiDevice) {
			wifiDevice.scannerEnabled = false
			Qt.callLater(() => { wifiDevice.scannerEnabled = true })
		} else if (view === "bluetooth" && adapter) {
			adapter.discovering = false
			Qt.callLater(() => { adapter.discovering = true })
			scanStop.restart()
		} else {
			return
		}
		loading = true
		loadMin.restart()
		loadMax.restart()
	}

	Timer {
		id: scanStop
		interval: 15000
		onTriggered: {
			if (panel.adapter)
				panel.adapter.discovering = false
		}
	}

	onListItemsChanged: finishLoading()

	function finishLoading() {
		if (loading && !loadMin.running && listItems.length > 0)
			loading = false
	}

	Timer {
		id: loadMin
		interval: 700
		onTriggered: panel.finishLoading()
	}

	Timer {
		id: loadMax
		interval: 6000
		onTriggered: panel.loading = false
	}

	function closeView() {
		pending = null
		view = "main"
	}

	function activate(item) {
		if (view === "sound") {
			Pipewire.preferredDefaultAudioSink = item.ref
			return
		}
		if (view === "bluetooth" && !item.ref.paired && !item.ref.connected) {
			item.ref.pair()
			return
		}
		const network = item.ref
		if (view === "wifi" && !network.connected) {
			const open = network.security === WifiSecurityType.Open || network.security === WifiSecurityType.Owe
			submitted = false
			if (!network.known && !open) {
				promptError = ""
				pending = network
				return
			}
			attempt = network
		}
		if (network.connected)
			network.disconnect()
		else
			network.connect()
	}

	function submit(user, password) {
		const network = pending
		attempt = network
		promptError = ""
		submitted = true
		const quoted = 'printf "%s\\n" "$2" | '
		const script = needsUser
			? 'nmcli connection delete id "$0" >/dev/null 2>&1; nmcli connection add type wifi con-name "$0" ssid "$0" wifi-sec.key-mgmt wpa-eap 802-1x.eap peap 802-1x.phase2-auth mschapv2 802-1x.identity "$1" && ' + quoted + 'nmcli --ask connection up id "$0"'
			: 'if nmcli -g name connection show id "$0" >/dev/null 2>&1; then ' + quoted + 'nmcli --ask connection up id "$0"; else ' + quoted + 'nmcli --ask device wifi connect "$0"; fi'
		run(["sh", "-c", script, network.name, user, password])
	}

	Connections {
		target: panel.attempt

		function onConnectionFailed(reason) {
			if (panel.pending === null)
				panel.pending = panel.attempt
			panel.promptError = panel.submitted ? "Could not connect, check the details" : ""
		}

		function onConnectedChanged() {
			if (panel.attempt !== null && panel.attempt.connected) {
				panel.pending = null
				panel.promptError = ""
				panel.submitted = false
			}
		}
	}

	onPendingChanged: {
		if (pending !== null)
			Qt.callLater(() => networkPopover.focusPrompt())
	}

	function run(command) {
		Quickshell.execDetached(command)
	}

	function cycleProfile() {
		const order = [PowerProfile.PowerSaver, PowerProfile.Balanced]
		if (PowerProfiles.hasPerformanceProfile)
			order.push(PowerProfile.Performance)
		PowerProfiles.profile = order[(order.indexOf(PowerProfiles.profile) + 1) % order.length]
	}

	PwObjectTracker { objects: panel.sinks }

	Connections {
		target: panel.shell

		function onPanelViewChanged() {
			panel.view = panel.shell.panelView
		}
	}

	Process {
		id: brightnessRead
		command: ["brightnessctl", "-m"]
		stdout: StdioCollector {
			onStreamFinished: {
				const fields = text.trim().split(",")
				if (fields.length >= 5)
					panel.brightness = parseInt(fields[3]) / 100
			}
		}
	}

	Timer {
		id: brightnessWrite
		interval: 60
		onTriggered: panel.run(["brightnessctl", "-q", "set", Math.max(1, Math.round(panel.brightness * 100)) + "%"])
	}

	component RoundButton: Rectangle {
		id: button

		property string icon
		property string inner
		property bool active: false
		signal clicked()

		width: 40
		height: 40
		radius: 20
		color: active ? colors.primary : area.containsMouse ? Qt.lighter(colors.surfaceHigh, 1.25) : colors.surfaceHigh

		Text {
			anchors.centerIn: parent
			text: button.icon
			color: button.active ? colors.primaryText : colors.primary
			font.family: "FiraMono Nerd Font"
			font.pixelSize: 16
		}

		Text {
			visible: button.inner !== ""
			anchors.centerIn: parent
			anchors.verticalCenterOffset: -1.5
			text: button.inner
			color: button.active ? colors.primaryText : colors.primary
			font.family: "FiraMono Nerd Font"
			font.pixelSize: 8
		}

		MouseArea {
			id: area
			anchors.fill: parent
			hoverEnabled: true
			onClicked: button.clicked()
		}
	}

	component MenuItem: Rectangle {
		id: item

		property string icon
		property string title
		property string subtitle
		property bool active: false
		signal clicked()

		height: subtitle !== "" ? 48 : 40
		radius: 10
		color: rowArea.containsMouse ? Qt.alpha(colors.text, 0.08) : "transparent"

		Row {
			anchors.verticalCenter: parent.verticalCenter
			anchors.left: parent.left
			anchors.leftMargin: 12
			anchors.right: parent.right
			anchors.rightMargin: 12
			spacing: 12

			Text {
				visible: item.icon !== ""
				text: item.icon
				color: item.active ? colors.primary : colors.textDim
				font.family: "FiraMono Nerd Font"
				font.pixelSize: 16
				anchors.verticalCenter: parent.verticalCenter
			}

			Column {
				anchors.verticalCenter: parent.verticalCenter
				width: parent.width - (item.icon !== "" ? 40 : 0)

				Text {
					text: item.title
					color: item.active ? colors.primary : colors.text
					font.family: assets.font
					font.pixelSize: 13
					font.weight: item.active ? Font.DemiBold : Font.Normal
					elide: Text.ElideMiddle
					width: parent.width
				}
				Text {
					visible: item.subtitle !== ""
					text: item.subtitle
					color: colors.textDim
					font.family: assets.font
					font.pixelSize: 11
					elide: Text.ElideRight
					width: parent.width
				}
			}
		}

		MouseArea {
			id: rowArea
			anchors.fill: parent
			hoverEnabled: true
			onClicked: item.clicked()
		}
	}

	component Popover: Rectangle {
		id: popover

		function focusPrompt() {
			(panel.needsUser ? userField : passwordField).focusInput()
		}

		height: popColumn.implicitHeight + 28
		radius: 14
		color: colors.surface
		border.width: 1
		border.color: Qt.alpha(colors.outline, 0.3)

		Column {
			id: popColumn
			x: 14
			y: 14
			width: parent.width - 28
			spacing: 8

			Column {
				visible: panel.view === "power"
				width: parent.width

				MenuItem {
					width: parent.width
					title: "Suspend"
					onClicked: panel.run(["systemctl", "suspend"])
				}
				MenuItem {
					width: parent.width
					title: "Restart"
					onClicked: panel.run(["systemctl", "reboot"])
				}
				MenuItem {
					width: parent.width
					title: "Power Off"
					onClicked: panel.run(["systemctl", "poweroff"])
				}
				Rectangle {
					width: parent.width - 24
					x: 12
					height: 1
					color: Qt.alpha(colors.text, 0.12)
				}
				MenuItem {
					width: parent.width
					title: "Log Out"
					onClicked: panel.run(["hyprctl", "dispatch", "hl.dsp.exit()"])
				}
			}

			Item {
				visible: panel.view !== "power" && panel.pending === null && panel.loading
				width: parent.width
				height: 40

				Row {
					anchors.verticalCenter: parent.verticalCenter
					anchors.left: parent.left
					anchors.leftMargin: 12
					spacing: 12

					Item {
						width: 16
						height: 16
						anchors.verticalCenter: parent.verticalCenter

						Spinner {
							anchors.centerIn: parent
						}
					}

					Text {
						anchors.verticalCenter: parent.verticalCenter
						text: "Loading…"
						color: colors.textDim
						font.family: assets.font
						font.pixelSize: 13
					}
				}
			}

			ListView {
				id: list

				visible: panel.view !== "power" && panel.pending === null && !panel.loading
				width: parent.width
				height: Math.min(contentHeight, 260)
				clip: true
				model: panel.listItems
				boundsBehavior: Flickable.DragOverBounds
				onDragEnded: if (contentY < -70) panel.refresh()

				WheelHandler {
					id: pull

					property real pulled: 0

					blocking: false
					acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
					onWheel: event => {
						if (event.angleDelta.y > 0 && list.atYBeginning) {
							pulled += event.angleDelta.y
							pullReset.restart()
							if (pulled >= 360) {
								pulled = 0
								panel.refresh()
							}
						} else {
							pulled = 0
						}
					}
				}

				Timer {
					id: pullReset
					interval: 700
					onTriggered: pull.pulled = 0
				}

				delegate: MenuItem {
					required property var modelData
					width: ListView.view.width
					icon: String.fromCodePoint(modelData.icon)
					title: modelData.title
					subtitle: modelData.subtitle
					active: modelData.active
					onClicked: panel.activate(modelData)
				}
			}

		Column {
			visible: panel.pending !== null
			width: parent.width
			spacing: 10

			Text {
				text: panel.pending === null ? "" : panel.pending.name
				color: colors.primary
				font.family: assets.font
				font.pixelSize: 13
				font.weight: Font.DemiBold
				elide: Text.ElideRight
				width: parent.width
			}

			Field {
				id: userField
				visible: panel.needsUser
				width: parent.width
				placeholder: "Username"
				onAccepted: passwordField.focusInput()
				onCancelled: panel.pending = null
			}

			Field {
				id: passwordField
				width: parent.width
				placeholder: "Password"
				secret: true
				onAccepted: panel.submit(userField.text, text)
				onCancelled: panel.pending = null
			}

			Text {
				visible: panel.promptError !== ""
				text: panel.promptError
				color: colors.error
				font.family: assets.font
				font.pixelSize: 12
			}

			Tile {
				width: parent.width
				height: 44
				active: true
				icon: String.fromCodePoint(0xF1EB)
				title: "Connect"
				onClicked: panel.submit(userField.text, passwordField.text)
			}
		}


			Text {
				visible: panel.view !== "power" && panel.pending === null && !panel.loading && panel.listItems.length === 0
				text: "Nothing to show"
				color: colors.textDim
				font.family: assets.font
				font.pixelSize: 12
			}
		}
	}

	MouseArea {
		anchors.fill: parent
		onClicked: mouse => {
			if (panel.hoverMode && panel.onTab(Qt.point(mouse.x, mouse.y)))
				panel.stickRequested()
			else
				panel.dismissed()
		}
	}

	NotifCenter {
		id: centerCard
		shell: panel.shell
		visible: panel.centerOpen
		focus: true
		onDismissed: panel.dismissed()
	}

	Rectangle {
		id: card

		visible: panel.open
		x: parent.width - width - assets.gap
		y: 40
		width: 400
		height: column.implicitHeight + 32
		radius: 14
		color: Qt.alpha(colors.background, assets.opacity)
		border.width: 1
		border.color: Qt.alpha(colors.outline, 0.3)

		focus: true
		Keys.onEscapePressed: {
			if (panel.view !== "main")
				panel.closeView()
			else
				panel.dismissed()
		}

		MouseArea {
			anchors.fill: parent
		}

		Column {
			id: column
			x: 16
			y: 16
			width: parent.width - 32
			spacing: 14

			Item {
				width: parent.width
				height: 40

				Rectangle {
					height: 40
					radius: 20
					color: colors.surfaceHigh
					width: chip.implicitWidth + 28
					visible: panel.battery !== null && panel.battery.percentage > 0

					Row {
						id: chip
						anchors.centerIn: parent
						spacing: 8

						BatteryIcon {
							percentage: panel.battery === null ? 0 : panel.battery.percentage
							charging: panel.shell.charging
							anchors.verticalCenter: parent.verticalCenter
						}
						Text {
							text: (panel.battery === null ? 0 : Math.round(panel.battery.percentage * 100)) + " %"
							color: colors.text
							font.family: assets.font
							font.pixelSize: 13
							font.weight: Font.DemiBold
							anchors.verticalCenter: parent.verticalCenter
						}
					}
				}

				Row {
					anchors.right: parent.right
					spacing: 10

					RoundButton {
						icon: String.fromCodePoint(panel.shell.micMuted ? 0xF036D : 0xF036C)
						active: panel.shell.micMuted
						onClicked: panel.shell.toggleMic()
					}
					RoundButton {
						icon: String.fromCodePoint(0xF037A)
						onClicked: {
							panel.dismissed()
							panel.shell.openDisplay()
						}
					}
					RoundButton {
						icon: String.fromCodePoint(0xF0379)
						inner: String.fromCodePoint(0xF0100)
						onClicked: {
							panel.dismissed()
							panel.run(["sh", "-c", "sleep 0.4; " + assets.hyprshot + " -z -m region"])
						}
					}
					RoundButton {
						icon: String.fromCodePoint(0xF011)
						onClicked: panel.view = panel.view === "power" ? "main" : "power"
					}
				}
			}

			Popover {
				visible: panel.view === "power"
				width: parent.width
			}

			Dimmed {
				width: parent.width
				visible: panel.audio !== null
				dimmed: panel.view !== "main" && panel.view !== "sound"
				onClicked: panel.closeView()

					SliderRow {
						width: parent.width
						expandable: true
						expanded: panel.view === "sound"
						onExpand: panel.view = panel.view === "sound" ? "main" : "sound"
						readonly property real level: panel.audio === null || panel.audio.muted ? 0 : panel.audio.volume
						icon: String.fromCodePoint(panel.audio !== null && panel.audio.muted ? 0xF075F : level < 0.34 ? 0xF057F : level < 0.67 ? 0xF0580 : 0xF057E)
						value: panel.audio === null ? 0 : panel.audio.volume
						onMoved: v => { if (panel.audio !== null) { panel.audio.volume = v; popTimer.restart() } }
						onIconClicked: { if (panel.audio !== null) panel.audio.muted = !panel.audio.muted }
					}
			}

			Popover {
				visible: panel.view === "sound"
				width: parent.width
			}

			Dimmed {
				width: parent.width
				dimmed: panel.view !== "main"
				onClicked: panel.closeView()

					SliderRow {
						width: parent.width
						icon: String.fromCodePoint(0xF185)
						value: panel.brightness
						onMoved: v => {
							panel.brightness = v
							brightnessWrite.restart()
						}
					}
			}

			Grid {
				width: parent.width
				columns: 2
				columnSpacing: 12

				Dimmed {
					width: (parent.width - 12) / 2
					dimmed: panel.view !== "main" && panel.view !== "wifi"
					onClicked: panel.closeView()

					Tile {
						width: parent.width
						icon: String.fromCodePoint(0xF1EB)
						title: "Wi-Fi"
						expandable: true
						expanded: panel.view === "wifi"
						onExpand: panel.view = panel.view === "wifi" ? "main" : "wifi"
						subtitle: !panel.shell.wifiRadio ? "Off" : panel.wifiNetwork ? panel.wifiNetwork.name : "Not connected"
						active: panel.shell.wifiRadio
						onClicked: panel.run(["nmcli", "radio", "wifi", panel.shell.wifiRadio ? "off" : "on"])
					}
				}

				Dimmed {
					width: (parent.width - 12) / 2
					dimmed: panel.view !== "main" && panel.view !== "bluetooth"
					onClicked: panel.closeView()

					Tile {
						width: parent.width
						icon: String.fromCodePoint(0xF294)
						title: "Bluetooth"
						expandable: true
						expanded: panel.view === "bluetooth"
						onExpand: panel.view = panel.view === "bluetooth" ? "main" : "bluetooth"
						subtitle: panel.adapter === null || !panel.adapter.enabled ? "Off" : panel.bluetoothDevice ? panel.bluetoothDevice.name : "On"
						active: panel.adapter !== null && panel.adapter.enabled
						onClicked: { if (panel.adapter !== null) panel.adapter.enabled = !panel.adapter.enabled }
					}
				}
			}

			Popover {
				id: networkPopover
				visible: panel.view === "wifi" || panel.view === "bluetooth"
				width: parent.width
			}

			Dimmed {
				width: parent.width
				dimmed: panel.view !== "main"
				onClicked: panel.closeView()

					Grid {
						width: parent.width
						columns: 2
						columnSpacing: 12
						rowSpacing: 12

						Tile {
							width: (parent.width - 12) / 2
							icon: String.fromCodePoint(panel.shell.profileIcon)
							title: "Power Mode"
							subtitle: PowerProfiles.profile === PowerProfile.PowerSaver ? "Power Saver" : PowerProfiles.profile === PowerProfile.Performance ? "Performance" : "Balanced"
							active: PowerProfiles.profile !== PowerProfile.Balanced
							onClicked: panel.cycleProfile()
						}
						Tile {
							width: (parent.width - 12) / 2
							icon: String.fromCodePoint(0xF186)
							title: "Night Light"
							active: panel.shell.nightLight
							onClicked: panel.shell.toggleNightLight()
						}
						Tile {
							width: (parent.width - 12) / 2
							icon: String.fromCodePoint(0xF11C)
							title: "Keyboard"
							subtitle: panel.shell.layout
							active: panel.shell.oskOpen
							onClicked: {
								panel.shell.toggleOsk(panel.screen.name)
								panel.dismissed()
							}
						}
						Tile {
							width: (parent.width - 12) / 2
							icon: String.fromCodePoint(0xF072)
							title: "Airplane Mode"
							active: panel.shell.airplane
							onClicked: {
								const on = panel.shell.airplane
								panel.run(["nmcli", "radio", "all", on ? "on" : "off"])
								if (panel.adapter !== null)
									panel.adapter.enabled = on
							}
						}
					}
			}

		}

	}
}
