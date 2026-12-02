{ config, lib, pkgs, ... }:

let
	cfg = config.systemSettings.programs.zsh;
in
{
	options.systemSettings.programs.zsh.enable = lib.mkEnableOption "zsh";

	config = lib.mkIf cfg.enable {
		environment.systemPackages = [ pkgs.zsh ];
	};
}
