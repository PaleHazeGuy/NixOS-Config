{ config, secrets, ... }:
{
	home.username = secrets.main-user.User.Name;
	home.homeDirectory = "/home/${config.home.username}";

	# Do not change without reading the Home Manager release notes.
	home.stateVersion = "26.05";

	programs.home-manager.enable = true;
}
