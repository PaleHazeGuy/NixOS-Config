{ config, lib, helpers, pkgs, ... }:

let
	cfg = config.userSettings.programs.desktop.hyprland;
	apps = config.userSettings.defaultApps;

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
			".config/hypr/modules/settings.lua".text = "return ${helpers.toLua {
				inherit (apps) terminal explorer;
				inherit (cfg) monitors;
				kb_layout = cfg.kbLayout;
				kb_options = cfg.kbOptions;
				gaps_in = cfg.gaps.inner;
				gaps_out = cfg.gaps.outer;
			}}\n";
		};

		home.packages = [ pkgs.brightnessctl ];
	};
}
