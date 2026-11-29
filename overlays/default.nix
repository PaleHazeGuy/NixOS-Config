{ inputs, ... }:

let
	lib = inputs.nixpkgs.lib;

	findOverlays = dir:
		let
			entries = builtins.readDir dir;
		in
		lib.concatLists (lib.mapAttrsToList
			(name: type:
				let path = dir + "/${name}"; in
				if type == "directory" then
					(if builtins.pathExists (path + "/default.nix") then [ path ] else [])
					++ findOverlays path
				else []
			)
			entries);

	overlayPaths = findOverlays ./.;

	loadedOverlays = map (path: import path { inherit inputs; }) overlayPaths;
in
{
	additions = final: _prev: import ../pkgs { pkgs = final; };

	modifications = final: prev:
		lib.foldl' (acc: overlay: acc // (overlay final prev)) {} loadedOverlays;

	stable-packages = final: _prev: {
		stable = import inputs.nixpkgs-stable {
			system = final.system;
			config.allowUnfree = true;
		};
	};
}
