use crate::new_module::valid_name;
use std::{
    cmp::Reverse,
    io::{self, Write},
    path::Path,
    process::Command,
};

/// the nixpkgs pinned in flake.lock, with the config's own overlays
const PKGS: &str = r#"let
  flake = builtins.getFlake (builtins.getEnv "NXC_FLAKE");
  pkgs = import flake.inputs.nixpkgs {
    system = builtins.currentSystem;
    overlays = builtins.attrValues (flake.overlays or { });
    config = { allowUnfree = true; allowAliases = false; };
  };
in"#;

const ALL_NAMES: &str = r#"builtins.concatStringsSep "\n" (builtins.attrNames pkgs)"#;

const ONLY_PACKAGES: &str = r#"builtins.concatStringsSep "\n" (builtins.filter
  (name: (builtins.tryEval ((pkgs.${name}.type or "") == "derivation")).value)
  (builtins.filter (part: builtins.isString part && part != "")
    (builtins.split " " (builtins.getEnv "NXC_NAMES"))))"#;

const SHOWN: usize = 8;

/// Returns `name` if it is a package, otherwise lets the user pick a close one.
pub fn resolve(config_dir: &Path, name: &str) -> Result<String, String> {
    let dir = config_dir
        .canonicalize()
        .map_err(|e| format!("{}: {e}", config_dir.display()))?;

    println!("checking nixpkgs for '{name}'...");
    let all = eval(&dir, ALL_NAMES, &[])?;

    if all.iter().any(|n| n == name) && !eval(&dir, ONLY_PACKAGES, &[name])?.is_empty() {
        return Ok(name.to_string());
    }

    let mut matches = eval(&dir, ONLY_PACKAGES, &closest(name, &all))?;
    matches.truncate(SHOWN);
    if matches.is_empty() {
        return Err(format!("package '{name}' not found"));
    }
    pick(name, &matches)
}

fn eval(dir: &Path, body: &str, names: &[&str]) -> Result<Vec<String>, String> {
    let output = Command::new("nix")
        .args(["--extra-experimental-features", "nix-command flakes"])
        .args(["eval", "--raw", "--impure", "--expr"])
        .arg(format!("{PKGS} {body}"))
        .env("NXC_FLAKE", dir)
        .env("NXC_NAMES", names.join(" "))
        .output()
        .map_err(|e| format!("cannot run nix: {e}"))?;

    if !output.status.success() {
        let stderr = String::from_utf8_lossy(&output.stderr);
        return Err(format!("nix eval failed\n{}", stderr.trim()));
    }
    Ok(String::from_utf8_lossy(&output.stdout)
        .lines()
        .map(String::from)
        .collect())
}

/// best matches first: few typos, or names containing what was typed
fn closest<'a>(name: &str, all: &'a [String]) -> Vec<&'a str> {
    let wanted = name.to_lowercase();
    let limit = (wanted.len() / 3).max(2);

    let mut found: Vec<_> = all
        .iter()
        .map(String::as_str)
        .filter(|c| *c != name && valid_name(c))
        .filter_map(|c| {
            let lower = c.to_lowercase();
            let contains = wanted.len() >= 3 && lower.contains(&wanted);
            let typos = distance(&wanted, &lower);
            if typos > limit && !contains {
                return None;
            }
            let score = if contains { typos.min(limit) } else { typos };
            let prefix = wanted
                .chars()
                .zip(lower.chars())
                .take_while(|(a, b)| a == b)
                .count();
            Some((score, !contains, typos, Reverse(prefix), c))
        })
        .collect();

    found.sort();
    found.into_iter().take(40).map(|f| f.4).collect()
}

/// Levenshtein distance
fn distance(a: &str, b: &str) -> usize {
    let b: Vec<char> = b.chars().collect();
    let mut row: Vec<usize> = (0..=b.len()).collect();

    for (i, ca) in a.chars().enumerate() {
        let mut diagonal = row[0];
        row[0] = i + 1;
        for (j, cb) in b.iter().enumerate() {
            let replace = diagonal + usize::from(ca != *cb);
            diagonal = row[j + 1];
            row[j + 1] = replace.min(row[j] + 1).min(row[j + 1] + 1);
        }
    }
    row[b.len()]
}

fn pick(name: &str, matches: &[String]) -> Result<String, String> {
    println!("'{name}' is not a package. close matches:");
    for (i, found) in matches.iter().enumerate() {
        println!("  {}) {found}", i + 1);
    }

    loop {
        print!("number (enter to cancel): ");
        io::stdout().flush().map_err(|e| e.to_string())?;

        let mut line = String::new();
        let read = io::stdin()
            .read_line(&mut line)
            .map_err(|e| e.to_string())?;
        let line = line.trim();
        if read == 0 || line.is_empty() {
            return Err("cancelled, nothing created".to_string());
        }

        match line.parse::<usize>() {
            Ok(n) if (1..=matches.len()).contains(&n) => return Ok(matches[n - 1].clone()),
            _ => println!("pick 1-{}", matches.len()),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn counts_typos() {
        assert_eq!(distance("vscode", "vscode"), 0);
        assert_eq!(distance("vcode", "vscode"), 1);
        assert_eq!(distance("", "abc"), 3);
        assert_eq!(distance("kitten", "sitting"), 3);
    }

    #[test]
    fn suggests_the_obvious_name_first() {
        let all: Vec<String> = ["btop", "vim", "vscode", "zed-editor"]
            .map(String::from)
            .to_vec();
        assert_eq!(closest("vcode", &all)[0], "vscode");
    }
}
