{ ... }:
{
	imports = [
		../common
		../../modules/system
		./configuration.nix
	];

	inherit (import ../../home/main-user/rog-flow-z13.nix) systemSettings;
}
