mod build;
mod dotconf;
mod enable;
mod git;
mod new_module;
mod nix_edit;
mod package;
mod prompt;

use build::{Mode, Options};
use std::{env, path::PathBuf, process::exit};

const USAGE: &str = "usage: nxc <command>

  build                    build, back up ~/.config, then switch NixOS and Home Manager
  build --debug            build everything, apply nothing
  build --test             apply NixOS and mount the Home Manager ~/.config until the next reboot
  build --live             only mount the Home Manager ~/.config, reload hyprland and quickshell
  --backup                 with --debug: also run dotconf backup
  --yes                    skip the confirmation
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
        ["build", "--nxc"] => build::update_nxc(&dir),
        ["build", flags @ ..] => build_command(&dir, flags),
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

fn build_command(dir: &std::path::Path, flags: &[&str]) -> Result<(), String> {
    let mut mode = None;
    let mut backup = false;
    let mut yes = false;
    for flag in flags {
        let chosen = match *flag {
            "--debug" => Some(Mode::Debug),
            "--test" => Some(Mode::Test),
            "--live" => Some(Mode::Live),
            "--backup" => {
                backup = true;
                None
            }
            "--yes" => {
                yes = true;
                None
            }
            other => return Err(format!("unknown flag {other}")),
        };
        if chosen.is_some() {
            if mode.is_some() {
                return Err("use only one of --debug, --test and --live".to_string());
            }
            mode = chosen;
        }
    }
    let mode = mode.unwrap_or(Mode::Switch);
    build::run(dir, Options { mode, backup, yes })
}

fn config_dir() -> PathBuf {
    match env::var_os("NIX_CONFIG_DIR") {
        Some(dir) => PathBuf::from(dir),
        None => PathBuf::from(env::var_os("HOME").unwrap_or_default()).join("nixos-config-v2"),
    }
}
