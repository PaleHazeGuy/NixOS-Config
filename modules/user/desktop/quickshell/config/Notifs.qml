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

	readonly property var history: server.trackedNotifications
	readonly property var toasts: popups.filter(n => history.values.indexOf(n) >= 0)

	function drop(n) {
		popups = popups.filter(x => x !== n)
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
			root.popups = root.popups.concat([n])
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
			implicitWidth: 380
			implicitHeight: Math.max(stack.implicitHeight, 1)
			exclusionMode: ExclusionMode.Ignore
			WlrLayershell.layer: WlrLayer.Overlay
			mask: Region { item: stack }

			Column {
				id: stack
				width: parent.width
				spacing: 8

				Repeater {
					model: root.toasts

					NotifCard {
						id: toast
						required property var modelData

						width: stack.width
						notification: modelData
						received: root.times[modelData.id] || Date.now()

						Timer {
							interval: toast.modelData.expireTimeout > 0 ? toast.modelData.expireTimeout * 1000 : 6000
							running: toast.modelData.urgency !== NotificationUrgency.Critical && !toast.hovered
							onTriggered: root.drop(toast.modelData)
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
