import QtQuick

Item {
	id: root

	default property alias content: holder.data
	property bool dimmed: false
	signal clicked()

	implicitHeight: holder.implicitHeight
	height: implicitHeight
	opacity: dimmed ? 0.35 : 1

	Behavior on opacity { NumberAnimation { duration: 120 } }

	Column {
		id: holder
		width: parent.width
		spacing: 14
	}

	MouseArea {
		anchors.fill: parent
		z: 5
		enabled: root.dimmed
		onClicked: root.clicked()
	}
}
