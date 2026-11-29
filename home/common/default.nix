# Common Home Manager configuration
{ outputs, ... }:
{
	imports = [ ../../modules/user ];

	nixpkgs = {
		overlays = builtins.attrValues outputs.overlays;
		config.allowUnfree = true;
	};
}
