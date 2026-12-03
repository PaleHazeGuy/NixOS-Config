# Common Home Manager configuration
{ outputs, ... }:
{
	imports = [ ../../modules/user ];

	nixpkgs = {
		overlays = builtins.attrValues outputs.overlays;
		config.allowUnfree = true;
	};

	userSettings = {
		programs = {
			browser = {
				chromium.enable = true;
			};

			explorer = {
				nautilus.enable = true;
			};

			terminal = {
				kitty.enable = true;
				zsh.enable = true;
			};

			tools = {
				git.enable = true;
			};
		};
	};
}
