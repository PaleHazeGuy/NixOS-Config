{ pkgs, ... }:
{
	imports = [ ./hardware-configuration.nix ];

	networking.hostName = "nixos";
	networking.networkmanager.enable = true;

	boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
	boot.kernelModules = [ "kvm-amd" ];
	boot.kernelParams = [ "amdgpu.runpm=0" ];
	boot.kernel.sysctl = {
		"vm.swappiness" = 100;
		"vm.page-cluster" = 0;
	};

	services.udev.extraRules = ''
		ENV{ID_FS_UUID}=="2C902A049029D4DC", ENV{UDISKS_IGNORE}="1"
		ENV{ID_FS_UUID}=="60E6B7D6E6B7AAA4", ENV{UDISKS_IGNORE}="1"
	'';

	time.timeZone = "Asia/Bangkok";
	i18n.defaultLocale = "en_US.UTF-8";
	i18n.extraLocaleSettings = {
		LC_ADDRESS = "en_US.UTF-8";
		LC_IDENTIFICATION = "en_US.UTF-8";
		LC_MEASUREMENT = "en_US.UTF-8";
		LC_MONETARY = "en_US.UTF-8";
		LC_NAME = "en_US.UTF-8";
		LC_NUMERIC = "en_US.UTF-8";
		LC_PAPER = "en_US.UTF-8";
		LC_TELEPHONE = "en_US.UTF-8";
		LC_TIME = "en_US.UTF-8";
	};

	services.logind.settings.Login = {
		HandleLidSwitch = "lock";
		HandleLidSwitchExternalPower = "lock";
		HandleLidSwitchDocked = "lock";
		RuntimeDirectorySize = "25%";
	};

	zramSwap = {
		enable = true;
		memoryPercent = 50;
		algorithm = "zstd";
	};

	services.earlyoom = {
		enable = true;
		freeMemThreshold = 5;
		freeSwapThreshold = 10;
		enableNotifications = true;
	};

	environment.systemPackages = [ pkgs.git pkgs.wget ];

	# Release of the first install. Do not change.
	system.stateVersion = "25.05";
}
