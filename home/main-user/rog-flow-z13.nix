{
	userSettings = {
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
				hyprland.enable = true;
			};
		};
	};

	systemSettings = {
		programs = {
			config-controller.enable = true;
		};
	};
}
