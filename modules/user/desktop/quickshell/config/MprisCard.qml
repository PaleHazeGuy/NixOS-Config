import Quickshell.Services.Mpris
import QtQuick

Rectangle {
	id: card

	Colors { id: colors }
	Assets { id: assets }

	property var media

	readonly property var player: media ? media.player : undefined
	readonly property bool hasLength: player !== undefined && player.lengthSupported && player.length > 0
	readonly property real fraction: hasLength ? Math.min(1, Math.max(0, player.position / player.length)) : 0

	function clock(seconds) {
		const s = Math.max(0, Math.floor(seconds))
		return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
	}

	visible: player !== undefined
	height: visible ? 88 : 0
	radius: 14
	color: colors.surfaceHigh

	Timer {
		interval: 500
		repeat: true
		running: card.visible && card.player.isPlaying && card.player.positionSupported
		onTriggered: card.player.positionChanged()
	}

	Row {
		x: 12
		anchors.verticalCenter: parent.verticalCenter
		spacing: 12

		Rectangle {
			width: 60
			height: 60
			radius: 8
			color: colors.surface
			clip: true

			Text {
				anchors.centerIn: parent
				visible: art.status !== Image.Ready
				text: String.fromCodePoint(0xF0386)
				color: colors.textDim
				font.family: "FiraMono Nerd Font"
				font.pixelSize: 24
			}

			Image {
				id: art
				anchors.fill: parent
				fillMode: Image.PreserveAspectCrop
				asynchronous: true
				source: card.media ? card.media.art : ""
			}
		}

		Column {
			anchors.verticalCenter: parent.verticalCenter
			width: card.width - 60 - 12 * 3 - controls.width
			spacing: 2

			Text {
				width: parent.width
				font.family: assets.font
				text: card.player ? card.player.trackTitle : ""
				color: colors.text
				font.pixelSize: 13
				font.weight: assets.weight(text, true)
				elide: Text.ElideRight
			}

			Text {
				width: parent.width
				font.family: assets.font
				text: card.player ? card.player.trackArtist : ""
				color: colors.textDim
				font.pixelSize: 12
				elide: Text.ElideRight
			}

			Row {
				width: parent.width
				height: 14
				spacing: 8
				visible: card.hasLength

				Rectangle {
					width: parent.width - times.width - parent.spacing
					height: 3
					radius: 1.5
					color: colors.surface
					anchors.verticalCenter: parent.verticalCenter

					Rectangle {
						width: parent.width * card.fraction
						height: parent.height
						radius: parent.radius
						color: colors.primary
					}
				}

				Text {
					id: times
					font.family: assets.font
					text: card.hasLength ? card.clock(card.player.position) + " / " + card.clock(card.player.length) : ""
					color: colors.textDim
					font.pixelSize: 11
					anchors.verticalCenter: parent.verticalCenter
				}
			}
		}

		Row {
			id: controls
			anchors.verticalCenter: parent.verticalCenter
			spacing: 4

			Repeater {
				model: [
					{ icon: 0xF04AE, enabled: !!(card.player && card.player.canGoPrevious), act: () => card.player.previous() },
					{ icon: card.player && card.player.isPlaying ? 0xF03E4 : 0xF040A, enabled: !!(card.player && card.player.canTogglePlaying), act: () => card.player.togglePlaying() },
					{ icon: 0xF04AD, enabled: !!(card.player && card.player.canGoNext), act: () => card.player.next() },
				]

				Rectangle {
					required property var modelData
					width: 34
					height: 34
					radius: 17
					color: buttonArea.containsMouse ? Qt.lighter(colors.surfaceHigh, 1.4) : "transparent"
					opacity: modelData.enabled ? 1 : 0.35

					Text {
						anchors.centerIn: parent
						text: String.fromCodePoint(modelData.icon)
						color: colors.text
						font.family: "FiraMono Nerd Font"
						font.pixelSize: 18
					}

					MouseArea {
						id: buttonArea
						anchors.fill: parent
						hoverEnabled: true
						enabled: modelData.enabled
						onClicked: modelData.act()
					}
				}
			}
		}
	}
}
