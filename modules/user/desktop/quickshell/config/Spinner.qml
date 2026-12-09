import QtQuick

Item {
	id: spinner

	Colors { id: colors }

	property color color: colors.primary

	width: 16
	height: 16

	Rectangle {
		anchors.fill: parent
		radius: width / 2
		color: "transparent"
		border.width: 2
		border.color: Qt.alpha(spinner.color, 0.25)
	}

	Item {
		anchors.fill: parent

		RotationAnimator on rotation {
			from: 0
			to: 360
			duration: 900
			loops: Animation.Infinite
			running: spinner.visible
		}

		Rectangle {
			x: parent.width / 2 - 2.5
			y: -1.5
			width: 5
			height: 5
			radius: 2.5
			color: spinner.color
		}
	}
}
