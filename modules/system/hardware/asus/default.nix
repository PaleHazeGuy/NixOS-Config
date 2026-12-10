{ config, lib, pkgs, ... }:

let
	cfg = config.systemSettings.programs.hardware.asus;
in
{
	options.systemSettings.programs.hardware.asus.enable = lib.mkEnableOption "asus";

	config = lib.mkIf cfg.enable {
		services.asusd.enable = true;
		services.supergfxd.enable = true;

		environment.systemPackages = [ pkgs.asusctl pkgs.supergfxctl ];
	};
}
