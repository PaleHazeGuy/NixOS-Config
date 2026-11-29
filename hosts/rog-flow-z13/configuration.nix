{ pkgs, ... }:
{
	imports = [ ./hardware-configuration.nix ];

	networking.hostName = "nixos";
	networking.networkmanager.enable = true;

	time.timeZone = "Asia/Bangkok";
	i18n.defaultLocale = "en_US.UTF-8";

	environment.systemPackages = [ pkgs.git ];

	# Release of the first install. Do not change.
	system.stateVersion = "25.05";
}
