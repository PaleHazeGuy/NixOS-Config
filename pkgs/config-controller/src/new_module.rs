use crate::package;
use std::{
    fs,
    io::Write,
    path::{Path, PathBuf},
};

const TEMPLATE: &str = r#"{ config, lib, pkgs, ... }:

let
	cfg = config.@OPTION@;
in
{
	options.@OPTION@.enable = lib.mkEnableOption "@NAME@";

	config = lib.mkIf cfg.enable {
		@PACKAGES@ = [ pkgs.@NAME@ ];
	};
}
"#;

#[derive(Clone, Copy)]
pub enum Scope {
    User,
    System,
}

impl Scope {
    fn folder(self) -> &'static str {
        match self {
            Scope::User => "user",
            Scope::System => "system",
        }
    }

    fn settings(self) -> &'static str {
        match self {
            Scope::User => "userSettings",
            Scope::System => "systemSettings",
        }
    }

    fn packages(self) -> &'static str {
        match self {
            Scope::User => "home.packages",
            Scope::System => "environment.systemPackages",
        }
    }
}

/// path is "name" for a standalone module, or "group/name"
pub fn create(config_dir: &Path, scope: Scope, path: &str, check: bool) -> Result<(), String> {
    let mut parts: Vec<String> = path.split('/').map(String::from).collect();
    if !parts.iter().all(|part| valid_name(part)) {
        return Err(format!("invalid module path '{path}'"));
    }
    if !config_dir.join("flake.nix").is_file() {
        return Err(format!("no flake.nix in {}", config_dir.display()));
    }

    let last = parts.len() - 1;
    if check {
        parts[last] = package::resolve(config_dir, &parts[last])?;
    }
    let name = &parts[last];
    let enable = format!("programs.{}.enable", parts.join("."));
    let option = format!("{}.programs.{}", scope.settings(), parts.join("."));

    let modules = config_dir.join("modules").join(scope.folder());
    let dir = modules.join(parts.join("/"));
    let file = dir.join("default.nix");

    // a module that was moved by hand can still declare this option
    if let Some(other) = find_declaration(&modules, &format!("options.{option}.enable"))? {
        return Err(format!(
            "{option} is already declared in {}",
            other.display()
        ));
    }
    if file.exists() {
        return Err(format!("{} already exists", file.display()));
    }

    let text = TEMPLATE
        .replace("@OPTION@", &option)
        .replace("@PACKAGES@", scope.packages())
        .replace("@NAME@", name);

    fs::create_dir_all(&dir).map_err(|e| format!("{}: {e}", dir.display()))?;
    fs::File::options()
        .write(true)
        .create_new(true)
        .open(&file)
        .and_then(|mut f| f.write_all(text.as_bytes()))
        .map_err(|e| format!("{}: {e}", file.display()))?;

    println!("created {}", file.display());
    println!("enable in {}: {enable} = true;", scope.settings());
    Ok(())
}

fn find_declaration(dir: &Path, needle: &str) -> Result<Option<PathBuf>, String> {
    let entries = fs::read_dir(dir).map_err(|e| format!("{}: {e}", dir.display()))?;
    for entry in entries {
        let path = entry.map_err(|e| format!("{}: {e}", dir.display()))?.path();
        if path.is_dir() {
            if let Some(found) = find_declaration(&path, needle)? {
                return Ok(Some(found));
            }
        } else if path.extension().is_some_and(|ext| ext == "nix") {
            let text = fs::read_to_string(&path).map_err(|e| format!("{}: {e}", path.display()))?;
            if text.contains(needle) {
                return Ok(Some(path));
            }
        }
    }
    Ok(None)
}

pub fn valid_name(name: &str) -> bool {
    name.starts_with(|c: char| c.is_ascii_alphabetic() || c == '_')
        && name
            .chars()
            .all(|c| c.is_ascii_alphanumeric() || c == '-' || c == '_')
}
