use crate::build::{self, Mode, Options, NIX_FLAGS};
use std::{
    fs,
    path::{Path, PathBuf},
    process::Command,
    sync::atomic::AtomicBool,
};

pub fn run(config_dir: &Path, inputs: &[&str], apply: bool) -> Result<(), String> {
    let dir = config_dir
        .canonicalize()
        .map_err(|e| format!("{}: {e}", config_dir.display()))?;
    if !dir.join("flake.nix").is_file() {
        return Err(format!("no flake.nix in {}", dir.display()));
    }

    let lock = dir.join("flake.lock");
    let before = fs::read(&lock).map_err(|e| format!("{}: {e}", lock.display()))?;

    println!("==> update flake inputs");
    let updated = build::execute(
        Command::new("nix")
            .args(NIX_FLAGS)
            .args(["flake", "update"])
            .args(inputs)
            .current_dir(&dir),
        &AtomicBool::new(false),
    );
    if let Err(e) = updated {
        restore(&lock, &before)?;
        return Err(e);
    }

    let after = fs::read(&lock).map_err(|e| format!("{}: {e}", lock.display()))?;
    if before == after {
        println!("already up to date");
        return Ok(());
    }

    let checked = build::run(&dir, debug());
    if let Err(e) = checked {
        restore(&lock, &before)?;
        return Err(format!(
            "{e}\nthe update doesn't build, flake.lock is back as it was"
        ));
    }

    if apply {
        return build::run(&dir, switch());
    }
    println!("flake.lock updated, run nxc build to apply it");
    Ok(())
}

pub fn app_script(config_dir: &Path, name: &str) -> Option<PathBuf> {
    if name.is_empty() || name.contains(['/', '.']) {
        return None;
    }
    let script = config_dir
        .join("modules/user/apps")
        .join(name)
        .join("update.sh");
    script.is_file().then_some(script)
}

pub fn app(config_dir: &Path, name: &str, script: &Path) -> Result<(), String> {
    let dir = config_dir
        .canonicalize()
        .map_err(|e| format!("{}: {e}", config_dir.display()))?;

    println!("==> check for a new {name}");
    let status = Command::new("sh")
        .arg(script)
        .status()
        .map_err(|e| format!("cannot run {}: {e}", script.display()))?;
    match status.code() {
        Some(0) => {}
        Some(3) => println!("{name} is already the latest"),
        _ => return Err(format!("{} failed ({status})", script.display())),
    }

    build::run(
        &dir,
        Options {
            mode: Mode::Home,
            backup: false,
            yes: false,
        },
    )
}

fn debug() -> Options {
    Options {
        mode: Mode::Debug,
        backup: false,
        yes: false,
    }
}

fn switch() -> Options {
    Options {
        mode: Mode::Switch,
        backup: false,
        yes: false,
    }
}

fn restore(lock: &Path, contents: &[u8]) -> Result<(), String> {
    fs::write(lock, contents).map_err(|e| format!("could not restore {}: {e}", lock.display()))
}
