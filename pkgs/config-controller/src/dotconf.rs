use crate::build::{only_name, NIX_FLAGS};
use std::{
    collections::BTreeSet,
    env, fs,
    path::{Path, PathBuf},
    process::Command,
};

const SUFFIX: &str = ".beforeflake";

/// Moves existing files that Home Manager writes aside, so it can link over them.
pub fn run(config_dir: &Path, mode: &str) -> Result<(), String> {
    let home = PathBuf::from(env::var_os("HOME").ok_or("HOME is not set")?);
    match mode {
        "backup" => backup(config_dir, &home),
        "restore" => restore(&home),
        _ => Err("expected backup or restore".to_string()),
    }
}

fn backup(config_dir: &Path, home: &Path) -> Result<(), String> {
    for name in managed(config_dir)? {
        let real = home.join(&name);
        let saved = home.join(format!("{name}{SUFFIX}"));

        if fs::symlink_metadata(&real).is_err() {
            println!("skip {name}: nothing there");
        } else if is_mount(&real) {
            println!("skip {name}: mounted, unmount it first");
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

/// Returns whether something is mounted on `path`, which can be a file.
pub fn is_mount(path: &Path) -> bool {
    mount_root(path).is_some()
}

/// Returns whether `path` holds a bind mount of the Home Manager files.
pub fn is_home_mount(path: &Path) -> bool {
    mount_root(path).is_some_and(|root| is_home_root(&root))
}

/// Returns whether a mount source is a Home Manager folder or generated file.
fn is_home_root(root: &str) -> bool {
    root.starts_with("/nix/store/")
        && (root.contains("home-manager-files") || root.contains("-hm_"))
}

/// Returns the source of the newest mount on `path`.
fn mount_root(path: &Path) -> Option<String> {
    let info = fs::read_to_string("/proc/self/mountinfo").ok()?;
    parse_mount_root(&info, &path.to_string_lossy())
}

/// Looks `path` up in the text of `/proc/self/mountinfo`.
fn parse_mount_root(info: &str, path: &str) -> Option<String> {
    info.lines()
        .rev()
        .map(|line| line.split(' '))
        .find_map(|mut fields| match (fields.nth(3), fields.next()) {
            (Some(root), Some(at)) if at == path => Some(root.to_string()),
            _ => None,
        })
}

fn restore(home: &Path) -> Result<(), String> {
    for dir in [home.to_path_buf(), home.join(".config")] {
        restore_in(&dir)?;
    }
    Ok(())
}

fn restore_in(dir: &Path) -> Result<(), String> {
    let Ok(entries) = fs::read_dir(dir) else {
        return Ok(());
    };
    for entry in entries.flatten() {
        let file_name = entry.file_name().to_string_lossy().into_owned();
        let Some(name) = file_name.strip_suffix(SUFFIX) else {
            continue;
        };
        let real = dir.join(name);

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

/// Returns the paths below `~` that the Home Manager config writes or asks to back up.
fn managed(config_dir: &Path) -> Result<BTreeSet<String>, String> {
    let home = only_name(config_dir, "homeConfigurations")?;
    let written = eval_list(config_dir, &home, "home.file", true)?;
    let extra = eval_list(config_dir, &home, "userSettings.dotconf.extra", false)?;

    let extra = extra
        .into_iter()
        .filter(|path| !path.is_empty() && !path.starts_with('/'))
        .filter(|path| !path.split('/').any(|part| part == ".."));
    Ok(written
        .iter()
        .filter_map(|key| home_entry(key))
        .chain(extra)
        .collect())
}

/// Evaluates a Home Manager option, or its attribute names, as a list of strings.
fn eval_list(
    config_dir: &Path,
    home: &str,
    option: &str,
    names: bool,
) -> Result<Vec<String>, String> {
    let mut command = Command::new("nix");
    command
        .args(NIX_FLAGS)
        .args(["eval", "--json"])
        .arg(format!(
            "{}#homeConfigurations.\"{home}\".config.{option}",
            config_dir.display()
        ));
    if names {
        command.args(["--apply", "builtins.attrNames"]);
    }
    let output = command
        .output()
        .map_err(|e| format!("cannot run nix: {e}"))?;
    if !output.status.success() {
        let stderr = String::from_utf8_lossy(&output.stderr);
        return Err(format!("nix eval failed\n{}", stderr.trim()));
    }
    parse_names(&String::from_utf8_lossy(&output.stdout)).ok_or("unexpected nix output".to_string())
}

/// Returns what to move aside for a `home.file` key, which is relative or absolute.
/// A `.config/x/...` key gives `.config/x`, a top-level file gives itself, and the rest give None.
fn home_entry(key: &str) -> Option<String> {
    let key = key.strip_prefix("./").unwrap_or(key);
    let rel = match key.strip_prefix('/') {
        Some(abs) => abs.strip_prefix("home/")?.split_once('/')?.1,
        None => key,
    };
    let mut parts = rel.split('/');
    let first = parts.next()?;
    match (first, parts.next(), parts.next()) {
        (".config", Some(name), _) => Some(format!(".config/{name}")),
        (name, None, _) if !name.is_empty() => Some(name.to_string()),
        _ => None,
    }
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

#[cfg(test)]
mod tests {
    use super::{home_entry, is_home_root, parse_mount_root};

    #[test]
    fn finds_the_newest_mount_on_a_path() {
        let info = "30 1 0:1 / / rw - ext4 /dev/a rw\n\
                    40 30 0:2 /nix/store/x-home-manager-files/.config/hypr /home/u/.config/hypr rw - ext4 /dev/a rw\n";
        assert_eq!(
            parse_mount_root(info, "/home/u/.config/hypr").as_deref(),
            Some("/nix/store/x-home-manager-files/.config/hypr")
        );
        assert_eq!(parse_mount_root(info, "/home/u/.config/git"), None);
    }

    #[test]
    fn recognizes_home_manager_mount_sources() {
        assert!(is_home_root("/nix/store/x-home-manager-files/.config/hypr"));
        assert!(is_home_root("/nix/store/x-hm_..zshenv"));
        assert!(!is_home_root("/home/u/games"));
    }

    #[test]
    fn config_keys_give_the_top_level_folder() {
        assert_eq!(
            home_entry(".config/hypr/modules/input.lua").as_deref(),
            Some(".config/hypr")
        );
        assert_eq!(
            home_entry("/home/name/.config/kitty/kitty.conf").as_deref(),
            Some(".config/kitty")
        );
    }

    #[test]
    fn top_level_files_give_themselves() {
        assert_eq!(home_entry(".zshrc").as_deref(), Some(".zshrc"));
        assert_eq!(home_entry("/home/name/.zshenv").as_deref(), Some(".zshenv"));
        assert_eq!(home_entry("./.zshrc").as_deref(), Some(".zshrc"));
    }

    #[test]
    fn nested_files_outside_config_are_skipped() {
        assert_eq!(home_entry(".cache/.keep"), None);
        assert_eq!(home_entry("/home/name/.local/share/a/b"), None);
    }
}
