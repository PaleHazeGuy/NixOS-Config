# Common configuration for all hosts
{ outputs, secrets, ... }:
{
	nixpkgs = {
		overlays = builtins.attrValues outputs.overlays;
		config.allowUnfree = true;
	};

	nix = {
		settings = {
			experimental-features = [ "nix-command" "flakes" ];
			trusted-users = [ "root" secrets.main-user.User.Name ];
		};
		gc = {
			automatic = true;
			options = "--delete-older-than 30d";
		};
		optimise.automatic = true;
	};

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
			avahi.enable = true;
			flatpak.enable = true;
			fonts.enable = true;
			gvfs.enable = true;
			hardware.asus.enable = true;
			nix-ld.enable = true;
			portal.enable = true;
			power-profiles.enable = true;
			steam.enable = true;
			theming.enable = true;
			udisks2.enable = true;
			zsh.enable = true;
		};
	};
}
