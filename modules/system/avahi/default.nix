{ config, lib, ... }:

let
	cfg = config.systemSettings.programs.avahi;
in
{
	options.systemSettings.programs.avahi.enable = lib.mkEnableOption "avahi";

	config = lib.mkIf cfg.enable {
		services.avahi = {
			enable = true;
			nssmdns4 = true;
		};
	};
}
