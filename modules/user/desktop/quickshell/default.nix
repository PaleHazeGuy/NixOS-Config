{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.desktop.quickshell;
in
{
	options.userSettings.programs.desktop.quickshell.enable = lib.mkEnableOption "quickshell";

	config = lib.mkIf cfg.enable {
		home.packages = [ pkgs.quickshell ];
	};
}
