{ config, lib, helpers, pkgs, ... }:

let
	cfg = config.userSettings.programs.desktop.quickshell;
	gap = config.userSettings.programs.desktop.hyprland.gaps.outer;
	monitors = config.userSettings.programs.desktop.hyprland.monitors;
	theme = config.userSettings.customization.theme;
	opacity = theme.opacity;

	colors = "import QtQuick\n\nQtObject {\n"
		+ lib.concatStrings (lib.mapAttrsToList (name: hex: "\treadonly property color ${name}: \"${hex}\"\n") theme.colors)
		+ "}\n";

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
					readonly property string font: "${theme.font.name}"
					readonly property string hyprshot: "${lib.getExe pkgs.hyprshot}"
					readonly property string wtype: "${lib.getExe pkgs.wtype}"
					readonly property string fnkeys: "${lib.getExe pkgs.fnkeys}"
					readonly property string libinput: "${lib.getExe pkgs.libinput}"
					readonly property string stdbuf: "${lib.getExe' pkgs.coreutils "stdbuf"}"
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
