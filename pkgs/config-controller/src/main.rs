mod build;
mod dotconf;
mod enable;
mod git;
mod new_module;
mod nix_edit;
mod package;
mod prompt;

use build::Mode;
use std::{env, path::PathBuf, process::exit};

const USAGE: &str = "usage: nxc <command>

  build --debug            build everything, apply nothing
  build --test             apply NixOS until the next reboot
  build <mode> --backup    after a good build, run dotconf backup
  build --nxc              reinstall nxc itself
  dotconf backup|restore   move ~/.config entries aside for Home Manager, or back
  new <path>               create a module, then enable it
  enable <path>            enable or disable a module

<path> is name or group/name
--no-check  skip the nixpkgs lookup";

fn main() {
    let args: Vec<String> = env::args().skip(1).collect();
    let args: Vec<&str> = args.iter().map(String::as_str).collect();
    let dir = config_dir();

    let result = match args.as_slice() {
        ["build", "--debug"] => build::run(&dir, Mode::Debug),
        ["build", "--test"] => build::run(&dir, Mode::Test),
        ["build", "--debug", "--backup"] => {
            build::run(&dir, Mode::Debug).and_then(|()| dotconf::run(&dir, "backup"))
        }
        ["build", "--test", "--backup"] => {
            build::run(&dir, Mode::Test).and_then(|()| dotconf::run(&dir, "backup"))
        }
        ["build", "--nxc"] => build::update_nxc(&dir),
        ["build"] => Err("switching isn't supported yet, use --debug or --test".to_string()),
        ["dotconf", mode] => dotconf::run(&dir, mode),
        ["enable", path] => enable::run(&dir, path),
        ["new", path] => new_module::run(&dir, path, None, true),
        ["new", path, "--no-check"] => new_module::run(&dir, path, None, false),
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
