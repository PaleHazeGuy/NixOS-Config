import Quickshell
import Quickshell.Hyprland
import QtQuick

Scope {
	Colors { id: colors }
	SystemClock { id: clock; precision: SystemClock.Minutes }

	Variants {
		model: Quickshell.screens

		PanelWindow {
			required property var modelData
			screen: modelData
			anchors { top: true; left: true; right: true }
			implicitHeight: 32
			color: colors.background

			Row {
				anchors.left: parent.left
				anchors.leftMargin: 8
				anchors.verticalCenter: parent.verticalCenter
				spacing: 4

				Repeater {
					model: Hyprland.workspaces

					Rectangle {
						required property var modelData
						width: 24
						height: 20
						radius: 6
						color: modelData.focused ? colors.primary : colors.surface

						Text {
							anchors.centerIn: parent
							text: parent.modelData.id
							color: parent.modelData.focused ? colors.primaryText : colors.text
						}

						MouseArea {
							anchors.fill: parent
							onClicked: parent.modelData.activate()
						}
					}
				}
			}

			Text {
				anchors.centerIn: parent
				text: Qt.formatDateTime(clock.date, "ddd d MMM  HH:mm")
				color: colors.text
			}
		}
	}
}
