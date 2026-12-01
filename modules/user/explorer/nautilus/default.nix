{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.explorer.nautilus;
in
{
	options.userSettings.programs.explorer.nautilus.enable = lib.mkEnableOption "nautilus";

	config = lib.mkIf cfg.enable {
		home.packages = [ pkgs.nautilus ];
	};
}
