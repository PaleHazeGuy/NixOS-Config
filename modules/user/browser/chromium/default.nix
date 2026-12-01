{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.browser.chromium;
in
{
	options.userSettings.programs.browser.chromium.enable = lib.mkEnableOption "chromium";

	config = lib.mkIf cfg.enable {
		home.packages = [ pkgs.chromium ];
	};
}
