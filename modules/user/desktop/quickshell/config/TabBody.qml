import QtQuick
import QtQuick.Shapes

Shape {
	Colors { id: colors }
	Assets { id: assets }

	required property Item tab
	required property real strip
	property bool leftFlare: true
	property bool rightFlare: true

	readonly property real corner: 14
	readonly property real fl: leftFlare ? assets.fillet : 0
	readonly property real fr: rightFlare ? assets.fillet : 0

	preferredRendererType: Shape.CurveRenderer

	x: tab.x - fl
	width: tab.width + fl + fr
	height: tab.height

	ShapePath {
		fillColor: colors.background
		strokeColor: "transparent"

		startX: 0
		startY: 0
		PathLine { x: width; y: 0 }
		PathLine { x: width; y: strip }
		PathArc { x: width - fr; y: strip + fr; radiusX: fr; radiusY: fr; direction: PathArc.Counterclockwise }
		PathLine { x: width - fr; y: height - corner }
		PathArc { x: width - fr - corner; y: height; radiusX: corner; radiusY: corner; direction: PathArc.Clockwise }
		PathLine { x: fl + corner; y: height }
		PathArc { x: fl; y: height - corner; radiusX: corner; radiusY: corner; direction: PathArc.Clockwise }
		PathLine { x: fl; y: strip + fl }
		PathArc { x: 0; y: strip; radiusX: fl; radiusY: fl; direction: PathArc.Counterclockwise }
	}
}
