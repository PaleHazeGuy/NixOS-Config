# Common configuration for all hosts
{ outputs, secrets, ... }:
{
	nixpkgs = {
		overlays = builtins.attrValues outputs.overlays;
		config.allowUnfree = true;
	};

	nix.settings.experimental-features = [ "nix-command" "flakes" ];

	boot.loader = {
		grub = {
			enable = true;
			efiSupport = true;
			useOSProber = true;
			device = "nodev";
		};
		efi.canTouchEfiVariables = true;
	};

	users.users.${secrets.main-user.User.Name} = {
		isNormalUser = true;
		description = secrets.main-user.User.Description;
		extraGroups = [ "networkmanager" "wheel" "input" ];
	};

	systemSettings = {
		programs = {
			audio.enable = true;
			power-profiles.enable = true;
			zsh.enable = true;
		};
	};
}
