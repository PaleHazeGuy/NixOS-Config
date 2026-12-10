import Quickshell
import QtQuick

Rectangle {
	id: card

	Colors { id: colors }
	Assets { id: assets }

	required property var notification
	property real received: Date.now()
	property real now: Date.now()
	signal dismissed()

	property bool onBar: false

	readonly property color base: onBar ? Qt.alpha(colors.bar, assets.opacity) : colors.surfaceHigh
	readonly property color ink: onBar ? colors.barText : colors.text
	readonly property color dim: onBar ? colors.barTextDim : colors.textDim
	readonly property color accent: onBar ? colors.barAccent : colors.primary
	readonly property color accentInk: onBar ? colors.bar : colors.primaryText
	readonly property color chip: onBar ? Qt.alpha(colors.barText, 0.12) : colors.surface
	readonly property bool hovered: area.containsMouse || closeArea.containsMouse
	readonly property var buttons: notification.actions.filter(a => a.identifier !== "default")
	readonly property string icon: notification.image !== "" ? notification.image : Quickshell.iconPath(notification.appIcon, true)

	function ago() {
		const minutes = Math.floor((now - received) / 60000)
		if (minutes < 1)
			return "Just now"
		if (minutes < 60)
			return minutes + (minutes === 1 ? " minute ago" : " minutes ago")
		const hours = Math.floor(minutes / 60)
		return hours + (hours === 1 ? " hour ago" : " hours ago")
	}

	function activate() {
		const main = notification.actions.find(a => a.identifier === "default")
		if (main !== undefined)
			main.invoke()
		card.dismissed()
	}

	height: content.implicitHeight + 24
	radius: 14
	color: hovered ? Qt.lighter(base, 1.12) : base

	MouseArea {
		id: area
		anchors.fill: parent
		hoverEnabled: true
		onClicked: card.activate()
	}

	Row {
		id: content
		x: 14
		y: 12
		spacing: 12
		width: parent.width - 28

		Item {
			width: 36
			height: 36

			Rectangle {
				anchors.fill: parent
				radius: 18
				color: chip
				visible: card.icon === "" || image.status !== Image.Ready

				Text {
					anchors.centerIn: parent
					text: card.notification.appName.charAt(0).toUpperCase()
					color: accent
					font.family: assets.font
					font.pixelSize: 16
					font.weight: Font.DemiBold
				}
			}

			Image {
				id: image
				visible: card.icon !== ""
				anchors.fill: parent
				sourceSize: Qt.size(72, 72)
				fillMode: Image.PreserveAspectFit
				source: card.icon
			}
		}

		Column {
			width: parent.width - 48
			spacing: 4

			Row {
				width: parent.width
				spacing: 8

				Text {
					width: parent.width - stamp.implicitWidth - 8
					font.family: assets.font
					text: card.notification.summary
					color: ink
					font.pixelSize: 13
					font.weight: assets.weight(text, true)
					elide: Text.ElideRight
				}

				Text {
					id: stamp
					font.family: assets.font
					text: card.ago()
					color: dim
					font.pixelSize: 11
					anchors.verticalCenter: parent.verticalCenter
				}
			}

			Text {
				visible: card.notification.body !== ""
				width: parent.width
				font.family: assets.font
				text: card.notification.body
				textFormat: Text.StyledText
				color: dim
				font.pixelSize: 12
				wrapMode: Text.Wrap
				maximumLineCount: 3
				elide: Text.ElideRight
			}

			Row {
				visible: card.buttons.length > 0
				spacing: 8

				Repeater {
					model: card.buttons

					Rectangle {
						required property var modelData
						width: label.implicitWidth + 24
						height: 28
						radius: 14
						color: actionArea.containsMouse ? Qt.lighter(chip, 1.4) : chip

						Text {
							id: label
							anchors.centerIn: parent
							font.family: assets.font
							text: modelData.text
							color: ink
							font.pixelSize: 12
						}

						MouseArea {
							id: actionArea
							anchors.fill: parent
							hoverEnabled: true
							onClicked: {
								modelData.invoke()
								card.dismissed()
							}
						}
					}
				}
			}
		}
	}

	Rectangle {
		visible: card.hovered
		anchors.right: parent.right
		anchors.top: parent.top
		anchors.margins: 8
		width: 22
		height: 22
		radius: 11
		color: closeArea.containsMouse ? accent : chip

		Text {
			anchors.centerIn: parent
			text: String.fromCodePoint(0xF0156)
			color: closeArea.containsMouse ? accentInk : ink
			font.family: "FiraMono Nerd Font"
			font.pixelSize: 11
		}

		MouseArea {
			id: closeArea
			anchors.fill: parent
			hoverEnabled: true
			onClicked: card.dismissed()
		}
	}
}
