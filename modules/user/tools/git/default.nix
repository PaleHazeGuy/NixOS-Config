{ config, lib, secrets, ... }:

let
	cfg = config.userSettings.programs.tools.git;
in
{
	options.userSettings.programs.tools.git.enable = lib.mkEnableOption "git";

	config = lib.mkIf cfg.enable {
		programs.git = {
			enable = true;
			settings.user = {
				name = secrets.main-user.Git.Name;
				email = secrets.main-user.Git.Email;
			};
		};

		programs.lazygit.enable = true;
		programs.gh.enable = true;
	};
}
