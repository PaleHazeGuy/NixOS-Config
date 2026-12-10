import QtQuick

Item {
	id: key

	Colors { id: colors }
	Assets { id: assets }

	property string label
	property string hint
	property bool blank: false
	property bool dark: false
	property bool lit: false
	property bool repeat: false
	property bool compact: false
	property bool physical: false
	signal tapped()

	readonly property bool down: area.pressed
	readonly property bool on: lit || down || physical

	visible: true

	Rectangle {
		visible: !key.blank
		anchors.fill: parent
		anchors.topMargin: 2
		radius: 8
		color: Qt.darker(face.color, 1.5)
	}

	Rectangle {
		id: face
		visible: !key.blank
		anchors.fill: parent
		anchors.bottomMargin: 2
		radius: 8
		color: key.on ? colors.primary : key.dark ? colors.surface : colors.surfaceHigh

		Column {
			anchors.centerIn: parent
			spacing: 0

			Text {
				visible: key.hint !== ""
				anchors.horizontalCenter: parent.horizontalCenter
				text: key.hint
				font.family: assets.font
				font.pixelSize: 12
				color: key.on ? colors.primaryText : colors.textDim
			}

			Text {
				anchors.horizontalCenter: parent.horizontalCenter
				text: key.label
				font.family: assets.font
				font.pixelSize: key.compact || key.label.length > 2 ? 13 : 17
				font.weight: assets.weight(key.label, true)
				color: key.on ? colors.primaryText : colors.text
			}
		}
	}

	Timer {
		id: delay
		interval: 400
		onTriggered: loop.start()
	}

	Timer {
		id: loop
		interval: 55
		repeat: true
		onTriggered: key.tapped()
	}

	MouseArea {
		id: area
		anchors.fill: parent
		enabled: !key.blank
		onPressed: {
			key.tapped()
			if (key.repeat)
				delay.start()
		}
		onReleased: {
			delay.stop()
			loop.stop()
		}
		onCanceled: {
			delay.stop()
			loop.stop()
		}
	}
}
