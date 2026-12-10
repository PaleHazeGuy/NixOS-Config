{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.apps.claude-code;
in
{
	options.userSettings.programs.apps.claude-code.enable = lib.mkEnableOption "claude-code";

	config = lib.mkIf cfg.enable {
		home.packages = [ pkgs.claude-code pkgs.jq ];
	};
}
