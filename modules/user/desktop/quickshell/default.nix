{ config, lib, helpers, pkgs, secrets, ... }:

let
	cfg = config.userSettings.programs.desktop.quickshell;
	gap = config.userSettings.programs.desktop.hyprland.gaps.outer;
	monitors = config.userSettings.programs.desktop.hyprland.monitors;
	theme = config.userSettings.customization.theme;
	opacity = theme.opacity;
	calendarLink = (secrets.main-user.Google or { }).Calendar or "";

	colors = "import QtQuick\n\nQtObject {\n"
		+ lib.concatStrings (lib.mapAttrsToList (name: hex: "\treadonly property color ${name}: \"${hex}\"\n") theme.colors)
		+ "}\n";

	cavaConfig = pkgs.writeText "cava.conf" ''
		[general]
		bars = 4
		framerate = 30

		[input]
		method = pipewire
		source = auto

		[output]
		method = raw
		channels = mono
		mono_option = average
		raw_target = /dev/stdout
		data_format = ascii
		ascii_max_range = 100
		bar_delimiter = 59
		frame_delimiter = 10
	'';

	quickshell = pkgs.symlinkJoin {
		name = "quickshell-scaled";
		paths = [ pkgs.quickshell ];
		nativeBuildInputs = [ pkgs.makeWrapper ];
		postBuild = ''
			wrapProgram $out/bin/quickshell --set QT_SCALE_FACTOR ${toString cfg.bar.scale}
			ln -sfn quickshell $out/bin/qs
		'';
	};
in
{
	options.userSettings.programs.desktop.quickshell = {
		enable = lib.mkEnableOption "quickshell";

		bar.scale = lib.mkOption {
			type = lib.types.float;
			default = 1.0;
		};

		notifications.scale = lib.mkOption {
			type = lib.types.float;
			default = 1.0;
		};

		calendar.linkFile = lib.mkOption {
			type = lib.types.str;
			default = "~/.local/state/quickshell/google-calendar.url";
		};

		bar.languages = lib.mkOption {
			type = lib.types.attrsOf lib.types.str;
			default = {
				English = "EN";
				Thai = "TH";
			};
		};
	};

	config = lib.mkIf cfg.enable {
		home.packages = [ quickshell pkgs.nerd-fonts.fira-mono pkgs.hyprsunset ];

		home.activation.googleCalendarLink = lib.mkIf (calendarLink != "") (lib.hm.dag.entryAfter [ "writeBoundary" ] ''
			file=${lib.escapeShellArg cfg.calendar.linkFile}
			file="''${file/#\~/$HOME}"
			mkdir -p "$(dirname "$file")"
			install -m 600 /dev/null "$file"
			printf '%s\n' ${lib.escapeShellArg calendarLink} > "$file"
		'');

		fonts.fontconfig.enable = true;

		xdg.configFile = helpers.mkDotfilesRecursive {
			dir = ./config;
			prefix = "quickshell";
		} // {
			"quickshell/Colors.qml".text = colors;
			"quickshell/Assets.qml".text = ''
				import QtQuick

				QtObject {
					readonly property int gap: ${toString gap}
					readonly property real fillet: gap * 1.5
					readonly property real opacity: ${toString opacity}
					readonly property real notifScale: ${toString (cfg.notifications.scale / cfg.bar.scale)}

					function weight(text, bold) {
						return bold && !/[\u0E00-\u0E7F]/.test(text) ? Font.DemiBold : Font.Normal
					}
					readonly property string font: "${theme.font.name}"
					readonly property string hyprshot: "${lib.getExe pkgs.hyprshot}"
					readonly property string wtype: "${lib.getExe pkgs.wtype}"
					readonly property string fnkeys: "${lib.getExe pkgs.fnkeys}"
					readonly property string libinput: "${lib.getExe pkgs.libinput}"
					readonly property string stdbuf: "${lib.getExe' pkgs.coreutils "stdbuf"}"
					readonly property string udevadm: "${lib.getExe' pkgs.systemd "udevadm"}"
					readonly property string cava: "${lib.getExe pkgs.cava}"
					readonly property string gcalEvents: "${lib.getExe pkgs.gcal-events}"
					readonly property string gcalLink: "${cfg.calendar.linkFile}"
					readonly property string cavaConfig: "${cavaConfig}"
					readonly property var monitors: ${builtins.toJSON monitors}
					readonly property string hyprsunset: "${lib.getExe pkgs.hyprsunset}"
					readonly property var languages: ${builtins.toJSON cfg.bar.languages}
					readonly property url logo: "file://${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake-white.svg"
				}
			'';
		};

		userSettings.programs.desktop.hyprland.autostart = [ "${quickshell}/bin/quickshell" ];
	};
}
