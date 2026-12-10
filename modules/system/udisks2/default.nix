{ config, lib, ... }:

let
	cfg = config.systemSettings.programs.udisks2;
in
{
	options.systemSettings.programs.udisks2.enable = lib.mkEnableOption "udisks2";

	config = lib.mkIf cfg.enable {
		services.udisks2.enable = true;
	};
}
