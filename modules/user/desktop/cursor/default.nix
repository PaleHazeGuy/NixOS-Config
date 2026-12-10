{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.desktop.cursor;
in
{
	options.userSettings.programs.desktop.cursor.enable = lib.mkEnableOption "cursor";

	config = lib.mkIf cfg.enable {
		home.pointerCursor = {
			enable = true;
			gtk.enable = true;
			x11.enable = true;
			package = pkgs.bibata-cursors;
			name = "Bibata-Modern-Ice";
			size = 24;
		};
	};
}
