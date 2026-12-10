{ writeShellApplication, curl, jq, coreutils, gnused }:

writeShellApplication {
	name = "discord-update";
	runtimeInputs = [ curl jq coreutils gnused ];
	text = builtins.readFile ./discord-update.sh;
}
