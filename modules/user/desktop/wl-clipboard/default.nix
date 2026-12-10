{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.desktop.wl-clipboard;
in
{
	options.userSettings.programs.desktop.wl-clipboard.enable = lib.mkEnableOption "wl-clipboard";

	config = lib.mkIf cfg.enable {
		home.packages = [ pkgs.wl-clipboard ];
	};
}
