//! Starter application. Replace it with your own project.

/// Returns a greeting.
///
/// # Examples
///
/// ```
/// assert_eq!(my_app::hello("World"), "Hello, World!");
/// ```
pub fn hello(name: &str) -> String {
    format!("Hello, {name}!")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn greets_the_given_name() {
        assert_eq!(hello("Rust"), "Hello, Rust!");
    }
}
