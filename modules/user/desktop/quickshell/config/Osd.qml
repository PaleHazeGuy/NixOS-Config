import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

Scope {
	id: root

	Colors { id: colors }
	Assets { id: assets }

	property bool shown: false
	property string screenName: ""
	property string icon: ""
	property string label: ""
	property int level: 255

	IpcHandler {
		target: "osd"

		function popup(icon: int, text: string, level: int): void {
			const monitor = Hyprland.focusedMonitor
			root.screenName = monitor !== null ? monitor.name : Quickshell.screens[0].name
			root.icon = String.fromCodePoint(icon)
			root.label = text
			root.level = level
			root.shown = true
			hide.restart()
		}
	}

	Timer {
		id: hide
		interval: 1500
		onTriggered: root.shown = false
	}

	Variants {
		model: Quickshell.screens

		PanelWindow {
			required property var modelData
			screen: modelData
			visible: root.screenName === modelData.name && (root.shown || pill.opacity > 0)
			color: "transparent"
			anchors { bottom: true }
			margins.bottom: 80
			implicitWidth: 320
			implicitHeight: 64
			exclusionMode: ExclusionMode.Ignore
			WlrLayershell.layer: WlrLayer.Overlay
			mask: Region {}

			Rectangle {
				id: pill
				anchors.fill: parent
				radius: height / 2
				color: Qt.alpha(colors.background, assets.opacity)
				border.width: 1
				border.color: Qt.alpha(colors.outline, 0.3)
				opacity: root.shown ? 1 : 0

				Behavior on opacity { NumberAnimation { duration: 150 } }

				Row {
					x: 14
					anchors.verticalCenter: parent.verticalCenter
					spacing: 12

					Rectangle {
						width: 38
						height: 38
						radius: 19
						color: Qt.lighter(colors.surfaceHigh, 1.5)

						Text {
							anchors.centerIn: parent
							text: root.icon
							color: colors.primary
							font.family: "FiraMono Nerd Font"
							font.pixelSize: 17
						}
					}

					Column {
						anchors.verticalCenter: parent.verticalCenter
						width: pill.width - 76
						spacing: 7

						Text {
							font.family: assets.font
							text: root.label
							color: colors.text
							font.pixelSize: 13
							font.weight: Font.DemiBold
						}

						Rectangle {
							visible: root.level <= 100
							width: parent.width
							height: 6
							radius: 3
							color: colors.surfaceHigh

							Rectangle {
								width: parent.width * Math.max(0, Math.min(root.level, 100)) / 100
								height: parent.height
								radius: parent.radius
								color: colors.primary
							}
						}
					}
				}
			}
		}
	}
}
