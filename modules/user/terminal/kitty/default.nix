{ config, lib, ... }:

let
	cfg = config.userSettings.programs.terminal.kitty;
	theme = config.userSettings.customization.theme;
	c = theme.colors;

	ansi = [ c.surfaceHigh c.red c.green c.yellow c.blue c.magenta c.cyan c.textDim ];
	colors = lib.concatStringsSep "\n" ([
		"foreground ${c.text}"
		"background ${c.background}"
		"cursor ${c.text}"
		"cursor_text_color ${c.background}"
		"selection_foreground ${c.primaryText}"
		"selection_background ${c.primary}"
		"url_color ${c.secondary}"
		"active_border_color ${c.primary}"
		"inactive_border_color ${c.outline}"
	] ++ lib.imap0 (i: hex: "color${toString i} ${hex}\ncolor${toString (i + 8)} ${hex}") ansi) + "\n";
in
{
	options.userSettings.programs.terminal.kitty = {
		enable = lib.mkEnableOption "kitty";

		fontSize = lib.mkOption {
			type = lib.types.float;
			default = 11.5;
		};
	};

	config = lib.mkIf cfg.enable {
		programs.kitty = {
			enable = true;
			font = {
				name = theme.font.name;
				size = cfg.fontSize;
			};
			extraConfig = colors + "background_opacity ${toString theme.opacity}\n";
		};
	};
}
