{ config, lib, pkgs, ... }:

let
	cfg = config.systemSettings.programs.flatpak;
in
{
	options.systemSettings.programs.flatpak.enable = lib.mkEnableOption "flatpak";

	config = lib.mkIf cfg.enable {
		services.flatpak.enable = true;
		system.fsPackages = [ pkgs.bindfs ];

		fileSystems."/usr/share/fonts" = {
			device = "${pkgs.buildEnv {
				name = "system-fonts";
				paths = config.fonts.packages;
				pathsToLink = [ "/share/fonts" ];
			}}/share/fonts";
			fsType = "fuse.bindfs";
			options = [ "ro" "resolve-symlinks" "x-gvfs-hide" ];
		};
	};
}
