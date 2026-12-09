import QtQuick
import QtQuick.Effects

Item {
	id: icon

	Colors { id: colors }

	property real percentage: 0
	property bool charging: false
	property color color: colors.primary
	property int pixelSize: 17

	readonly property int level: Math.min(10, Math.floor(percentage * 10))
	readonly property var icons: [0xF008E, 0xF007A, 0xF007B, 0xF007C, 0xF007D, 0xF007E, 0xF007F, 0xF0080, 0xF0081, 0xF0082, 0xF0079]

	width: cell.implicitWidth
	height: cell.implicitHeight

	Text {
		id: cell
		visible: false
		text: String.fromCodePoint(icon.icons[icon.level])
		color: icon.color
		font.family: "FiraMono Nerd Font"
		font.pixelSize: icon.pixelSize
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
		maskEnabled: icon.charging
		maskSource: hole
		maskInverted: true
	}
}
