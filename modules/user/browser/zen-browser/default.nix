{ config, lib, pkgs, inputs, ... }:

let
	cfg = config.userSettings.programs.browser.zen-browser;
in
{
	options.userSettings.programs.browser.zen-browser.enable = lib.mkEnableOption "zen-browser";

	config = lib.mkIf cfg.enable {
		home.packages = [
			inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default
		];
	};
}
