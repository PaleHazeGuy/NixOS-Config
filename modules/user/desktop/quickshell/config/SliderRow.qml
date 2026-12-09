import QtQuick

Item {
	id: row

	Colors { id: colors }

	property string icon
	property real value: 0
	property bool expandable: false
	property bool expanded: false
	signal moved(real value)
	signal expand()
	signal iconClicked()

	height: 32

	Text {
		id: glyph
		text: row.icon
		color: colors.primary
		font.family: "FiraMono Nerd Font"
		font.pixelSize: 18
		width: 24
		horizontalAlignment: Text.AlignHCenter
		anchors.verticalCenter: parent.verticalCenter

		MouseArea {
			anchors.fill: parent
			anchors.margins: -6
			onClicked: row.iconClicked()
		}
	}

	Item {
		id: track
		anchors.left: glyph.right
		anchors.leftMargin: 14
		anchors.right: parent.right
		anchors.rightMargin: row.expandable ? 40 : 0
		anchors.verticalCenter: parent.verticalCenter
		height: parent.height

		Rectangle {
			id: rail
			anchors.verticalCenter: parent.verticalCenter
			width: parent.width
			height: 6
			radius: 3
			color: colors.surfaceHigh

			Rectangle {
				width: Math.max(0, Math.min(1, row.value)) * parent.width
				height: parent.height
				radius: 3
				color: colors.primary
			}
		}

		Rectangle {
			x: Math.max(0, Math.min(1, row.value)) * (track.width - width)
			anchors.verticalCenter: parent.verticalCenter
			width: 18
			height: 18
			radius: 9
			color: colors.text
		}

		MouseArea {
			anchors.fill: parent
			function set(mouseX) {
				row.moved(Math.max(0, Math.min(1, mouseX / track.width)))
			}
			onPressed: mouse => set(mouse.x)
			onPositionChanged: mouse => { if (pressed) set(mouse.x) }
		}
	}

	Text {
		visible: row.expandable
		anchors.right: parent.right
		anchors.rightMargin: 8
		anchors.verticalCenter: parent.verticalCenter
		text: String.fromCodePoint(row.expanded ? 0xF053 : 0xF054)
		color: colors.primary
		font.family: "FiraMono Nerd Font"
		font.pixelSize: 14

		MouseArea {
			anchors.fill: parent
			anchors.margins: -10
			onClicked: row.expand()
		}
	}
}
