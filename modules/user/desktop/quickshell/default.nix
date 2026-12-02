{ config, lib, helpers, pkgs, ... }:

let
	cfg = config.userSettings.programs.desktop.quickshell;
	gap = config.userSettings.programs.desktop.hyprland.gaps.outer;
	opacity = config.userSettings.customization.theme.opacity;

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
	};

	config = lib.mkIf cfg.enable {
		home.packages = [ quickshell pkgs.nerd-fonts.fira-mono ];

		fonts.fontconfig.enable = true;

		xdg.configFile = helpers.mkDotfilesRecursive {
			dir = ./config;
			prefix = "quickshell";
		} // {
			"quickshell/Colors.qml".text = helpers.toQml config.userSettings.customization.theme.colors;
			"quickshell/Assets.qml".text = ''
				import QtQuick

				QtObject {
					readonly property int gap: ${toString gap}
					readonly property real fillet: gap * 1.5
					readonly property real opacity: ${toString opacity}
					readonly property url logo: "file://${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake-white.svg"
				}
			'';
		};

		userSettings.programs.desktop.hyprland.autostart = [ "quickshell" ];
	};
}
