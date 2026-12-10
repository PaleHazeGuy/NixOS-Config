{ config, lib, pkgs, ... }:

let
	cfg = config.userSettings.programs.apps.discord;

	sources = lib.importJSON ./sources.json;
	newer = lib.versionOlder pkgs.discord.version sources.version;

	discord = pkgs.discord.override ({
		commandLineArgs = lib.concatStringsSep " " [
			"--ozone-platform-hint=auto"
			"--enable-features=WebRTCPipeWireCapturer"
		];
	} // lib.optionalAttrs newer { source = sources; });

	launcher = ''
		if [ -z "''${DISCORD_UPDATED:-}" ]; then
			latest=$(DISCORD_UPDATE_TIMEOUT=4 ${lib.getExe pkgs.discord-update} latest 2>/dev/null) || latest=
			if [ -n "$latest" ] && [ "$latest" != "${discord.version}" ]; then
				${pkgs.libnotify}/bin/notify-send "Discord" "Updating ${discord.version} to $latest" 2>/dev/null || true
				if nxc update-discord; then
					export DISCORD_UPDATED=1
					exec "$(basename "$0")" "$@"
				fi
			fi
		fi
		exec ${discord}/bin/"$(basename "$0")" "$@"
	'';
in
{
	options.userSettings.programs.apps.discord.enable = lib.mkEnableOption "discord";

	config = lib.mkIf cfg.enable {
		home.packages = [
			discord
			pkgs.discord-update
			(lib.hiPrio (pkgs.symlinkJoin {
				name = "discord-launcher";
				paths = [
					(pkgs.writeShellScriptBin "discord" launcher)
					(pkgs.writeShellScriptBin "Discord" launcher)
					(pkgs.makeDesktopItem {
						name = "discord";
						desktopName = "Discord";
						genericName = "All-in-one cross-platform voice and text chat for gamers";
						comment = "All-in-one voice and text chat for gamers that's free, secure, and works on both your desktop and phone.";
						exec = "Discord %U";
						icon = "discord";
						startupWMClass = "discord";
						categories = [ "Network" "InstantMessaging" ];
						mimeTypes = [ "x-scheme-handler/discord" ];
					})
				];
			}))
		];
	};
}
