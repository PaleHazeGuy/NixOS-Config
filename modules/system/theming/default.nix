{ config, lib, pkgs, ... }:

let
	cfg = config.systemSettings.programs.theming;
in
{
	options.systemSettings.programs.theming.enable = lib.mkEnableOption "theming";

	config = lib.mkIf cfg.enable {
		programs.dconf.enable = true;

		environment.systemPackages = [ pkgs.gsettings-desktop-schemas ];
	};
}
