{ config, lib, pkgs, ... }:

let
	cfg = config.systemSettings.programs.steam;
in
{
	options.systemSettings.programs.steam.enable = lib.mkEnableOption "steam";

	config = lib.mkIf cfg.enable {
		programs.steam = {
			enable = true;
			remotePlay.openFirewall = true;
			dedicatedServer.openFirewall = false;
		};
	};
}
