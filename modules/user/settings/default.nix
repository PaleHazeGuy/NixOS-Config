{ lib, ... }:

{
	options.userSettings.defaultApps = {
		terminal = lib.mkOption {
			type = lib.types.str;
			default = "kitty";
		};
		explorer = lib.mkOption {
			type = lib.types.str;
			default = "nautilus";
		};
		browser = lib.mkOption {
			type = lib.types.str;
			default = "chromium";
		};
	};
}
