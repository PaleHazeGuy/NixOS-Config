import QtQuick

Rectangle {
	id: field

	Colors { id: colors }
	Assets { id: assets }

	property string placeholder
	property bool secret: false
	property alias text: input.text
	signal accepted()
	signal cancelled()

	function focusInput() {
		input.forceActiveFocus()
	}

	height: 44
	radius: height / 2
	color: colors.surfaceHigh
	border.width: input.activeFocus ? 1 : 0
	border.color: colors.primary

	TextInput {
		id: input
		anchors.fill: parent
		anchors.leftMargin: 18
		anchors.rightMargin: 18
		verticalAlignment: TextInput.AlignVCenter
		color: colors.text
		selectionColor: colors.primary
		selectedTextColor: colors.primaryText
		font.family: assets.font
		font.pixelSize: 13
		echoMode: field.secret ? TextInput.Password : TextInput.Normal
		clip: true
		onAccepted: field.accepted()
		Keys.onEscapePressed: event => {
			field.cancelled()
			event.accepted = true
		}

		Text {
			visible: input.text === "" && !input.preeditText
			anchors.fill: parent
			verticalAlignment: Text.AlignVCenter
			text: field.placeholder
			color: colors.textDim
			font: input.font
		}
	}
}
