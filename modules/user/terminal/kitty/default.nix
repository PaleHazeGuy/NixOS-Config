{ config, lib, helpers, ... }:

let
	cfg = config.userSettings.programs.terminal.kitty;
in
{
	options.userSettings.programs.terminal.kitty.enable = lib.mkEnableOption "kitty";

	config = lib.mkIf cfg.enable {
		programs.kitty = {
			enable = true;
			extraConfig = helpers.toKitty config.userSettings.customization.theme.colors;
		};
	};
}
