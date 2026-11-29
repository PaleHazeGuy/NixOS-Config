{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.editor.neovim;
in
{
	options.userSettings.programs.editor.neovim.enable = lib.mkEnableOption "neovim";

	config = lib.mkIf cfg.enable {
		home.packages = [ pkgs.neovim ];

		home.sessionVariables.EDITOR = "nvim";

		home.shellAliases = {
			vi = "nvim";
			vim = "nvim";
		};
	};
}
