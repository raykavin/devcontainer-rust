//! Runs the compiled binary, as a user would.

use std::process::Command;

fn run(args: &[&str]) -> String {
    let output = Command::new(env!("CARGO_BIN_EXE_my-app"))
        .args(args)
        .output()
        .expect("the binary starts");
    assert!(output.status.success());
    String::from_utf8(output.stdout).expect("the output is UTF-8")
}

#[test]
fn greets_the_world_by_default() {
    assert_eq!(run(&[]), "Hello, World!\n");
}

#[test]
fn greets_the_name_given_as_argument() {
    assert_eq!(run(&["Rust"]), "Hello, Rust!\n");
}
