{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.desktop.hyprland;
in
{
	options.userSettings.programs.desktop.hyprland.enable = lib.mkEnableOption "hyprland";

	config = lib.mkIf cfg.enable {
		home.packages = [ pkgs.hyprland ];
	};
}
