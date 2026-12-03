{ config, lib, ... }:

let
	cfg = config.systemSettings.programs.audio;
in
{
	options.systemSettings.programs.audio.enable = lib.mkEnableOption "audio";

	config = lib.mkIf cfg.enable {
		security.rtkit.enable = true;

		services.pipewire = {
			enable = true;
			alsa.enable = true;
			pulse.enable = true;
		};
	};
}
