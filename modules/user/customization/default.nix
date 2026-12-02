{ config, lib, ... }:

let
	cfg = config.userSettings.customization.theme;

	dir = ./themes + "/${cfg.name}";
	wallpaper = lib.findFirst (f: lib.hasPrefix "wallpaper." f) null
		(builtins.attrNames (builtins.readDir dir));
in
{
	options.userSettings.customization.theme = {
		name = lib.mkOption {
			type = lib.types.enum (builtins.attrNames (builtins.readDir ./themes));
			default = "dark";
		};

		overrides = lib.mkOption {
			type = lib.types.attrsOf lib.types.str;
			default = { };
		};

		colors = lib.mkOption {
			type = lib.types.attrsOf lib.types.str;
			readOnly = true;
		};

		wallpaper = lib.mkOption {
			type = lib.types.nullOr lib.types.path;
			readOnly = true;
		};
	};

	config.userSettings.customization.theme = {
		colors = import (dir + "/colors.nix") // cfg.overrides;
		wallpaper = if wallpaper == null then null else dir + "/${wallpaper}";
	};
}
