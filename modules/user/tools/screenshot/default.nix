{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.tools.screenshot;
in
{
	options.userSettings.programs.tools.screenshot.enable = lib.mkEnableOption "screenshot";

	config = lib.mkIf cfg.enable {
		home.packages = [ pkgs.hyprshot ];
	};
}
