{ config, lib, helpers, pkgs, ... }:

let
	cfg = config.userSettings.programs.desktop.hyprland;
	apps = config.userSettings.defaultApps;
	theme = config.userSettings.customization.theme;
	toRgba = hex: "rgba(${lib.removePrefix "#" hex}ff)";

	awww = lib.getExe' pkgs.awww;
	wallpaperCmd = "sh -c '${awww "awww"} query >/dev/null 2>&1 || ${awww "awww-daemon"} & until ${awww "awww"} query >/dev/null 2>&1; do sleep 0.2; done; ${awww "awww"} img --transition-type none ${theme.wallpaper}'";

	moduleNames = lib.mapAttrsToList (name: _: lib.removeSuffix ".lua" name) (builtins.readDir ./config/modules);
in
{
	options.userSettings.programs.desktop.hyprland = {
		enable = lib.mkEnableOption "hyprland";

		kbLayout = lib.mkOption {
			type = lib.types.str;
			default = "us";
		};

		kbOptions = lib.mkOption {
			type = lib.types.str;
			default = "";
		};

		autostart = lib.mkOption {
			type = lib.types.listOf lib.types.str;
			default = [ ];
		};

		gaps = {
			inner = lib.mkOption {
				type = lib.types.int;
				default = 4;
			};
			outer = lib.mkOption {
				type = lib.types.int;
				default = 8;
			};
		};

		monitors = lib.mkOption {
			type = lib.types.listOf (lib.types.submodule {
				options = {
					output = lib.mkOption { type = lib.types.str; default = ""; };
					mode = lib.mkOption { type = lib.types.str; default = "preferred"; };
					position = lib.mkOption { type = lib.types.str; default = "auto"; };
					scale = lib.mkOption { type = lib.types.either lib.types.number lib.types.str; default = "auto"; };
				};
			});
			default = [ { } ];
		};
	};

	config = lib.mkIf cfg.enable {
		wayland.windowManager.hyprland = {
			enable = true;
			configType = "lua";
			portalPackage = null;
			extraConfig = ''
				for _, name in ipairs({ ${lib.concatMapStringsSep ", " builtins.toJSON moduleNames} }) do
					require("modules." .. name)
				end
			'';
		};

		home.file = helpers.mkDotfilesRecursive {
			dir = ./config/modules;
			prefix = ".config/hypr/modules";
		} // {
			".config/hypr/modules/settings.lua".text = "return ${helpers.toLua ({
				inherit (apps) terminal explorer;
				screenshot = lib.getExe pkgs.hyprshot;
				fnkeys = lib.getExe pkgs.fnkeys;
				inherit (cfg) monitors;
				kb_layout = cfg.kbLayout;
				kb_options = cfg.kbOptions;
				inherit (cfg) autostart;
				colors = lib.mapAttrs (_: toRgba) theme.colors;
				gaps_in = cfg.gaps.inner;
				gaps_out = cfg.gaps.outer;
			} // lib.optionalAttrs (theme.wallpaper != null) { wallpaper = wallpaperCmd; }
			// lib.optionalAttrs (config.home.pointerCursor != null) {
				cursor = { inherit (config.home.pointerCursor) name size; };
			})}\n";
		};

		home.packages = [ pkgs.brightnessctl ];
	};
}
