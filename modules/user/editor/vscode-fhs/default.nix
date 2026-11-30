{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.editor.vscode-fhs;
in
{
	options.userSettings.programs.editor.vscode-fhs.enable = lib.mkEnableOption "vscode-fhs";

	config = lib.mkIf cfg.enable {
		home.packages = [ pkgs.vscode-fhs ];
	};
}
