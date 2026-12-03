{ config, lib, ... }:

let
	cfg = config.systemSettings.programs.power-profiles;
in
{
	options.systemSettings.programs.power-profiles.enable = lib.mkEnableOption "power-profiles";

	config = lib.mkIf cfg.enable {
		services.power-profiles-daemon.enable = true;
		services.upower.enable = true;
	};
}
