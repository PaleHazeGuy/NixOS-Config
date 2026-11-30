mod new_module;
mod package;

use new_module::Scope;
use std::{env, path::PathBuf, process::exit};

const USAGE: &str = "usage: nxc <command>

  build [--test|--debug]   print rebuild commands
  new user <path>          new Home Manager module
  new system <path>        new NixOS module

<path> is name or group/name
--no-check  skip the nixpkgs lookup";

fn main() {
    let args: Vec<String> = env::args().skip(1).collect();
    let args: Vec<&str> = args.iter().map(String::as_str).collect();

    match args.as_slice() {
        ["build"] => build("switch"),
        ["build", "--test"] => build("test"),
        ["build", "--debug"] => build("dry-activate"),
        ["new", "user", path] => new(Scope::User, path, true),
        ["new", "user", path, "--no-check"] => new(Scope::User, path, false),
        ["new", "system", path] => new(Scope::System, path, true),
        ["new", "system", path, "--no-check"] => new(Scope::System, path, false),
        _ => {
            eprintln!("{USAGE}");
            exit(1);
        }
    }
}

fn new(scope: Scope, path: &str, check: bool) {
    if let Err(e) = new_module::create(&config_dir(), scope, path, check) {
        eprintln!("error: {e}");
        exit(1);
    }
}

fn config_dir() -> PathBuf {
    match env::var_os("NIX_CONFIG_DIR") {
        Some(dir) => PathBuf::from(dir),
        None => PathBuf::from(env::var_os("HOME").unwrap_or_default()).join("nixos-config-v2"),
    }
}

// TODO: actually run these, read host/user from the flake
fn build(mode: &str) {
    let dir = config_dir();
    let dir = dir.display();

    println!("sudo nixos-rebuild {mode} --flake {dir}#rog-flow-z13");

    if mode == "switch" {
        println!("nix run home-manager -- switch --flake {dir}#<user>@nixos");
    }
}
