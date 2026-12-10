import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Notifications
import QtQuick

Scope {
	id: root

	Colors { id: colors }
	Assets { id: assets }

	property bool dnd: false
	property bool suppressed: false
	property string screenName: ""
	property var times: ({})
	property var popups: []
	readonly property int maxPopups: 4
	property var deadlines: ({})

	readonly property var history: server.trackedNotifications
	readonly property var toasts: popups.filter(n => history.values.indexOf(n) >= 0)

	function drop(n) {
		popups = popups.filter(x => x !== n)
	}

	function touch(id) {
		deadlines[id] = Date.now() + 3000
	}

	Timer {
		interval: 250
		repeat: true
		running: root.popups.length > 0
		onTriggered: {
			const now = Date.now()
			const alive = root.popups.filter(n => !(root.deadlines[n.id] <= now))
			if (alive.length !== root.popups.length)
				root.popups = alive
		}
	}

	function clear() {
		history.values.slice().forEach(n => n.dismiss())
		popups = []
	}

	NotificationServer {
		id: server
		keepOnReload: true
		actionsSupported: true
		bodySupported: true
		bodyMarkupSupported: true
		imageSupported: true
		persistenceSupported: true

		onNotification: n => {
			n.tracked = true
			const stamps = Object.assign({}, root.times)
			stamps[n.id] = Date.now()
			root.times = stamps
			if (root.dnd && n.urgency !== NotificationUrgency.Critical)
				return
			const monitor = Hyprland.focusedMonitor
			root.screenName = monitor !== null ? monitor.name : Quickshell.screens[0].name
			if (n.urgency !== NotificationUrgency.Critical && n.expireTimeout !== 0)
				root.deadlines[n.id] = Date.now() + (n.expireTimeout > 0 ? n.expireTimeout : 6000)
			root.popups = root.popups.concat([n]).slice(-root.maxPopups)
		}
	}

	Variants {
		model: Quickshell.screens

		PanelWindow {
			required property var modelData
			screen: modelData
			visible: root.screenName === modelData.name && root.toasts.length > 0 && !root.suppressed
			color: "transparent"
			anchors { top: true }
			margins.top: 48
			implicitWidth: 380 * assets.notifScale
			implicitHeight: Math.max(stack.implicitHeight * assets.notifScale, 1)
			exclusionMode: ExclusionMode.Ignore
			WlrLayershell.layer: WlrLayer.Overlay
			mask: Region { item: holder }

			Item {
				id: holder
				width: parent.width
				height: stack.implicitHeight * assets.notifScale

				Column {
					id: stack
					width: 380
					spacing: 8
					scale: assets.notifScale
					transformOrigin: Item.TopLeft

					Repeater {
						model: root.toasts

						NotifCard {
							id: toast
							required property var modelData

							width: stack.width
							onBar: true
							notification: modelData
							received: root.times[modelData.id] || Date.now()

							Timer {
								interval: 500
								repeat: true
								running: toast.hovered && root.deadlines[toast.modelData.id] !== undefined
								onTriggered: root.touch(toast.modelData.id)
							}

							onDismissed: {
								root.drop(modelData)
								modelData.dismiss()
							}
						}
					}
				}
			}
		}
	}
}
