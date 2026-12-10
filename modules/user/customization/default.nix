{ config, lib, pkgs, ... }:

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

		font = {
			name = lib.mkOption {
				type = lib.types.str;
			};
			package = lib.mkOption {
				type = lib.types.str;
			};
		};

		colors = lib.mkOption {
			type = lib.types.attrsOf lib.types.str;
		};

		wallpaper = lib.mkOption {
			type = lib.types.nullOr lib.types.path;
			readOnly = true;
		};
	};

	config.home.packages = [
		(lib.attrByPath (lib.splitString "." cfg.font.package) (throw "no package ${cfg.font.package} in nixpkgs") pkgs)
	];

	config.fonts.fontconfig.enable = true;

	config.xdg.configFile."fontconfig/conf.d/60-thai.conf".text = ''
		<fontconfig>
			<match target="pattern">
				<test name="family" qual="any"><string>${cfg.font.name}</string></test>
				<edit name="family" mode="append" binding="strong"><string>Noto Sans Thai</string></edit>
			</match>
		</fontconfig>
	'';

	config.userSettings.customization.theme = {
		opacity = lib.mkDefault theme.opacity;
		font.name = lib.mkDefault theme.font.name;
		font.package = lib.mkDefault theme.font.package;
		colors = lib.mapAttrs (_: lib.mkDefault) theme.colors;
		wallpaper = if wallpaper == null then null else dir + "/${wallpaper}";
	};
}
