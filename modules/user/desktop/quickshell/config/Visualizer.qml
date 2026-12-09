import QtQuick

Row {
	id: viz

	property color color: "white"
	property bool active: false
	readonly property var peaks: [13, 9, 12, 7]

	spacing: 2
	height: 14

	Repeater {
		model: 4

		Rectangle {
			required property int index

			width: 2.5
			height: 4
			radius: 1.25
			color: viz.color
			anchors.bottom: parent.bottom

			SequentialAnimation on height {
				running: viz.active
				loops: Animation.Infinite

				NumberAnimation { to: viz.peaks[index]; duration: 260 + index * 90; easing.type: Easing.InOutSine }
				NumberAnimation { to: 4; duration: 300 + index * 70; easing.type: Easing.InOutSine }
			}
		}
	}
}
