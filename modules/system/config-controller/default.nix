{ config, lib, pkgs, ... }:

let
	cfg = config.systemSettings.programs.config-controller;
in
{
	options.systemSettings.programs.config-controller.enable = lib.mkEnableOption "config-controller";

	config = lib.mkIf cfg.enable {
		environment.systemPackages = [ pkgs.config-controller ];
	};
}
