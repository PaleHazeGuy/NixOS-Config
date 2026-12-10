{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.desktop."gtk-theme";
	theme = config.userSettings.customization.theme;
	c = theme.colors;

	channel = hex: i: toString (lib.fromHexString (builtins.substring i 2 hex));
	rgba = hex: alpha: "rgba(${channel hex 1}, ${channel hex 3}, ${channel hex 5}, ${toString alpha})";
	clear = hex: rgba hex theme.opacity;

	adwaita = ''
		:root {
			--window-bg-color: ${clear c.background};
			--window-fg-color: ${c.text};
			--view-bg-color: ${clear c.background};
			--view-fg-color: ${c.text};
			--headerbar-bg-color: ${clear c.surface};
			--headerbar-fg-color: ${c.text};
			--headerbar-backdrop-color: ${clear c.surface};
			--sidebar-bg-color: ${clear c.surface};
			--sidebar-fg-color: ${c.text};
			--sidebar-backdrop-color: ${clear c.surface};
			--secondary-sidebar-bg-color: ${clear c.surface};
			--card-bg-color: ${clear c.surfaceHigh};
			--card-fg-color: ${c.text};
			--dialog-bg-color: ${c.surface};
			--dialog-fg-color: ${c.text};
			--popover-bg-color: ${c.surfaceHigh};
			--popover-fg-color: ${c.text};
			--accent-bg-color: ${c.primary};
			--accent-fg-color: ${c.primaryText};
			--accent-color: ${c.primary};
			--destructive-bg-color: ${c.error};
			--destructive-fg-color: ${c.primaryText};
			--error-color: ${c.error};
			--warning-color: ${c.yellow};
			--success-color: ${c.green};
		}

		statuspage,
		statuspage.compact {
			background: none;
		}

		.floating-bar,
		.floating-bar:backdrop {
			background-color: ${c.surfaceHigh};
			color: ${c.text};
		}
	'';

	indexTheme = pkgs.writeText "index.theme" (lib.concatStringsSep "\n" [
		"[Icon Theme]"
		"Name=Adwaita-White"
		"Comment=Adwaita with white folders"
		"Inherits=Adwaita"
		"Directories=scalable/places"
		""
		"[scalable/places]"
		"Context=Places"
		"Size=128"
		"MinSize=1"
		"MaxSize=512"
		"Type=Scalable"
		""
	]);

	whiteFolders = pkgs.runCommand "adwaita-white-folders" { } ''
		src=${pkgs.adwaita-icon-theme}/share/icons/Adwaita/scalable/places
		dst=$out/share/icons/Adwaita-White
		mkdir -p $dst/scalable/places
		for f in $(grep -liE '#(438de6|62a0ea)' $src/*.svg); do
			sed -E \
				-e 's/#(438de6|62a0ea)/${c.text}/gI' \
				-e 's/#a4caee/#f7f8f9/gI' \
				-e 's/#(c0d5ea|afd4ff)/#ffffff/gI' \
				"$f" > $dst/scalable/places/$(basename "$f")
		done
		cp ${indexTheme} $dst/index.theme
	'';

	legacy = ''
		@define-color theme_bg_color ${clear c.background};
		@define-color theme_base_color ${clear c.background};
		@define-color theme_fg_color ${c.text};
		@define-color theme_text_color ${c.text};
		@define-color theme_selected_bg_color ${c.primary};
		@define-color theme_selected_fg_color ${c.primaryText};
	'';
in
{
	options.userSettings.programs.desktop."gtk-theme".enable = lib.mkEnableOption "gtk-theme";

	config = lib.mkIf cfg.enable {
		gtk = {
			enable = true;

			theme = {
				name = "Adwaita-dark";
				package = pkgs.gnome-themes-extra;
			};

			iconTheme = {
				name = "Adwaita-White";
				package = whiteFolders;
			};

			gtk3 = {
				extraConfig.gtk-application-prefer-dark-theme = 1;
				extraCss = legacy;
			};

			gtk4 = {
				extraConfig.gtk-application-prefer-dark-theme = 1;
				extraCss = adwaita;
			};
		};

		home.packages = [ pkgs.adwaita-icon-theme ];

		xdg.dataFile."flatpak/overrides/global".text = lib.concatStringsSep "\n" [
			"[Context]"
			"filesystems=xdg-config/gtk-3.0:ro;xdg-config/gtk-4.0:ro;/nix/store:ro;"
			""
		];

		dconf.settings."org/gnome/desktop/interface" = {
			icon-theme = "Adwaita-White";
			color-scheme = "prefer-dark";
			gtk-theme = "Adwaita-dark";
		};
	};
}
