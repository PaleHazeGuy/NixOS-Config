use std::io::{self, Write};

/// prints a numbered menu starting at 0 and returns the picked number
pub fn choose(title: &str, options: &[&str]) -> Result<usize, String> {
    println!("{title}");
    for (i, option) in options.iter().enumerate() {
        println!("  {i}) {option}");
    }
    number(0, options.len() - 1)
}

pub fn number(min: usize, max: usize) -> Result<usize, String> {
    loop {
        print!("number (enter to cancel): ");
        io::stdout().flush().map_err(|e| e.to_string())?;

        let mut line = String::new();
        let read = io::stdin()
            .read_line(&mut line)
            .map_err(|e| e.to_string())?;
        let line = line.trim();
        if read == 0 || line.is_empty() {
            return Err("cancelled".to_string());
        }

        match line.parse::<usize>() {
            Ok(n) if (min..=max).contains(&n) => return Ok(n),
            _ => println!("pick {min}-{max}"),
        }
    }
}
