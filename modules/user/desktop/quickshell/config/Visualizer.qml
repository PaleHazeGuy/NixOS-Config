import QtQuick

Row {
	id: viz

	property color color: "white"
	property var levels: [0, 0, 0, 0]

	spacing: 2
	height: 14

	Repeater {
		model: 4

		Rectangle {
			required property int index

			width: 2.5
			height: 3 + (viz.height - 3) * Math.pow(viz.levels[index], 1.5)
			radius: 1.25
			color: viz.color
			anchors.bottom: parent.bottom

			Behavior on height { NumberAnimation { duration: 70 } }
		}
	}
}
