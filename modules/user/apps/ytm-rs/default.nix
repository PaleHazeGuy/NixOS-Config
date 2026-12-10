{ config, lib, pkgs, inputs, ... }:

let
	cfg = config.userSettings.programs.apps.ytm-rs;
in
{
	options.userSettings.programs.apps.ytm-rs.enable = lib.mkEnableOption "ytm-rs";

	config = lib.mkIf cfg.enable {
		home.packages = [
			inputs.ytm-rs.packages.${pkgs.stdenv.hostPlatform.system}.default
		];
	};
}
