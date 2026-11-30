mod build;
mod new_module;
mod package;

use build::Mode;
use new_module::Scope;
use std::{env, path::PathBuf, process::exit};

const USAGE: &str = "usage: nxc <command>

  build --debug            build everything, apply nothing
  build --test             apply NixOS until the next reboot
  new user <path>          new Home Manager module
  new system <path>        new NixOS module

<path> is name or group/name
--no-check  skip the nixpkgs lookup";

fn main() {
    let args: Vec<String> = env::args().skip(1).collect();
    let args: Vec<&str> = args.iter().map(String::as_str).collect();
    let dir = config_dir();

    let result = match args.as_slice() {
        ["build", "--debug"] => build::run(&dir, Mode::Debug),
        ["build", "--test"] => build::run(&dir, Mode::Test),
        ["build"] => Err("switching isn't supported yet, use --debug or --test".to_string()),
        ["new", "user", path] => new_module::create(&dir, Scope::User, path, true),
        ["new", "user", path, "--no-check"] => new_module::create(&dir, Scope::User, path, false),
        ["new", "system", path] => new_module::create(&dir, Scope::System, path, true),
        ["new", "system", path, "--no-check"] => {
            new_module::create(&dir, Scope::System, path, false)
        }
        _ => {
            eprintln!("{USAGE}");
            exit(1);
        }
    };

    if let Err(e) = result {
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
