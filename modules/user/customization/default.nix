{ config, lib, ... }:

let
	cfg = config.userSettings.customization.theme;

	dir = ./themes + "/${cfg.name}";
	theme = import (dir + "/theme.nix");
	wallpaper = lib.findFirst (f: lib.hasPrefix "wallpaper." f) null
		(builtins.attrNames (builtins.readDir dir));
in
{
	options.userSettings.customization.theme = {
		name = lib.mkOption {
			type = lib.types.enum (builtins.attrNames (builtins.readDir ./themes));
			default = "dark";
		};

		opacity = lib.mkOption {
			type = lib.types.float;
		};

		colors = lib.mkOption {
			type = lib.types.attrsOf lib.types.str;
		};

		wallpaper = lib.mkOption {
			type = lib.types.nullOr lib.types.path;
			readOnly = true;
		};
	};

	config.userSettings.customization.theme = {
		opacity = lib.mkDefault theme.opacity;
		colors = lib.mapAttrs (_: lib.mkDefault) theme.colors;
		wallpaper = if wallpaper == null then null else dir + "/${wallpaper}";
	};
}
