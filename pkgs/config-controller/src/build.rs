use crate::{dotconf, git};
use signal_hook::{
    consts::{SIGHUP, SIGINT, SIGQUIT, SIGTERM},
    flag,
};
use std::{
    env, fs,
    io::{self, Write},
    os::unix::process::CommandExt,
    path::{Path, PathBuf},
    process::Command,
    sync::{
        atomic::{AtomicBool, Ordering},
        Arc,
    },
};

pub const NIX_FLAGS: [&str; 2] = ["--extra-experimental-features", "nix-command flakes"];

#[derive(Clone, Copy, PartialEq)]
pub enum Mode {
    Debug,
    Test,
    Live,
    Home,
    Switch,
}

pub struct Options {
    pub mode: Mode,
    pub backup: bool,
    pub yes: bool,
}

pub fn run(config_dir: &Path, options: Options) -> Result<(), String> {
    let mode = options.mode;
    let applies = mode != Mode::Debug;
    if matches!(mode, Mode::Test | Mode::Live) && options.backup {
        return Err("--test and --live mount over ~/.config, they don't need --backup".to_string());
    }
    let dir = config_dir
        .canonicalize()
        .map_err(|e| format!("{}: {e}", config_dir.display()))?;
    if !dir.join("flake.nix").is_file() {
        return Err(format!("no flake.nix in {}", dir.display()));
    }
    check_untracked(&dir)?;

    if applies {
        // without them the template user would replace yours
        if !dir.join("secrets/default.nix").is_file() {
            return Err("secrets/default.nix is missing".to_string());
        }
        if !options.yes && mode == Mode::Switch {
            confirm()?;
        }
    }

    // ctrl+c stops the child but cleanup still runs
    let stop = Arc::new(AtomicBool::new(false));
    for signal in [SIGINT, SIGTERM, SIGHUP, SIGQUIT] {
        flag::register(signal, Arc::clone(&stop)).map_err(|e| e.to_string())?;
    }

    let _secrets = if applies {
        Some(StagedSecrets::add(dir.clone())?)
    } else {
        None
    };

    let host = only_name(&dir, "nixosConfigurations")?;
    let home = only_name(&dir, "homeConfigurations")?;

    if applies {
        let me = env::var("USER").map_err(|_| "USER is not set".to_string())?;
        if home.split('@').next() != Some(me.as_str()) {
            return Err(format!(
                "the config is for '{home}' but you are '{me}', testing it could remove your account"
            ));
        }
    }

    let dir_text = dir.display();

    if !matches!(mode, Mode::Live | Mode::Home) {
        println!("==> build NixOS ({host})");
        nix_build(
            &format!("{dir_text}#nixosConfigurations.{host}.config.system.build.toplevel"),
            &stop,
        )?;
    }

    println!("==> build Home Manager ({home})");
    nix_build(
        &format!("{dir_text}#homeConfigurations.\"{home}\".activationPackage"),
        &stop,
    )?;

    match mode {
        Mode::Debug => {
            println!("build ok, nothing applied");
            if options.backup {
                dotconf::run(&dir, "backup")?;
            }
        }
        Mode::Test => {
            println!("==> nixos-rebuild test");
            nixos_rebuild("test", &dir_text.to_string(), &host, &stop)?;

            println!("==> mount ~/.config");
            mount_live(&home_package(&dir, &home)?, &stop)?;
            println!("done, reboot to go back, log in again for startup changes");
        }
        Mode::Live => {
            println!("==> mount ~/.config");
            mount_live(&home_package(&dir, &home)?, &stop)?;
            println!("done, hyprland reloaded, reboot or umount to go back");
        }
        Mode::Home => {
            unmount_config(&stop)?;

            println!("==> activate Home Manager");
            let package = home_package(&dir, &home)?;
            execute(&mut Command::new(package.join("activate")), &stop)?;
            println!("done");
        }
        Mode::Switch => {
            unmount_config(&stop)?;

            println!("==> backup ~/.config");
            dotconf::run(&dir, "backup")?;

            println!("==> nixos-rebuild switch");
            nixos_rebuild("switch", &dir_text.to_string(), &host, &stop)?;

            println!("==> activate Home Manager");
            let package = home_package(&dir, &home)?;
            execute(&mut Command::new(package.join("activate")), &stop)?;
            println!("done");
        }
    }
    Ok(())
}

/// Unmounts what `--test` and `--live` mounted, so Home Manager can write there.
fn unmount_config(stop: &AtomicBool) -> Result<(), String> {
    let home = PathBuf::from(env::var_os("HOME").ok_or("HOME is not set")?);
    for dir in [home.join(".config"), home] {
        unmount_in(&dir, stop)?;
    }
    Ok(())
}

fn unmount_in(dir: &Path, stop: &AtomicBool) -> Result<(), String> {
    let Ok(entries) = fs::read_dir(dir) else {
        return Ok(());
    };
    for entry in entries.flatten() {
        let path = entry.path();
        if dotconf::is_home_mount(&path) {
            unmount_all(&path, stop)?;
            println!("unmounted {}", entry.file_name().to_string_lossy());
        }
    }
    Ok(())
}

fn nixos_rebuild(action: &str, dir: &str, host: &str, stop: &AtomicBool) -> Result<(), String> {
    execute(
        Command::new("sudo")
            .args(["nixos-rebuild", action, "--flake"])
            .arg(format!("{dir}#{host}")),
        stop,
    )
}

/// Mounts the new config, reloads Hyprland and restarts the bar.
fn mount_live(package: &Path, stop: &AtomicBool) -> Result<(), String> {
    // The process is called .quickshell-wrapped, so pkill -x can't match it.
    let bar = Command::new("pkill")
        .args(["-f", "^[^ ]*/bin/quickshell( |$)"])
        .status()
        .is_ok_and(|s| s.success());
    if bar {
        std::thread::sleep(std::time::Duration::from_millis(500));
    }

    let mounted = mount_config(package, stop);

    let _ = Command::new("hyprctl").arg("reload").status();
    // Restart the bar even if the mount failed, so it isn't left dead.
    if bar {
        let _ = Command::new("setsid")
            .arg("-f")
            .arg(package.join("home-path/bin/quickshell"))
            .stdin(std::process::Stdio::null())
            .stdout(std::process::Stdio::null())
            .stderr(std::process::Stdio::null())
            .status();
    }
    mounted
}

/// Folders the apps write their logins into, a read-only mount would hide them.
const KEEP: &[&str] = &["gh"];

/// Bind mounts the Home Manager `~/.config` folders and top-level files over the real ones.
/// A reboot drops the mounts and the real files are untouched.
fn mount_config(package: &Path, stop: &AtomicBool) -> Result<(), String> {
    let home = PathBuf::from(env::var_os("HOME").ok_or("HOME is not set")?);
    let config = home.join(".config");
    let built = package
        .join("home-files/.config")
        .canonicalize()
        .map_err(|e| format!("no .config in the Home Manager build: {e}"))?;

    let entries = fs::read_dir(&built).map_err(|e| format!("{}: {e}", built.display()))?;
    for entry in entries.flatten() {
        let Ok(source) = entry.path().canonicalize() else {
            continue;
        };
        if !source.is_dir() {
            continue;
        }
        if KEEP.contains(&entry.file_name().to_string_lossy().as_ref()) {
            continue;
        }
        let target = config.join(entry.file_name());
        fs::create_dir_all(&target).map_err(|e| format!("{}: {e}", target.display()))?;

        bind_mount(&source, &target, stop)?;
        println!("mounted {}", entry.file_name().to_string_lossy());
    }

    let home_files = package.join("home-files");
    let entries =
        fs::read_dir(&home_files).map_err(|e| format!("{}: {e}", home_files.display()))?;
    for entry in entries.flatten() {
        let Ok(source) = entry.path().canonicalize() else {
            continue;
        };
        if !source.is_file() {
            continue;
        }
        let name = entry.file_name();
        let target = home.join(&name);
        // A symlink would send the mount into the store, and a missing file has nothing to cover.
        if !fs::symlink_metadata(&target).is_ok_and(|m| m.is_file()) {
            println!("skip {}: not a plain file", name.to_string_lossy());
            continue;
        }
        bind_mount(&source, &target, stop)?;
        println!("mounted {}", name.to_string_lossy());
    }
    Ok(())
}

/// Unmounts every mount stacked on `path`, newest first.
fn unmount_all(path: &Path, stop: &AtomicBool) -> Result<(), String> {
    execute(
        Command::new("sudo")
            .args(["sh", "-c", "while umount -l \"$0\" 2>/dev/null; do :; done"])
            .arg(path),
        stop,
    )
}

/// Bind mounts `source` over `target`, replacing an earlier mount of the Home Manager files.
fn bind_mount(source: &Path, target: &Path, stop: &AtomicBool) -> Result<(), String> {
    if dotconf::is_home_mount(target) {
        unmount_all(target, stop)?;
    }
    execute(
        Command::new("sudo")
            .args(["mount", "--bind"])
            .arg(source)
            .arg(target),
        stop,
    )
}

/// Returns the path of the built Home Manager package.
fn home_package(dir: &Path, home: &str) -> Result<PathBuf, String> {
    let output = Command::new("nix")
        .args(NIX_FLAGS)
        .args(["build", "--no-link", "--print-out-paths"])
        .arg(format!(
            "{}#homeConfigurations.\"{home}\".activationPackage",
            dir.display()
        ))
        .output()
        .map_err(|e| format!("cannot run nix: {e}"))?;
    if !output.status.success() {
        return Err(format!(
            "nix build failed\n{}",
            String::from_utf8_lossy(&output.stderr).trim()
        ));
    }
    let path = String::from_utf8_lossy(&output.stdout).trim().to_string();
    if path.is_empty() {
        return Err("nix build gave no path".to_string());
    }
    Ok(PathBuf::from(path))
}

pub fn update_nxc(config_dir: &Path) -> Result<(), String> {
    let dir = config_dir
        .canonicalize()
        .map_err(|e| format!("{}: {e}", config_dir.display()))?;
    check_untracked(&dir)?;
    execute(
        &mut Command::new(dir.join("init.sh")),
        &AtomicBool::new(false),
    )
}

fn confirm() -> Result<(), String> {
    println!("This replaces the running system and your Home Manager setup for good.");
    println!("Anything missing from this config, like the desktop, stops now.");
    print!("continue? [y/N] ");
    io::stdout().flush().map_err(|e| e.to_string())?;

    let mut answer = String::new();
    io::stdin()
        .read_line(&mut answer)
        .map_err(|e| e.to_string())?;
    if !matches!(answer.trim(), "y" | "Y" | "yes") {
        return Err("cancelled".to_string());
    }
    Ok(())
}

fn check_untracked(dir: &Path) -> Result<(), String> {
    let output = git::command(dir)
        .args(["ls-files", "--others", "--exclude-standard"])
        .output()
        .map_err(|e| format!("cannot run git: {e}"))?;
    if !output.status.success() {
        return Err(String::from_utf8_lossy(&output.stderr).trim().to_string());
    }

    let files = String::from_utf8_lossy(&output.stdout);
    if !files.trim().is_empty() {
        return Err(format!(
            "the flake can't see untracked files, git add them first:\n{}",
            files.trim()
        ));
    }
    Ok(())
}

/// secrets/ is ignored by git, so it has to be staged for the flake to see it
struct StagedSecrets(PathBuf);

impl StagedSecrets {
    fn add(dir: PathBuf) -> Result<Self, String> {
        // created first so a half finished add is also undone
        let staged = StagedSecrets(dir);
        let status = git::command(&staged.0)
            .args(["add", "-f", "--", "secrets"])
            .status()
            .map_err(|e| format!("cannot run git: {e}"))?;
        if !status.success() {
            return Err("could not stage secrets/".to_string());
        }
        Ok(staged)
    }
}

impl Drop for StagedSecrets {
    fn drop(&mut self) {
        let status = git::command(&self.0)
            .args(["rm", "-r", "-f", "--cached", "--quiet", "--ignore-unmatch"])
            .args(["--", "secrets"])
            .process_group(0)
            .status();
        if !status.is_ok_and(|s| s.success()) {
            eprintln!(
                "warning: secrets/ may still be staged, run: git -C {} rm -r --cached secrets",
                self.0.display()
            );
        }
    }
}

pub fn only_name(dir: &Path, output_name: &str) -> Result<String, String> {
    let output = Command::new("nix")
        .args(NIX_FLAGS)
        .args(["eval", "--raw"])
        .arg(format!("{}#{output_name}", dir.display()))
        .args([
            "--apply",
            r#"a: builtins.concatStringsSep "\n" (builtins.attrNames a)"#,
        ])
        .output()
        .map_err(|e| format!("cannot run nix: {e}"))?;
    if !output.status.success() {
        let stderr = String::from_utf8_lossy(&output.stderr);
        return Err(format!("nix eval failed\n{}", stderr.trim()));
    }

    let names = String::from_utf8_lossy(&output.stdout);
    match names.lines().collect::<Vec<_>>().as_slice() {
        [name] => Ok(name.to_string()),
        found => Err(format!(
            "expected one entry in {output_name}, found {}",
            found.len()
        )),
    }
}

fn nix_build(target: &str, stop: &AtomicBool) -> Result<(), String> {
    execute(
        Command::new("nix")
            .args(NIX_FLAGS)
            .args(["build", "--no-link", target]),
        stop,
    )
}

pub fn execute(command: &mut Command, stop: &AtomicBool) -> Result<(), String> {
    if stop.load(Ordering::Relaxed) {
        return Err("interrupted".to_string());
    }
    let program = command.get_program().to_string_lossy().into_owned();
    let status = command
        .status()
        .map_err(|e| format!("cannot run {program}: {e}"))?;
    if stop.load(Ordering::Relaxed) {
        return Err("interrupted".to_string());
    }
    if !status.success() {
        return Err(format!("{program} failed ({status})"));
    }
    Ok(())
}
