use rnix::ast::{self, HasEntry};
use rowan::ast::AstNode;

/// Sets `path` to `value` in the file's attribute set, keeping the rest as it is.
/// Returns None if it already has that value.
pub fn set(source: &str, path: &[&str], value: bool) -> Result<Option<String>, String> {
    let top = top_set(source)?;
    let text = value.to_string();

    let edited = match find(&top, path)? {
        Found::Value(current) => {
            if as_bool(&current)? == value {
                return Ok(None);
            }
            let range = current.syntax().text_range();
            let mut edited = source.to_string();
            edited.replace_range(usize::from(range.start())..usize::from(range.end()), &text);
            edited
        }
        Found::Missing(set, rest) => insert(source, &set, rest, &text),
    };

    if let Some(e) = rnix::Root::parse(&edited).errors().first() {
        return Err(format!("edit would break the file: {e}"));
    }
    Ok(Some(edited))
}

/// None if the file doesn't mention `path`
pub fn get(source: &str, path: &[&str]) -> Result<Option<bool>, String> {
    match find(&top_set(source)?, path)? {
        Found::Value(value) => as_bool(&value).map(Some),
        Found::Missing(..) => Ok(None),
    }
}

fn top_set(source: &str) -> Result<ast::AttrSet, String> {
    let parsed = rnix::Root::parse(source);
    if let Some(e) = parsed.errors().first() {
        return Err(format!("cannot parse: {e}"));
    }

    let mut expr = parsed.tree().expr();
    while let Some(ast::Expr::Lambda(lambda)) = expr {
        expr = lambda.body();
    }
    match expr {
        Some(ast::Expr::AttrSet(set)) => Ok(set),
        _ => Err("no attribute set at the top of the file".to_string()),
    }
}

fn as_bool(value: &ast::Expr) -> Result<bool, String> {
    let text = value.syntax().text().to_string();
    text.parse()
        .map_err(|_| format!("already set to '{text}', edit it by hand"))
}

enum Found<'a> {
    Value(ast::Expr),
    /// the deepest existing set, and the part of the path it lacks
    Missing(ast::AttrSet, &'a [&'a str]),
}

fn find<'a>(set: &ast::AttrSet, path: &'a [&'a str]) -> Result<Found<'a>, String> {
    let mut best = Found::Missing(set.clone(), path);

    for entry in set.attrpath_values() {
        let (Some(attrpath), Some(value)) = (entry.attrpath(), entry.value()) else {
            continue;
        };
        let names: Vec<String> = attrpath
            .attrs()
            .map(|a| a.syntax().text().to_string().trim_matches('"').to_string())
            .collect();
        if names.len() > path.len() || !names.iter().zip(path).all(|(a, b)| a == b) {
            continue;
        }
        if names.len() == path.len() {
            return Ok(Found::Value(value));
        }

        let ast::Expr::AttrSet(inner) = value else {
            return Err(format!(
                "'{}' is not a set, edit it by hand",
                names.join(".")
            ));
        };
        match find(&inner, &path[names.len()..])? {
            Found::Value(value) => return Ok(Found::Value(value)),
            Found::Missing(inner, rest) => {
                if matches!(&best, Found::Missing(_, current) if rest.len() < current.len()) {
                    best = Found::Missing(inner, rest);
                }
            }
        }
    }
    Ok(best)
}

fn insert(source: &str, set: &ast::AttrSet, path: &[&str], value: &str) -> String {
    let brace = usize::from(set.syntax().text_range().end()) - 1;
    let line_start = source[..brace].rfind('\n').map_or(0, |i| i + 1);
    let indent: String = source[line_start..]
        .chars()
        .take_while(|c| *c == ' ' || *c == '\t')
        .collect();

    let mut block = render(path, &format!("{indent}\t"), value);
    if path.len() > 2 && set.attrpath_values().next().is_some() {
        block.insert(0, '\n');
    }

    if source[line_start..brace].trim().is_empty() {
        format!("{}{block}{}", &source[..line_start], &source[line_start..])
    } else {
        let before = source[..brace].trim_end();
        format!("{before}\n{block}{indent}{}", &source[brace..])
    }
}

fn render(path: &[&str], indent: &str, value: &str) -> String {
    if path.len() <= 2 {
        return format!("{indent}{} = {value};\n", path.join("."));
    }
    let inner = render(&path[1..], &format!("{indent}\t"), value);
    format!("{indent}{} = {{\n{inner}{indent}}};\n", path[0])
}

#[cfg(test)]
mod tests {
    use super::*;

    const PATH: [&str; 5] = ["userSettings", "programs", "tools", "fzf", "enable"];

    fn edit(source: &str) -> String {
        set(source, &PATH, true).unwrap().unwrap()
    }

    #[test]
    fn adds_to_an_existing_group() {
        let source = "{\n\tuserSettings = {\n\t\tprograms = {\n\t\t\ttools = {\n\t\t\t\tgit.enable = true;\n\t\t\t};\n\t\t};\n\t};\n}\n";
        assert_eq!(
            edit(source),
            source.replace(
                "git.enable = true;\n",
                "git.enable = true;\n\t\t\t\tfzf.enable = true;\n"
            )
        );
    }

    #[test]
    fn creates_missing_groups() {
        assert_eq!(
            edit("{\n\tuserSettings = {\n\t};\n}\n"),
            "{\n\tuserSettings = {\n\t\tprograms = {\n\t\t\ttools = {\n\t\t\t\tfzf.enable = true;\n\t\t\t};\n\t\t};\n\t};\n}\n"
        );
    }

    #[test]
    fn works_inside_a_module_and_one_line_sets() {
        let edited = edit("{ pkgs, ... }:\n{ }\n");
        assert!(edited.contains("fzf.enable = true;"));
        assert!(rnix::Root::parse(&edited).errors().is_empty());
    }

    #[test]
    fn leaves_enabled_settings_alone() {
        let source = "{ userSettings.programs = { tools.fzf.enable = true; }; }";
        assert_eq!(set(source, &PATH, true).unwrap(), None);
    }

    #[test]
    fn turns_false_into_true() {
        let source = "{ userSettings.programs.tools.fzf.enable = false; }";
        assert_eq!(edit(source), source.replace("false", "true"));
    }

    #[test]
    fn refuses_broken_files() {
        assert!(set("{ userSettings = ", &PATH, true).is_err());
    }

    #[test]
    fn writes_false() {
        let added = set("{ }", &PATH, false).unwrap().unwrap();
        assert_eq!(get(&added, &PATH).unwrap(), Some(false));

        let source = "{ userSettings.programs.tools.fzf.enable = true; }";
        let edited = set(source, &PATH, false).unwrap().unwrap();
        assert_eq!(edited, source.replace("true", "false"));
    }

    #[test]
    fn reads_missing_and_unusual_values() {
        assert_eq!(get("{ }", &PATH).unwrap(), None);
        let source = "{ userSettings.programs.tools.fzf.enable = 1 == 1; }";
        assert!(get(source, &PATH).is_err());
    }
}
