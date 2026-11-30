use crate::{
    git,
    new_module::{self, valid_name, Scope},
    nix_edit, prompt,
};
use std::{
    fs,
    path::{Path, PathBuf},
};

const SCOPES: [Scope; 2] = [Scope::User, Scope::System];

pub fn run(config_dir: &Path, target: &str) -> Result<(), String> {
    if let Some((scope, module)) = locate(config_dir, target)? {
        return apply(config_dir, scope, &module, false);
    }

    let title = format!("no module '{target}', make a new one?");
    if prompt::choose(&title, &["create", "cancel"])? != 0 {
        return Err("cancelled".to_string());
    }
    // "system/zsh" already says which scope to create it in
    let named = SCOPES.into_iter().find_map(|scope| {
        let path = target.strip_prefix(scope.folder())?.strip_prefix('/')?;
        Some((scope, path))
    });
    match named {
        Some((scope, path)) => new_module::run(config_dir, path, Some(scope), true),
        None => new_module::run(config_dir, target, None, true),
    }
}

/// `created` is true when called right after `new`
pub fn apply(config_dir: &Path, scope: Scope, module: &Path, created: bool) -> Result<(), String> {
    let option = declared_option(module, scope)?;
    let option: Vec<&str> = option.split('.').chain(["enable"]).collect();
    let hosts = hosts(config_dir)?;

    let names: Vec<&str> = ["all"]
        .into_iter()
        .chain(hosts.iter().map(String::as_str))
        .collect();
    let title = format!("{} for:", option[..option.len() - 1].join("."));
    let host = prompt::choose(&title, &names)?;
    let value = prompt::choose("set to:", &["enable", "disable"])? == 0;

    let common = config_dir.join(match scope {
        Scope::User => "home/common/default.nix",
        Scope::System => "hosts/common/default.nix",
    });
    let host_file = |name: &str| config_dir.join(format!("home/main-user/{name}.nix"));

    let files = if host == 0 {
        // hosts that set it themselves must agree with common, or nix reports a conflict
        let mut files = vec![common];
        for name in &hosts {
            let file = host_file(name);
            if current(&file, &option)?.is_some() {
                files.push(file);
            }
        }
        files
    } else {
        if current(&common, &option)? == Some(!value) {
            return Err(format!(
                "{} sets this to {}, pick all or remove it there",
                common.display(),
                !value
            ));
        }
        vec![host_file(&hosts[host - 1])]
    };

    // work out every edit before writing any of them
    let mut edits = Vec::new();
    for file in files {
        let edited = nix_edit::set(&read(&file)?, &option, value)
            .map_err(|e| format!("{}: {e}", file.display()))?;
        edits.push((file, edited));
    }
    let module_dir = module.parent().unwrap_or(module).to_path_buf();
    let repo = git::is_repo(config_dir);
    let earlier = if repo {
        let mut paths: Vec<PathBuf> = edits.iter().map(|(file, _)| file.clone()).collect();
        if !created {
            paths.push(module_dir.clone());
        }
        git::changes(config_dir, &paths)?
    } else {
        Vec::new()
    };

    let mut paths = vec![module_dir];
    for (file, edited) in edits {
        match edited {
            Some(text) => {
                fs::write(&file, text).map_err(|e| format!("{}: {e}", file.display()))?;
                println!("set to {value} in {}", file.display());
            }
            None => println!("already {value} in {}", file.display()),
        }
        paths.push(file);
    }

    if !repo {
        return Ok(());
    }
    let message = message(&option, created, value);
    git::offer(config_dir, &paths, &message, &earlier)
}

/// "feat(editor): add neovim" for userSettings.programs.editor.neovim.enable
fn message(option: &[&str], created: bool, value: bool) -> String {
    let path = &option[2..option.len() - 1];
    let name = path[path.len() - 1];
    let scope = match path.len() {
        1 => String::new(),
        n => format!("({})", path[n - 2]),
    };
    match (created, value) {
        (true, true) => format!("feat{scope}: add {name}"),
        (true, false) => format!("feat{scope}: add {name} (disabled)"),
        (false, true) => format!("feat{scope}: enable {name}"),
        (false, false) => format!("chore{scope}: disable {name}"),
    }
}

fn read(file: &Path) -> Result<String, String> {
    fs::read_to_string(file).map_err(|e| format!("{}: {e}", file.display()))
}

fn current(file: &Path, option: &[&str]) -> Result<Option<bool>, String> {
    nix_edit::get(&read(file)?, option).map_err(|e| format!("{}: {e}", file.display()))
}

/// accepts "editor/neovim", or "user/editor/neovim" when both scopes have it
fn locate(config_dir: &Path, target: &str) -> Result<Option<(Scope, PathBuf)>, String> {
    if !target.split('/').all(valid_name) {
        return Err(format!("invalid module path '{target}'"));
    }
    let file = |scope: Scope, path: &str| {
        config_dir
            .join("modules")
            .join(scope.folder())
            .join(path)
            .join("default.nix")
    };

    let found: Vec<_> = SCOPES
        .into_iter()
        .map(|scope| (scope, file(scope, target)))
        .filter(|(_, file)| file.is_file())
        .collect();
    match found.as_slice() {
        [one] => return Ok(Some(one.clone())),
        [_, _] => {
            return Err(format!(
                "'{target}' is both a user and system module, use user/{target} or system/{target}"
            ))
        }
        _ => {}
    }

    if let Some((prefix, path)) = target.split_once('/') {
        for scope in SCOPES {
            if scope.folder() == prefix && file(scope, path).is_file() {
                return Ok(Some((scope, file(scope, path))));
            }
        }
    }
    Ok(None)
}

fn declared_option(module: &Path, scope: Scope) -> Result<String, String> {
    let text = fs::read_to_string(module).map_err(|e| format!("{}: {e}", module.display()))?;
    let prefix = format!("{}.", scope.settings());

    text.split("options.")
        .skip(1)
        .filter_map(|rest| {
            rest.split(|c: char| !(c.is_ascii_alphanumeric() || "._-".contains(c)))
                .next()
        })
        .find_map(|name| {
            name.strip_suffix(".enable")
                .filter(|n| n.starts_with(&prefix) && n.split('.').count() > 2)
        })
        .map(String::from)
        .ok_or_else(|| format!("{} declares no enable option", module.display()))
}

fn hosts(config_dir: &Path) -> Result<Vec<String>, String> {
    let dir = config_dir.join("home/main-user");
    let entries = fs::read_dir(&dir).map_err(|e| format!("{}: {e}", dir.display()))?;

    let mut hosts: Vec<String> = entries
        .flatten()
        .map(|entry| entry.path())
        .filter(|path| path.extension().is_some_and(|ext| ext == "nix"))
        .filter_map(|path| Some(path.file_stem()?.to_str()?.to_string()))
        .filter(|name| name != "home")
        .collect();
    hosts.sort();
    Ok(hosts)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn writes_commit_messages() {
        let grouped = ["userSettings", "programs", "editor", "neovim", "enable"];
        assert_eq!(message(&grouped, true, true), "feat(editor): add neovim");
        assert_eq!(
            message(&grouped, false, false),
            "chore(editor): disable neovim"
        );

        let alone = ["systemSettings", "programs", "wget", "enable"];
        assert_eq!(message(&alone, false, true), "feat: enable wget");
    }
}
