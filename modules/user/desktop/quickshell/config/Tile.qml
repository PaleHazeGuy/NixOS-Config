import QtQuick

Rectangle {
	id: tile

	Colors { id: colors }
	Assets { id: assets }

	property string icon
	property string title
	property string subtitle
	property bool active: false
	property bool expandable: false
	property bool expanded: false
	signal clicked()
	signal expand()

	height: 56
	radius: height / 2
	color: active ? colors.primary : mouse.containsMouse ? Qt.lighter(colors.surfaceHigh, 1.25) : colors.surfaceHigh

	Row {
		anchors.verticalCenter: parent.verticalCenter
		anchors.left: parent.left
		anchors.leftMargin: 9
		anchors.right: parent.right
		anchors.rightMargin: tile.expandable ? 44 : 14
		spacing: 12

		Rectangle {
			width: 38
			height: 38
			radius: 19
			color: tile.active ? colors.text : Qt.lighter(colors.surfaceHigh, 1.5)
			anchors.verticalCenter: parent.verticalCenter

			Text {
				anchors.centerIn: parent
				text: tile.icon
				color: tile.active ? colors.primaryText : colors.primary
				font.family: "FiraMono Nerd Font"
				font.pixelSize: 17
			}
		}

		Column {
			anchors.verticalCenter: parent.verticalCenter
			width: parent.width - 50

			Text {
				text: tile.title
				color: tile.active ? colors.primaryText : colors.text
				font.family: assets.font
				font.pixelSize: 13
				font.weight: Font.DemiBold
				elide: Text.ElideRight
				width: parent.width
			}
			Text {
				visible: tile.subtitle !== ""
				text: tile.subtitle
				color: tile.active ? Qt.alpha(colors.primaryText, 0.75) : colors.textDim
				font.family: assets.font
				font.pixelSize: 11
				elide: Text.ElideRight
				width: parent.width
			}
		}
	}

	MouseArea {
		id: mouse
		anchors.fill: parent
		anchors.rightMargin: tile.expandable ? 40 : 0
		hoverEnabled: true
		onClicked: tile.clicked()
	}

	Rectangle {
		visible: tile.expandable
		x: parent.width - 40
		y: 14
		width: 1
		height: parent.height - 28
		color: tile.active ? Qt.alpha(colors.primaryText, 0.3) : Qt.alpha(colors.text, 0.2)
	}

	Text {
		visible: tile.expandable
		x: parent.width - 27
		anchors.verticalCenter: parent.verticalCenter
		text: String.fromCodePoint(tile.expanded ? 0xF053 : 0xF054)
		color: tile.active ? colors.primaryText : colors.primary
		font.family: "FiraMono Nerd Font"
		font.pixelSize: 14
	}

	MouseArea {
		visible: tile.expandable
		x: parent.width - 40
		width: 40
		height: parent.height
		onClicked: tile.expand()
	}
}
