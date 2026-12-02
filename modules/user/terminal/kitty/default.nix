{ config, lib, helpers, ... }:

let
	cfg = config.userSettings.programs.terminal.kitty;
	theme = config.userSettings.customization.theme;
in
{
	options.userSettings.programs.terminal.kitty.enable = lib.mkEnableOption "kitty";

	config = lib.mkIf cfg.enable {
		programs.kitty = {
			enable = true;
			extraConfig = helpers.toKitty theme.colors + "background_opacity ${toString theme.opacity}\n";
		};
	};
}
