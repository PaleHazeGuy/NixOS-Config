{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.desktop.xdg;
	apps = config.userSettings.defaultApps;

	browsers = {
		"zen-browser" = { desktop = "zen.desktop"; binary = "zen"; };
	};
	explorers = {
		"nautilus" = { desktop = "org.gnome.Nautilus.desktop"; };
	};

	browser = browsers.${apps.browser} or null;
	explorer = explorers.${apps.explorer} or null;
in
{
	options.userSettings.programs.desktop.xdg.enable = lib.mkEnableOption "xdg";

	config = lib.mkIf cfg.enable {
		home.packages = [ pkgs.xdg-utils ];

		xdg.mimeApps = {
			enable = true;
			defaultApplications = lib.mkMerge [
				(lib.mkIf (browser != null) {
					"text/html" = browser.desktop;
					"x-scheme-handler/http" = browser.desktop;
					"x-scheme-handler/https" = browser.desktop;
					"x-scheme-handler/about" = browser.desktop;
					"x-scheme-handler/unknown" = browser.desktop;
				})
				(lib.mkIf (explorer != null) {
					"inode/directory" = explorer.desktop;
				})
			];
		};

		home.sessionVariables = lib.mkIf (browser != null) {
			BROWSER = browser.binary;
		};

		xdg.configFile."mimeapps.list".force = true;
		xdg.dataFile."applications/mimeapps.list".force = true;
	};
}
