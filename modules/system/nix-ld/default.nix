{ config, lib, ... }:

let
	cfg = config.systemSettings.programs.nix-ld;
in
{
	options.systemSettings.programs.nix-ld.enable = lib.mkEnableOption "nix-ld";

	config = lib.mkIf cfg.enable {
		programs.nix-ld.enable = true;
	};
}
