import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick
import QtQml.Models

Scope {
	id: state

	Assets { id: assets }

	property string lastName: ""
	property var levels: [0, 0, 0, 0]
	property string art: ""
	property string artKey: ""
	property int artCount: 0
	readonly property string runtime: Quickshell.env("XDG_RUNTIME_DIR")
	readonly property var player: pick()
	readonly property string key: player ? player.trackTitle + "|" + player.trackArtist : ""
	readonly property string pageUrl: player && player.metadata["xesam:url"] ? String(player.metadata["xesam:url"]) : ""
	readonly property var videoId: pageUrl.match(/(?:youtube\.com\/watch\?(?:.*&)?v=|youtu\.be\/)([\w-]{11})/)
	readonly property string rawArt: {
		if (player && player.trackArtUrl !== "")
			return player.trackArtUrl
		return videoId ? "https://i.ytimg.com/vi/" + videoId[1] + "/mqdefault.jpg" : ""
	}
	readonly property bool playing: player ? player.isPlaying : false

	function pick() {
		const list = Mpris.players.values.filter(p => p.isPlaying || p.trackTitle !== "")
		const playing = list.filter(p => p.isPlaying)
		const pool = playing.length > 0 ? playing : list
		return pool.find(p => p.dbusName === lastName) || pool[0]
	}

	function refreshArt() {
		if (rawArt === "") {
			if (key !== artKey)
				art = ""
			return
		}
		artKey = key
		if (!rawArt.startsWith("file://")) {
			art = rawArt
			return
		}
		artCount += 1
		copier.pending = "file://" + runtime + "/qs-media-art/art-" + artCount
		copier.command = ["sh", "-c", 'd="$1/qs-media-art"; mkdir -p "$d"; rm -f "$d"/art-*; cp -f "$2" "$d/art-$3"', "sh", runtime, decodeURIComponent(rawArt.slice(7)), String(artCount)]
		copier.running = true
	}

	onPlayingChanged: {
		if (!playing)
			levels = [0, 0, 0, 0]
	}

	onRawArtChanged: refreshArt()
	onKeyChanged: refreshArt()
	Component.onCompleted: refreshArt()

	Process {
		running: state.playing
		command: [assets.cava, "-p", assets.cavaConfig]
		stdout: SplitParser {
			onRead: line => {
				const v = line.split(";").filter(x => x !== "").map(x => Math.min(1, parseInt(x) / 100))
				if (v.length === 4)
					state.levels = v
			}
		}
	}

	Process {
		id: copier
		property string pending
		onExited: code => state.art = code === 0 ? pending : state.rawArt
	}

	Instantiator {
		model: Mpris.players

		delegate: Connections {
			required property var modelData

			target: modelData

			function onIsPlayingChanged() {
				if (modelData.isPlaying)
					state.lastName = modelData.dbusName
			}

			Component.onCompleted: {
				if (modelData.isPlaying)
					state.lastName = modelData.dbusName
			}
		}
	}
}
