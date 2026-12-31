---
description: Audit Cargo dependencies - known advisories, licenses, outdated and unused crates. Report only; nothing is upgraded without approval.
argument-hint: "[crate to focus on]"
disable-model-invocation: true
allowed-tools:
  - Bash(cargo deny check *)
  - Bash(cargo update --dry-run *)
  - Bash(cargo tree *)
  - Bash(cargo info *)
  - Bash(rustc --version)
---

# Audit dependencies

Focus: $ARGUMENTS

1. **Advisories, licenses, sources.** `cargo deny check` reports vulnerable,
   unmaintained and yanked crates, licenses outside the policy and unknown
   sources. List the exceptions in `deny.toml` and check that each still has a
   valid reason.
2. **Toolchain.** `rustc --version`: compare with the current stable release.
3. **Updates.** `cargo update --dry-run --verbose` lists updates allowed by
   `Cargo.toml` and newer versions that need a requirement change. Flag
   incompatible ones (major, or minor below 1.0).
4. **Hygiene.** `cargo tree --duplicates` for repeated versions, direct crates
   without references in the code, default features that are not needed
   (`cargo tree -e features`), Git and path dependencies.
5. **Report** a table: crate, current, available, risk (vulnerability,
   breaking change, routine) and recommendation. Do not run `cargo update`
   without `--dry-run` or edit `Cargo.toml`; upgrades of high-impact dependencies
   need approval per `AGENTS.md`.
