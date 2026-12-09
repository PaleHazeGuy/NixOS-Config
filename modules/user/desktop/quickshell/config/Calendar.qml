import QtQuick

Item {
	id: calendar

	Colors { id: colors }
	Assets { id: assets }

	property date shown: new Date()
	readonly property date today: new Date()
	readonly property int offset: (new Date(shown.getFullYear(), shown.getMonth(), 1).getDay() + 6) % 7

	implicitHeight: column.implicitHeight

	Column {
		id: column
		width: parent.width
		spacing: 8

		Item {
			width: parent.width
			height: 28

			Text {
				anchors.centerIn: parent
				font.family: assets.font
				text: Qt.locale().monthName(calendar.shown.getMonth()).toLowerCase()
				color: colors.text
				font.pixelSize: 13
				font.weight: Font.DemiBold
			}

			Repeater {
				model: [{ glyph: 0xF0141, step: -1, left: true }, { glyph: 0xF0142, step: 1, left: false }]

				Item {
					required property var modelData
					width: 28
					height: 28
					x: modelData.left ? 0 : parent.width - width

					Text {
						anchors.centerIn: parent
						text: String.fromCodePoint(modelData.glyph)
						color: arrowArea.containsMouse ? colors.primary : colors.text
						font.family: "FiraMono Nerd Font"
						font.pixelSize: 16
					}

					MouseArea {
						id: arrowArea
						anchors.fill: parent
						hoverEnabled: true
						onClicked: calendar.shown = new Date(calendar.shown.getFullYear(), calendar.shown.getMonth() + modelData.step, 1)
					}
				}
			}
		}

		Grid {
			columns: 7
			width: parent.width
			rowSpacing: 4

			Repeater {
				model: 7

				Text {
					required property int index
					width: column.width / 7
					horizontalAlignment: Text.AlignHCenter
					font.family: assets.font
					text: Qt.locale().dayName((index + 1) % 7, Locale.NarrowFormat).toUpperCase()
					color: colors.textDim
					font.pixelSize: 11
				}
			}

			Repeater {
				model: 42

				Item {
					id: cell
					required property int index

					readonly property date day: new Date(calendar.shown.getFullYear(), calendar.shown.getMonth(), 1 - calendar.offset + index)
					readonly property bool inMonth: day.getMonth() === calendar.shown.getMonth()
					readonly property bool isToday: day.toDateString() === calendar.today.toDateString()

					width: column.width / 7
					height: 34

					Rectangle {
						visible: cell.isToday
						anchors.centerIn: parent
						width: 30
						height: 30
						radius: 15
						color: colors.primary
					}

					Text {
						anchors.centerIn: parent
						font.family: assets.font
						text: cell.day.getDate()
						color: cell.isToday ? colors.primaryText : cell.inMonth ? colors.text : Qt.alpha(colors.textDim, 0.45)
						font.pixelSize: 13
					}
				}
			}
		}
	}
}
