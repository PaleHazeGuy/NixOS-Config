{ config, lib, ... }:

let
	cfg = config.systemSettings.programs.gvfs;
in
{
	options.systemSettings.programs.gvfs.enable = lib.mkEnableOption "gvfs";

	config = lib.mkIf cfg.enable {
		services.gvfs.enable = true;
	};
}
