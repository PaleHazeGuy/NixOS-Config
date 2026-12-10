{
	userSettings = {
		customization.theme.name = "dark";

		defaultApps = {
			terminal = "kitty";
			explorer = "nautilus";
			browser = "zen-browser";
		};

		programs = {
			development = {
				rust.enable = true;
			};

			editor = {
				neovim.enable = true;
				vscode-fhs.enable = true;
			};

			desktop = {
				cursor.enable = true;
				gtk-theme.enable = true;
				wl-clipboard.enable = true;
				xdg.enable = true;
				hyprland = {
					enable = true;
					kbLayout = "us,th";
					kbOptions = "grp:win_space_toggle";
					gaps = {
						inner = 4;
						outer = 8;
					};
					monitors = [
						{
							output = "";
							mode = "preferred";
							position = "auto";
							scale = "1.25";
						}
					];
				};
				quickshell = {
					enable = true;
					bar.scale = 1.2;
				};
			};

			browser = {
				zen-browser.enable = true;
			};

			tools = {
				claude-code.enable = true;
				screenshot.enable = true;
			};
			apps = {
				claude-code.enable = true;
				discord.enable = true;
				ytm-rs.enable = true;
			};
		};
	};

	systemSettings = {
		programs = {
			config-controller.enable = true;
		};
	};
}
