{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.apps.discord;
in
{
	options.userSettings.programs.apps.discord.enable = lib.mkEnableOption "discord";

	config = lib.mkIf cfg.enable {
		home.packages = [
			(pkgs.discord.override {
				commandLineArgs = lib.concatStringsSep " " [
					"--ozone-platform-hint=auto"
					"--enable-features=WebRTCPipeWireCapturer"
				];
			})
		];
	};
}
