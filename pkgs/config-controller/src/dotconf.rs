use crate::build::{only_name, NIX_FLAGS};
use std::{
    collections::BTreeSet,
    env, fs,
    path::{Path, PathBuf},
    process::Command,
};

const SUFFIX: &str = ".beforeflake";

/// Moves existing `~/.config` entries aside so Home Manager can link over them.
pub fn run(config_dir: &Path, mode: &str) -> Result<(), String> {
    let config = PathBuf::from(env::var_os("HOME").ok_or("HOME is not set")?).join(".config");
    match mode {
        "backup" => backup(config_dir, &config),
        "restore" => restore(&config),
        _ => Err("expected backup or restore".to_string()),
    }
}

fn backup(config_dir: &Path, config: &Path) -> Result<(), String> {
    for name in managed(config_dir)? {
        let real = config.join(&name);
        let saved = config.join(format!("{name}{SUFFIX}"));

        if fs::symlink_metadata(&real).is_err() {
            println!("skip {name}: nothing there");
        } else if real.is_symlink() {
            println!("skip {name}: already a symlink");
        } else if saved.exists() {
            println!("skip {name}: {} exists, not overwriting", saved.display());
        } else {
            fs::rename(&real, &saved).map_err(|e| format!("{name}: {e}"))?;
            println!("backup {name}");
        }
    }
    Ok(())
}

fn restore(config: &Path) -> Result<(), String> {
    let entries = fs::read_dir(config).map_err(|e| format!("{}: {e}", config.display()))?;
    for entry in entries.flatten() {
        let file_name = entry.file_name().to_string_lossy().into_owned();
        let Some(name) = file_name.strip_suffix(SUFFIX) else {
            continue;
        };
        let real = config.join(name);

        match fs::symlink_metadata(&real) {
            Ok(meta) if meta.is_symlink() => {
                fs::remove_file(&real).map_err(|e| format!("{name}: {e}"))?;
            }
            Ok(_) => {
                println!("skip {name}: a real copy is there, not overwriting");
                continue;
            }
            Err(_) => {}
        }
        fs::rename(entry.path(), &real).map_err(|e| format!("{name}: {e}"))?;
        println!("restore {name}");
    }
    Ok(())
}

/// Returns the top-level `~/.config` names that the Home Manager config writes.
fn managed(config_dir: &Path) -> Result<BTreeSet<String>, String> {
    let home = only_name(config_dir, "homeConfigurations")?;
    let output = Command::new("nix")
        .args(NIX_FLAGS)
        .args(["eval", "--json"])
        .arg(format!(
            "{}#homeConfigurations.\"{home}\".config.home.file",
            config_dir.display()
        ))
        .args(["--apply", "builtins.attrNames"])
        .output()
        .map_err(|e| format!("cannot run nix: {e}"))?;
    if !output.status.success() {
        let stderr = String::from_utf8_lossy(&output.stderr);
        return Err(format!("nix eval failed\n{}", stderr.trim()));
    }

    let paths: Vec<String> =
        parse_names(&String::from_utf8_lossy(&output.stdout)).ok_or("unexpected nix output")?;
    Ok(paths
        .iter()
        .filter_map(|path| config_relative(path))
        .filter_map(|rest| rest.split('/').next())
        .map(String::from)
        .collect())
}

/// Strips the `.config/` prefix from a key, which is relative or absolute.
fn config_relative(path: &str) -> Option<&str> {
    let start = if path.starts_with(".config/") {
        0
    } else {
        path.find("/.config/")? + 1
    };
    Some(&path[start + ".config/".len()..])
}

/// Parses a flat JSON list of strings, so no JSON crate is needed.
fn parse_names(json: &str) -> Option<Vec<String>> {
    let inner = json.trim().strip_prefix('[')?.strip_suffix(']')?;
    if inner.trim().is_empty() {
        return Some(Vec::new());
    }
    inner
        .split(',')
        .map(|item| {
            let item = item.trim();
            Some(item.strip_prefix('"')?.strip_suffix('"')?.to_string())
        })
        .collect()
}
