use crate::{enable, package, prompt};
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
    pub fn folder(self) -> &'static str {
        match self {
            Scope::User => "user",
            Scope::System => "system",
        }
    }

    pub fn settings(self) -> &'static str {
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

/// creates a module, then runs the same steps as `nxc enable`
/// path is "name" for a standalone module, or "group/name".
/// Asks for the scope when it isn't given.
pub fn run(config_dir: &Path, path: &str, scope: Option<Scope>, check: bool) -> Result<(), String> {
    let mut parts: Vec<String> = path.split('/').map(String::from).collect();
    if !parts.iter().all(|part| valid_name(part)) {
        return Err(format!("invalid module path '{path}'"));
    }
    if !config_dir.join("flake.nix").is_file() {
        return Err(format!("no flake.nix in {}", config_dir.display()));
    }

    let last = parts.len() - 1;
    if used_existing(config_dir, &parts[last])? {
        return Ok(());
    }
    if check {
        let name = package::resolve(config_dir, &parts[last])?;
        // a picked suggestion may be a module we already have
        if name != parts[last] {
            parts[last] = name;
            if used_existing(config_dir, &parts[last])? {
                return Ok(());
            }
        }
    }

    let scope = match scope {
        Some(scope) => scope,
        None if prompt::choose("create as:", &["user", "system"])? == 0 => Scope::User,
        None => Scope::System,
    };
    let module = create(config_dir, scope, &parts)?;
    enable::apply(config_dir, scope, &module, true).map_err(|e| {
        format!(
            "{e}\nthe module was kept, finish with: nxc enable {}/{}",
            scope.folder(),
            parts.join("/")
        )
    })
}

/// offers modules already called `name`; true if one was enabled instead
fn used_existing(config_dir: &Path, name: &str) -> Result<bool, String> {
    let mut found = Vec::new();
    for scope in [Scope::User, Scope::System] {
        let root = config_dir.join("modules").join(scope.folder());
        let mut modules = Vec::new();
        find_modules(&root, name, &mut modules)?;
        modules.sort();
        for module in modules {
            let folder = module.parent().unwrap_or(&module);
            let path = folder.strip_prefix(&root).unwrap_or(folder).display();
            let label = format!("enable {}/{path}", scope.folder());
            found.push((label, scope, module));
        }
    }
    if found.is_empty() {
        return Ok(false);
    }

    let mut options: Vec<&str> = found.iter().map(|(label, ..)| label.as_str()).collect();
    options.extend(["create another anyway", "cancel"]);
    let choice = prompt::choose(&format!("'{name}' already exists:"), &options)?;

    if let Some((_, scope, module)) = found.get(choice) {
        enable::apply(config_dir, *scope, module, false)?;
        return Ok(true);
    }
    if choice == found.len() {
        return Ok(false);
    }
    Err("cancelled".to_string())
}

fn find_modules(dir: &Path, name: &str, found: &mut Vec<PathBuf>) -> Result<(), String> {
    let entries = fs::read_dir(dir).map_err(|e| format!("{}: {e}", dir.display()))?;
    for entry in entries {
        let path = entry.map_err(|e| format!("{}: {e}", dir.display()))?.path();
        if !path.is_dir() {
            continue;
        }
        let module = path.join("default.nix");
        let matches = path
            .file_name()
            .is_some_and(|folder| folder.eq_ignore_ascii_case(name));
        if matches && module.is_file() {
            found.push(module);
        }
        find_modules(&path, name, found)?;
    }
    Ok(())
}

fn create(config_dir: &Path, scope: Scope, parts: &[String]) -> Result<PathBuf, String> {
    let last = parts.len() - 1;
    let name = &parts[last];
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
    Ok(file)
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
