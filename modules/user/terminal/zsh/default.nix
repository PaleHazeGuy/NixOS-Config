{ config, lib, helpers, pkgs, ... }:

let
	cfg = config.userSettings.programs.terminal.zsh;
	theme = config.userSettings.customization.theme;
	c = theme.colors;

	colors = lib.concatStrings (lib.mapAttrsToList (name: value: "typeset -g THEME_${lib.toUpper name}=${lib.escapeShellArg value}\n") c);
in
{
	options.userSettings.programs.terminal.zsh.enable = lib.mkEnableOption "zsh";

	config = lib.mkIf cfg.enable {
		programs.zsh = {
			enable = true;

			localVariables.ZLE_RPROMPT_INDENT = 0;

			autosuggestion = {
				enable = true;
				highlight = "fg=${c.outline}";
			};

			syntaxHighlighting = {
				enable = true;
				styles = {
					unknown-token = "fg=${c.error}";
					reserved-word = "fg=${c.magenta}";
					alias = "fg=${c.green}";
					builtin = "fg=${c.green}";
					function = "fg=${c.green}";
					command = "fg=${c.green}";
					precommand = "fg=${c.green},underline";
					path = "fg=${c.text},underline";
					globbing = "fg=${c.blue}";
					history-expansion = "fg=${c.blue}";
					single-hyphen-option = "fg=${c.cyan}";
					double-hyphen-option = "fg=${c.cyan}";
					single-quoted-argument = "fg=${c.yellow}";
					double-quoted-argument = "fg=${c.yellow}";
					dollar-quoted-argument = "fg=${c.yellow}";
					redirection = "fg=${c.magenta}";
					comment = "fg=${c.outline}";
				};
			};

			oh-my-zsh = {
				enable = true;
				plugins = [ "git" "history" "web-search" "copypath" "copyfile" "copybuffer" "dirhistory" "jsontools" ];
			};

			initContent = lib.mkMerge [
				(lib.mkOrder 500 ''
					if [[ -r "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh" ]]; then
						source "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh"
					fi
				'')
				(lib.mkOrder 900 ''
					source ${pkgs.zsh-powerlevel10k}/share/zsh-powerlevel10k/powerlevel10k.zsh-theme
					source ~/.config/zsh/theme.zsh
					if [[ -r ~/.p10k.zsh ]]; then
						source ~/.p10k.zsh
					else
						source ~/.config/zsh/p10k.zsh
					fi
					source ~/.config/zsh/p10k-theme.zsh
					source ~/.config/zsh/pkill.zsh
				'')
			];
		};

		home.file = helpers.mkDotfilesRecursive {
			dir = ./config;
			prefix = ".config/zsh";
		} // {
			".config/zsh/theme.zsh".text = colors;
		};

		home.sessionPath = [ "$HOME/.local/bin" ];

		userSettings.dotconf.extra = [ ".oh-my-zsh" ];
	};
}
