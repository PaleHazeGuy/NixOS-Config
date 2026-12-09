import QtQuick

Rectangle {
	id: center

	Colors { id: colors }
	Assets { id: assets }

	required property var shell
	readonly property var notifs: shell.notifs
	readonly property var cards: notifs.history.values.slice().reverse()
	property real now: Date.now()
	signal dismissed()

	x: (parent.width - width) / 2
	y: 40
	width: 780
	height: body.implicitHeight + 32
	radius: 14
	color: Qt.alpha(colors.background, assets.opacity)
	border.width: 1
	border.color: Qt.alpha(colors.outline, 0.3)

	Keys.onEscapePressed: center.dismissed()

	Timer {
		interval: 30000
		running: center.visible
		repeat: true
		onTriggered: center.now = Date.now()
	}

	onVisibleChanged: {
		if (visible)
			now = Date.now()
	}

	MouseArea {
		anchors.fill: parent
	}

	Row {
		id: body
		x: 16
		y: 16
		width: parent.width - 32
		spacing: 16

		Column {
			id: left
			width: 400
			spacing: 10

			Item {
				width: parent.width
				height: 36

				Row {
					spacing: 10
					anchors.verticalCenter: parent.verticalCenter

					Text {
						anchors.verticalCenter: parent.verticalCenter
						font.family: assets.font
						text: "Do Not Disturb"
						color: colors.text
						font.pixelSize: 13
					}

					Rectangle {
						width: 46
						height: 26
						radius: 13
						anchors.verticalCenter: parent.verticalCenter
						color: center.notifs.dnd ? colors.primary : colors.surfaceHigh

						Rectangle {
							width: 20
							height: 20
							radius: 10
							y: 3
							x: center.notifs.dnd ? parent.width - width - 3 : 3
							color: center.notifs.dnd ? colors.primaryText : colors.textDim

							Behavior on x { NumberAnimation { duration: 120 } }
						}

						MouseArea {
							anchors.fill: parent
							onClicked: center.notifs.dnd = !center.notifs.dnd
						}
					}
				}

				Rectangle {
					anchors.right: parent.right
					anchors.verticalCenter: parent.verticalCenter
					width: clearLabel.implicitWidth + 32
					height: 32
					radius: 16
					color: clearArea.containsMouse ? Qt.lighter(colors.surfaceHigh, 1.3) : colors.surfaceHigh
					opacity: center.cards.length > 0 ? 1 : 0.4

					Text {
						id: clearLabel
						anchors.centerIn: parent
						font.family: assets.font
						text: "Clear"
						color: colors.text
						font.pixelSize: 13
					}

					MouseArea {
						id: clearArea
						anchors.fill: parent
						hoverEnabled: true
						onClicked: center.notifs.clear()
					}
				}
			}

			MprisCard {
				width: parent.width
				media: center.shell.media
			}

			Flickable {
				width: parent.width
				height: Math.min(Math.max(list.implicitHeight, 60), 420)
				contentHeight: list.implicitHeight
				clip: true
				boundsBehavior: Flickable.StopAtBounds

				Column {
					id: list
					width: parent.width
					spacing: 8

					Text {
						visible: center.cards.length === 0
						width: parent.width
						height: 60
						horizontalAlignment: Text.AlignHCenter
						verticalAlignment: Text.AlignVCenter
						font.family: assets.font
						text: "No Notifications"
						color: colors.textDim
						font.pixelSize: 13
					}

					Repeater {
						model: center.cards

						NotifCard {
							required property var modelData
							width: list.width
							notification: modelData
							received: center.notifs.times[modelData.id] || center.now
							now: center.now
							onDismissed: modelData.dismiss()
						}
					}
				}
			}
		}

		Rectangle {
			width: 1
			height: left.implicitHeight
			color: Qt.alpha(colors.outline, 0.3)
		}

		Column {
			width: body.width - left.width - 1 - body.spacing * 2
			spacing: 12

			Column {
				Text {
					font.family: assets.font
					text: Qt.formatDate(new Date(), "dddd")
					color: colors.textDim
					font.pixelSize: 14
				}

				Text {
					font.family: assets.font
					text: Qt.formatDate(new Date(), "d MMMM yyyy")
					color: colors.text
					font.pixelSize: 18
					font.weight: Font.DemiBold
				}
			}

			Calendar {
				width: parent.width
			}
		}
	}
}
