{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.tools.claude-code;
in
{
	options.userSettings.programs.tools.claude-code.enable = lib.mkEnableOption "claude-code";

	config = lib.mkIf cfg.enable {
		home.packages = [ pkgs.claude-code ];
	};
}
