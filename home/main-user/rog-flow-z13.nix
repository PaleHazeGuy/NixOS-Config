{
	userSettings = {
		customization.theme.name = "dark";

		defaultApps = {
			terminal = "kitty";
			explorer = "nautilus";
			browser = "chromium";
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
							scale = "1.33";
						}
					];
				};
				quickshell = {
					enable = true;
					bar.scale = 1.2;
				};
			};

			tools = {
				claude-code.enable = true;
				screenshot.enable = true;
			};
			apps = {
				discord.enable = true;
			};
		};
	};

	systemSettings = {
		programs = {
			config-controller.enable = true;
		};
	};
}
