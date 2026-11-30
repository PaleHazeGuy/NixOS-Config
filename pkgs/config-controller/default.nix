{ rustPlatform }:

rustPlatform.buildRustPackage {
	pname = "config-controller";
	version = "0.1.0";
	src = ./.;
	cargoLock.lockFile = ./Cargo.lock;
	meta.mainProgram = "nxc";
}
