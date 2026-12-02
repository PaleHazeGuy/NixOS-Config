{ config, lib, helpers, pkgs, ... }:

let
	cfg = config.userSettings.programs.desktop.quickshell;
in
{
	options.userSettings.programs.desktop.quickshell.enable = lib.mkEnableOption "quickshell";

	config = lib.mkIf cfg.enable {
		home.packages = [ pkgs.quickshell ];

		xdg.configFile = helpers.mkDotfilesRecursive {
			dir = ./config;
			prefix = "quickshell";
		} // {
			"quickshell/Colors.qml".text = helpers.toQml config.userSettings.customization.theme.colors;
		};

		userSettings.programs.desktop.hyprland.autostart = [ "quickshell" ];
	};
}
