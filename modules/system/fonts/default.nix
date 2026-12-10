{ config, lib, pkgs, ... }:

let
	cfg = config.systemSettings.programs.fonts;
in
{
	options.systemSettings.programs.fonts.enable = lib.mkEnableOption "fonts";

	config = lib.mkIf cfg.enable {
		fonts.packages = [
			pkgs.noto-fonts
			pkgs.noto-fonts-cjk-sans
			pkgs.noto-fonts-color-emoji
			pkgs.sarabun-font
		];

		fonts.fontconfig.defaultFonts = {
			sansSerif = [ "DejaVu Sans" "Noto Sans Thai" "Sarabun" ];
			serif = [ "DejaVu Serif" "Noto Serif Thai" "Sarabun" ];
			monospace = [ "DejaVu Sans Mono" "Noto Sans Thai" ];
		};
	};
}
