# Building blocks reference

Check this list before writing cross-cutting code or adding a dependency.
The template installs no crate: these are common choices, not requirements.
Follow what the project already uses, and confirm the current API and version
on docs.rs or with `cargo info <crate>`.

## Included in Rust and Cargo

| Concern | Use |
| --- | --- |
| Threads and shared state | `std::thread::scope`, `std::sync::{Arc, Mutex, RwLock, mpsc}`, `std::sync::atomic` |
| One-time initialization | `std::sync::{OnceLock, LazyLock}` |
| Processes, files, paths | `std::process::Command`, `std::fs`, `std::path` |
| Time measurement | `std::time::{Instant, Duration}` |
| Blocking TCP and UDP | `std::net` |
| Tests, doctests, integration tests | `#[test]`, `///` examples, `tests/` |
| Several crates in one repository | Cargo workspaces |
| Conditional code | Cargo features, `cfg` |

## Included in the dev container

| Concern | Use |
| --- | --- |
| Formatting, lints, code intelligence | rustfmt, Clippy, rust-analyzer |
| Coverage | `cargo llvm-cov` (`make coverage`) |
| Vulnerabilities, licenses, sources | `cargo deny` (`make security`) |

## Common crates, when the need exists

| Need | Crate | Notes |
| --- | --- | --- |
| Serialization | `serde` + `serde_json`, `toml` | |
| Error types | `thiserror` for enums, `anyhow` in binaries | `std` alone is enough for a few variants |
| Command-line parsing | `clap` (derive) | `std::env::args` for one or two arguments |
| Logs and traces | `tracing` + `tracing-subscriber` | `opentelemetry` for export |
| Async runtime | `tokio` | Enable only the features used |
| HTTP server | `axum` | Built on `tokio`, `hyper` and `tower` |
| gRPC | `tonic` | |
| HTTP client | `reqwest` | `ureq` without async; use rustls |
| Relational database | `sqlx`, or `diesel` | See `database-patterns.md` |
| Dates and time zones | `jiff` or `chrono` | |
| Identifiers | `uuid` | |
| Data parallelism | `rayon` | |
| Messaging | `rdkafka`, `lapin`, `async-nats` | `rdkafka` compiles C code |
| Secrets in memory | `secrecy` | Hides values from `Debug` |
| Server templates | `askama`, `minijinja` | Escape HTML by default for `.html` |
| WebAssembly interface | `leptos`, `dioxus`, `yew` | Need the `wasm32-unknown-unknown` target |
| Mocks | `mockall` | Needs approval (`testing.md`) |
| Property tests, benchmarks | `proptest`, `criterion` | |

AI agent platforms rarely need a framework: one task per conversation that owns
its state, a bounded channel for input, `JoinSet` for tool calls, `reqwest` for
providers, and a store for state that must survive restarts.

## Rule for additions

State the need, the standard library alternative and why it is not enough, the
crate's maintenance status, its license (`deny.toml`), and its transitive
dependencies (`cargo tree -p <crate>`). High-impact dependencies need approval
(`AGENTS.md`).
