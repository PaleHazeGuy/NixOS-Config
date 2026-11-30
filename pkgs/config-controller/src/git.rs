use crate::prompt;
use std::{
    path::{Path, PathBuf},
    process::Command,
};

pub fn command(dir: &Path) -> Command {
    let mut command = Command::new("git");
    command.arg("-C").arg(dir);
    command
}

pub fn is_repo(dir: &Path) -> bool {
    command(dir)
        .args(["rev-parse", "--is-inside-work-tree"])
        .output()
        .is_ok_and(|output| output.status.success())
}

/// `git status` lines for these paths
pub fn changes(dir: &Path, paths: &[PathBuf]) -> Result<Vec<String>, String> {
    let output = command(dir)
        .args(["status", "--porcelain", "--"])
        .args(paths)
        .output()
        .map_err(|e| format!("cannot run git: {e}"))?;
    if !output.status.success() {
        return Err(String::from_utf8_lossy(&output.stderr).trim().to_string());
    }
    Ok(String::from_utf8_lossy(&output.stdout)
        .lines()
        .map(String::from)
        .collect())
}

/// asks what to do with `paths`; nothing else gets committed
pub fn offer(
    dir: &Path,
    paths: &[PathBuf],
    message: &str,
    earlier: &[String],
) -> Result<(), String> {
    if !earlier.is_empty() {
        println!("these had uncommitted changes already, a commit includes them:");
        for line in earlier {
            println!("  {line}");
        }
    }

    let choice = prompt::choose(
        &format!("git (\"{message}\"):"),
        &["commit and push", "commit", "ignore"],
    );
    // the files are already written, so cancelling here is the same as ignore
    let push = match choice {
        Ok(0) => true,
        Ok(1) => false,
        _ => {
            println!("git left alone, git add the files before building");
            return Ok(());
        }
    };

    run(command(dir).args(["add", "--"]).args(paths))?;
    if changes(dir, paths)?.is_empty() {
        println!("nothing to commit");
        return Ok(());
    }
    run(command(dir)
        .args(["commit", "-m", message, "--"])
        .args(paths))?;
    if push {
        run(command(dir).arg("push")).map_err(|e| format!("committed, but {e}"))?;
    }
    Ok(())
}

fn run(command: &mut Command) -> Result<(), String> {
    let args: Vec<_> = command
        .get_args()
        .skip(2)
        .take(1)
        .map(|a| a.to_string_lossy().into_owned())
        .collect();
    let status = command
        .status()
        .map_err(|e| format!("cannot run git: {e}"))?;
    if !status.success() {
        return Err(format!("git {} failed", args.join(" ")));
    }
    Ok(())
}
