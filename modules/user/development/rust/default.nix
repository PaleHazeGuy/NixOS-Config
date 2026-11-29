{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.development.rust;
in
{
	options.userSettings.programs.development.rust.enable = lib.mkEnableOption "rust";

	config = lib.mkIf cfg.enable {
		home.packages = with pkgs; [
			cargo
			rustc
			rustfmt
			clippy
			rust-analyzer
			gcc
		];

		home.sessionVariables.RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";
	};
}
