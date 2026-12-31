//! Public API used by the Flutter ↔ Rust bridge.

pub fn core_status() -> String {
    "REVOX Music Rust core is ready".to_owned()
}

pub fn greet_user(name: String) -> String {
    let trimmed = name.trim();
    if trimmed.is_empty() {
        "Welcome to REVOX Music".to_owned()
    } else {
        format!("Welcome to REVOX Music, {trimmed}")
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reports_core_status() {
        assert_eq!(core_status(), "REVOX Music Rust core is ready");
    }

    #[test]
    fn greets_user_without_extra_whitespace() {
        assert_eq!(
            greet_user("  Revox  ".to_owned()),
            "Welcome to REVOX Music, Revox"
        );
    }

    #[test]
    fn handles_empty_name() {
        assert_eq!(greet_user("  ".to_owned()), "Welcome to REVOX Music");
    }
}
