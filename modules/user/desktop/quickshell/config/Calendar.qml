import Quickshell
import Quickshell.Io
import QtQuick

Item {
	id: calendar

	Colors { id: colors }
	Assets { id: assets }

	property date shown: new Date()
	property date selected: new Date()
	property var events: ({})
	property string status: ""
	readonly property date today: new Date()
	readonly property int offset: (new Date(shown.getFullYear(), shown.getMonth(), 1).getDay() + 6) % 7
	readonly property var picked: events[Qt.formatDate(selected, "yyyy-MM-dd")] || []

	function load() {
		const first = new Date(shown.getFullYear(), shown.getMonth(), 1 - offset)
		const last = new Date(first.getFullYear(), first.getMonth(), first.getDate() + 41)
		fetcher.command = [assets.gcalEvents, assets.gcalLink, Qt.formatDate(first, "yyyy-MM-dd"), Qt.formatDate(last, "yyyy-MM-dd")]
		fetcher.running = true
	}

	onShownChanged: load()
	Component.onCompleted: load()

	Timer {
		interval: 600000
		running: true
		repeat: true
		onTriggered: calendar.load()
	}

	Process {
		id: fetcher
		stdout: StdioCollector {
			onStreamFinished: {
				let data
				try {
					data = JSON.parse(text)
				} catch (e) {
					return
				}
				if (!Array.isArray(data)) {
					calendar.events = ({})
					calendar.status = data.error === "no link" ? "link" : "offline"
					return
				}
				const byDay = {}
				for (const item of data)
					(byDay[item.date] = byDay[item.date] || []).push(item)
				calendar.events = byDay
				calendar.status = ""
			}
		}
	}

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
					readonly property bool isSelected: day.toDateString() === calendar.selected.toDateString()
					readonly property bool hasEvents: calendar.events[Qt.formatDate(day, "yyyy-MM-dd")] !== undefined

					width: column.width / 7
					height: 34

					Rectangle {
						visible: cell.isToday || cell.isSelected
						anchors.centerIn: parent
						width: 30
						height: 30
						radius: 15
						color: cell.isToday ? colors.primary : "transparent"
						border.width: cell.isToday ? 0 : 1
						border.color: colors.primary
					}

					Rectangle {
						visible: cell.hasEvents
						anchors.horizontalCenter: parent.horizontalCenter
						anchors.bottom: parent.bottom
						anchors.bottomMargin: 1
						width: 4
						height: 4
						radius: 2
						color: cell.isToday ? colors.primaryText : colors.primary
					}

					Text {
						anchors.centerIn: parent
						font.family: assets.font
						text: cell.day.getDate()
						color: cell.isToday ? colors.primaryText : cell.inMonth ? colors.text : Qt.alpha(colors.textDim, 0.45)
						font.pixelSize: 13
					}

					MouseArea {
						anchors.fill: parent
						onClicked: calendar.selected = cell.day
					}
				}
			}
		}

		Rectangle {
			width: parent.width
			height: 1
			color: Qt.alpha(colors.outline, 0.3)
		}

		Text {
			visible: calendar.status !== ""
			width: parent.width
			wrapMode: Text.Wrap
			font.family: assets.font
			text: calendar.status === "link" ? "set main-user.Google.Calendar in secrets" : "calendar offline"
			color: colors.textDim
			font.pixelSize: 11
		}

		Text {
			visible: calendar.status === "" && calendar.picked.length === 0
			font.family: assets.font
			text: "nothing on " + Qt.formatDate(calendar.selected, "d MMM")
			color: colors.textDim
			font.pixelSize: 12
		}

		Repeater {
			model: calendar.picked.slice(0, 4)

			Row {
				required property var modelData
				width: column.width
				spacing: 10

				Text {
					width: 44
					font.family: assets.font
					text: modelData.allDay ? "all day" : modelData.start
					color: colors.textDim
					font.pixelSize: 11
					anchors.verticalCenter: parent.verticalCenter
				}

				Text {
					width: parent.width - 54
					font.family: assets.font
					text: modelData.title
					color: colors.text
					font.pixelSize: 12
					font.weight: assets.weight(modelData.title, true)
					elide: Text.ElideRight
					anchors.verticalCenter: parent.verticalCenter
				}
			}
		}

		Text {
			visible: calendar.picked.length > 4
			font.family: assets.font
			text: "+" + (calendar.picked.length - 4) + " more"
			color: colors.textDim
			font.pixelSize: 11
		}
	}
}
