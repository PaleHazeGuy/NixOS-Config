{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.terminal.kitty;
in
{
	options.userSettings.programs.terminal.kitty.enable = lib.mkEnableOption "kitty";

	config = lib.mkIf cfg.enable {
		home.packages = [ pkgs.kitty ];
	};
}
