{
	writeShellApplication,
	runCommand,
	python3,
	wireplumber,
	pipewire,
	brightnessctl,
	power-profiles-daemon,
	util-linux,
	hyprshot,
	hyprland,
	jq,
	coreutils,
	gnugrep,
	gawk,
}:

let
	pop = runCommand "pop.wav" { nativeBuildInputs = [ python3 ]; } "python3 ${./pop.py} $out";
in
writeShellApplication {
	name = "fnkeys";
	runtimeInputs = [
		wireplumber
		pipewire
		brightnessctl
		power-profiles-daemon
		util-linux
		hyprshot
		hyprland
		jq
		coreutils
		gnugrep
		gawk
	];
	text = ''
		state="''${XDG_RUNTIME_DIR:-/tmp}/fnkeys"
		mkdir -p "$state"

		# icon (nerd font code point), text, level 0-100 or 255 for no bar
		osd() {
			qs ipc call osd popup "$(( $1 ))" "$2" "$3" > /dev/null 2>&1 || true
		}

		pop() {
			pw-play --volume 1.0 ${pop} > /dev/null 2>&1 &
		}

		volume() {
			out=$(wpctl get-volume @DEFAULT_AUDIO_SINK@)
			pct=$(echo "$out" | awk '{ printf "%d", $2 * 100 }')
			case "$out" in
				*MUTED*) osd 0xf026 "Muted" 0 ;;
				*)
					if [ "$pct" -gt 50 ]; then icon=0xf028; else icon=0xf027; fi
					osd "$icon" "Volume" "$pct"
					pop
					;;
			esac
		}

		# the default source can be a speaker's monitor, so go by real inputs only
		mic() {
			ids=$(pw-dump | jq -r '.[] | select(.type == "PipeWire:Interface:Node") | select(.info.props["media.class"] == "Audio/Source") | .id')
			if [ -z "$ids" ]; then
				osd 0xf131 "No microphone" 255
				return
			fi
			live=false
			while read -r id; do
				wpctl get-volume "$id" | grep -q MUTED || live=true
			done <<< "$ids"
			if $live; then mute=1; else mute=0; fi
			while read -r id; do
				wpctl set-mute "$id" "$mute"
			done <<< "$ids"
			if [ "$mute" = 1 ]; then
				osd 0xf131 "Microphone muted" 255
			else
				osd 0xf130 "Microphone on" 255
			fi
		}

		brightness() {
			pct=$(brightnessctl --machine-readable info | cut -d, -f4 | tr -d '%')
			osd 0xf185 "Brightness" "$pct"
		}

		touchpad() {
			name=$(hyprctl devices -j | jq -r '.mice[] | select(.name | test("touchpad"; "i")) | .name' | head -n 1)
			[ -n "$name" ] || exit 0
			hyprctl eval "hl.device({ name = \"$name\", enabled = $1 })" > /dev/null
			if [ "$1" = true ]; then
				rm -f "$state/touchpad-off"
				osd 0xf245 "Touchpad on" 255
			else
				touch "$state/touchpad-off"
				osd 0xf245 "Touchpad off" 255
			fi
		}

		kbdlight() {
			for led in /sys/class/leds/*kbd_backlight*; do
				[ -e "$led/brightness" ] || continue
				cur=$(cat "$led/brightness")
				max=$(cat "$led/max_brightness")
				case "$1" in
					cycle) next=$(( (cur + 1) % (max + 1) )) ;;
					up) next=$(( cur < max ? cur + 1 : max )) ;;
					down) next=$(( cur > 0 ? cur - 1 : 0 )) ;;
				esac
				brightnessctl --quiet --device="$(basename "$led")" set "$next"
				shown=$next
				shownmax=$max
			done
			[ -n "''${shown:-}" ] || exit 0
			if [ "$shown" -eq 0 ]; then
				osd 0xf11c "Keyboard light off" 0
			else
				osd 0xf11c "Keyboard light" "$(( shown * 100 / shownmax ))"
			fi
		}

		case "''${1:-}" in
			pop) pop ;;
			mute) wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle; volume ;;
			volume-down) wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-; volume ;;
			volume-up) wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+; volume ;;
			mic-mute) mic ;;
			profile)
				case "$(powerprofilesctl get)" in
					power-saver) next=balanced; pretty="Balanced" ;;
					balanced) next=performance; pretty="Performance" ;;
					*) next=power-saver; pretty="Power saver" ;;
				esac
				powerprofilesctl set "$next"
				osd 0xf0e4 "$pretty" 255
				;;
			screenshot) hyprshot -z -m region ;;
			brightness-down) brightnessctl --quiet set 5%-; brightness ;;
			brightness-up) brightnessctl --quiet set 5%+; brightness ;;
			touchpad)
				if [ -e "$state/touchpad-off" ]; then touchpad true; else touchpad false; fi
				;;
			touchpad-on) touchpad true ;;
			touchpad-off) touchpad false ;;
			kbd-light) kbdlight cycle ;;
			kbd-light-up) kbdlight up ;;
			kbd-light-down) kbdlight down ;;
			airplane)
				if rfkill list | grep -q 'Soft blocked: no'; then
					rfkill block all
					osd 0xf072 "Airplane mode on" 255
				else
					rfkill unblock all
					osd 0xf072 "Airplane mode off" 255
				fi
				;;
			*)
				echo "usage: fnkeys <pop|mute|volume-down|volume-up|mic-mute|profile|screenshot|brightness-down|brightness-up|touchpad|kbd-light|airplane>" >&2
				exit 1
				;;
		esac
	'';
}
