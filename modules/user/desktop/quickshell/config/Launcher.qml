import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

Scope {
	id: root

	Colors { id: colors }
	Assets { id: assets }

	property bool open: false
	property string screenName: ""

	function toggle(name) {
		if (open) {
			open = false
			return
		}
		const monitor = Hyprland.focusedMonitor
		screenName = name !== undefined ? name : monitor !== null ? monitor.name : Quickshell.screens[0].name
		open = true
	}

	IpcHandler {
		target: "launcher"

		function toggle(): void {
			root.toggle()
		}
	}

	Variants {
		model: Quickshell.screens

		PanelWindow {
			id: win
			required property var modelData
			screen: modelData
			visible: root.open && root.screenName === modelData.name
			color: "transparent"
			anchors { top: true; left: true; right: true; bottom: true }
			exclusionMode: ExclusionMode.Ignore
			WlrLayershell.layer: WlrLayer.Overlay
			WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

			readonly property var results: {
				const query = search.text.trim().toLowerCase()
				const apps = DesktopEntries.applications.values.filter(a => !a.noDisplay)
				if (query === "")
					return apps.slice().sort((a, b) => a.name.localeCompare(b.name))
				const score = a => {
					const name = a.name.toLowerCase()
					if (name.startsWith(query))
						return 0
					if (name.includes(query))
						return 1
					return (a.genericName + " " + a.keywords.join(" ")).toLowerCase().includes(query) ? 2 : -1
				}
				return apps.map(a => ({ app: a, rank: score(a) }))
					.filter(x => x.rank >= 0)
					.sort((x, y) => x.rank - y.rank || x.app.name.localeCompare(y.app.name))
					.map(x => x.app)
			}

			function launch(entry) {
				entry.execute()
				root.open = false
			}

			onVisibleChanged: {
				if (!visible)
					return
				search.text = ""
				list.currentIndex = 0
				Qt.callLater(search.focusInput)
			}

			MouseArea {
				anchors.fill: parent
				onClicked: root.open = false
			}

			Rectangle {
				id: card
				anchors.horizontalCenter: parent.horizontalCenter
				y: parent.height * 0.18
				width: 520
				height: column.implicitHeight + 24
				radius: 14
				color: Qt.alpha(colors.background, assets.opacity)
				border.width: 1
				border.color: Qt.alpha(colors.outline, 0.3)

				Keys.onDownPressed: list.currentIndex = Math.min(list.currentIndex + 1, list.count - 1)
				Keys.onUpPressed: list.currentIndex = Math.max(list.currentIndex - 1, 0)

				MouseArea {
					anchors.fill: parent
				}

				Column {
					id: column
					x: 12
					y: 12
					width: parent.width - 24
					spacing: 8

					Field {
						id: search
						width: parent.width
						placeholder: "Search apps"
						onTextChanged: list.currentIndex = 0
						onCancelled: root.open = false
						onAccepted: {
							if (win.results.length > 0)
								win.launch(win.results[list.currentIndex])
						}
					}

					ListView {
						id: list
						width: parent.width
						height: Math.min(count, 8) * 48
						clip: true
						model: win.results
						currentIndex: 0

						delegate: Rectangle {
							required property var modelData
							required property int index

							width: list.width
							height: 48
							radius: 10
							readonly property bool picked: ListView.isCurrentItem

							color: picked ? colors.primary : "transparent"

							Row {
								anchors.verticalCenter: parent.verticalCenter
								x: 12
								spacing: 12

								Item {
									id: slot
									width: 28
									height: 28
									anchors.verticalCenter: parent.verticalCenter

									readonly property string path: modelData.icon.startsWith("/")
										? "file://" + modelData.icon
										: Quickshell.iconPath(modelData.icon, true)

									Image {
										id: art
										anchors.fill: parent
										visible: slot.path !== "" && status !== Image.Error
										sourceSize: Qt.size(128, 128)
										source: slot.path
										mipmap: true
										smooth: true
									}

									Text {
										anchors.centerIn: parent
										visible: slot.path === "" || art.status === Image.Error
										text: ""
										font.family: assets.font
										font.pixelSize: 20
										color: picked ? colors.primaryText : colors.textDim
									}
								}

								Column {
									anchors.verticalCenter: parent.verticalCenter

									Text {
										font.family: assets.font
										text: modelData.name
										color: picked ? colors.primaryText : colors.text
										font.pixelSize: 14
										font.weight: assets.weight(text, true)
									}

									Text {
										visible: modelData.comment !== ""
										font.family: assets.font
										text: modelData.comment
										color: picked ? Qt.alpha(colors.primaryText, 0.75) : colors.textDim
										font.pixelSize: 11
										elide: Text.ElideRight
										width: 400
									}
								}
							}

							MouseArea {
								anchors.fill: parent
								hoverEnabled: true
								onEntered: list.currentIndex = index
								onClicked: win.launch(modelData)
							}
						}
					}
				}
			}
		}
	}
}
