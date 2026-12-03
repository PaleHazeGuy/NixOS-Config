{ config, lib, pkgs, secrets, ... }:

let
	cfg = config.systemSettings.programs.zsh;
in
{
	options.systemSettings.programs.zsh.enable = lib.mkEnableOption "zsh";

	config = lib.mkIf cfg.enable {
		programs.zsh.enable = true;

		programs.zsh.interactiveShellInit = ''
			setopt auto_cd

			_fuzzy_cd_accept() {
				setopt localoptions extendedglob
				local w=''${BUFFER%% *}
				if [[ -n $BUFFER && $BUFFER != *' '* && $BUFFER != */* ]] && ! whence -- $w >/dev/null 2>&1 && [[ ! -d $w ]]; then
					local m=( (#i)$w*(N-/) )
					(( $#m == 1 )) && BUFFER="cd -- ''${(q)m[1]}"
				fi
				zle .accept-line
			}
			zle -N accept-line _fuzzy_cd_accept

			pkill() {
				command pkill "$@" && return 0
				local rc=$?
				[[ $rc -ne 1 ]] && return $rc
				local name="''${@[-1]}"
				[[ -z $name || $name == -* ]] && return $rc
				local app found=1
				for app in ''${(f)"$(flatpak ps --columns=application 2>/dev/null)"}; do
					if [[ ''${app:l} == *''${name:l}* ]]; then
						flatpak kill "$app" && found=0
					fi
				done
				return $found
			}
		'';

		users.users.${secrets.main-user.User.Name}.shell = pkgs.zsh;
	};
}
