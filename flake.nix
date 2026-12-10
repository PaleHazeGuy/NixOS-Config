{
	description = "PaleHaze's NixOS";

	inputs = {
		nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
		nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-26.05";
		home-manager = {
			url = "github:nix-community/home-manager";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		ytm-rs = {
			url = "github:grapedjuice/ytm-rs";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		zen-browser = {
			url = "github:youwen5/zen-browser-flake";
			inputs.nixpkgs.follows = "nixpkgs";
		};
	};

	outputs = { self, nixpkgs, home-manager, ... } @ inputs: let
		inherit (self) outputs;
		system = "x86_64-linux";

		secrets = import (
			if builtins.pathExists ./secrets/default.nix
			then ./secrets/default.nix
			else ./template-secrets/default.nix
		);

		specialArgs = {
			inherit inputs outputs secrets;
			helpers = import ./utils { inherit (nixpkgs) lib; };
		};
	in {
		packages.${system} = import ./pkgs { pkgs = nixpkgs.legacyPackages.${system}; };
		overlays = import ./overlays { inherit inputs; };

		nixosConfigurations.rog-flow-z13 = nixpkgs.lib.nixosSystem {
			inherit specialArgs;
			modules = [ ./hosts/rog-flow-z13 ];
		};

		homeConfigurations."${secrets.main-user.User.Name}@nixos" =
			home-manager.lib.homeManagerConfiguration {
				pkgs = nixpkgs.legacyPackages.${system};
				extraSpecialArgs = specialArgs;
				modules = [
					./home/main-user/home.nix
					./home/common
					{ inherit (import ./home/main-user/rog-flow-z13.nix) userSettings; }
				];
			};
	};
}
