---
paths:
  - "src/**/*.rs"
  - "crates/*/src/**/*.rs"
---

# Concurrency rules

Threads, async tasks, cancellation and shutdown. The template installs no async
runtime. Patterns and snippets: `.claude/docs/concurrency-patterns.md`.

## Choosing a model

- Sequential code by default. Concurrency needs a reason: waiting on many I/O
  operations, using several cores, or isolating slow work.
- Scoped threads (`std::thread::scope`) or `rayon` for CPU work. An async
  runtime for many concurrent I/O operations. A CLI that makes a few requests
  needs neither.
- One runtime per process, started in `main`. Libraries don't start one.

## Shared state

- Prefer passing messages or giving the state one owner task over sharing it.
- `Arc<Mutex<_>>` for short critical sections; `RwLock` only after measuring.
  Atomics for counters and flags.
- Keep the guard's scope small. Never hold a `std::sync` guard across `.await`;
  use `tokio::sync::Mutex` only when the lock must span one.
- Take several locks always in the same order.

## Async code

- Never block a runtime thread: no blocking I/O, `std::thread::sleep` or long
  computation in async functions. Use `spawn_blocking` or a separate thread.
- Every `.await` is a point where the future can be dropped. Code used in
  `select!`, timeouts or request handlers must leave consistent state when it
  stops there; check that the awaited method documents cancel safety.
- Every call to an external system has a timeout.

## Tasks

- Every spawned task has an owner that waits for it and handles its error or
  panic: `JoinSet`, `TaskTracker` or a kept `JoinHandle`. Dropping a
  `JoinHandle` detaches the task and hides its panics.
- Channels are bounded. Decide what happens when one is full: wait, drop or
  reject. An unbounded channel is an unbounded queue in memory.
- Bound the concurrency of fan-out (`Semaphore`, `buffer_unordered`).

## Failure and shutdown

- A panic in a task does not stop the process. Decide per task: restart it with
  backoff, report the service as unhealthy, or stop the process and let the
  orchestrator restart it.
- Retry only idempotent operations, with a limit, exponential backoff and jitter.
- Handle SIGTERM and Ctrl+C: stop accepting work, signal cancellation, wait for
  running tasks up to a deadline, then exit.
- State that must survive a restart lives outside the process.
