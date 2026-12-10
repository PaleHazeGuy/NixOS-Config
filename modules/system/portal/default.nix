{ config, lib, pkgs, ... }:

let
	cfg = config.systemSettings.programs.portal;
in
{
	options.systemSettings.programs.portal.enable = lib.mkEnableOption "portal";

	config = lib.mkIf cfg.enable {
		xdg.portal = {
			enable = true;
			extraPortals = [
				pkgs.xdg-desktop-portal-gtk
				pkgs.xdg-desktop-portal-hyprland
			];

			config = {
				common.default = "gtk";
				hyprland.default = [ "hyprland" "gtk" ];
			};
		};
	};
}
