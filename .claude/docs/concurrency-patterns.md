# Concurrency patterns

Reference for `.claude/rules/concurrency.md`. Read the section you need. The
async examples use `tokio` (features `full`) and `tokio-util` (feature `rt`),
which the template does not install.

## Pure core, task shell

Keep the rules in a plain type and let the task own only state and timing.

```rust
/// Pure token bucket: no clock, no I/O.
#[derive(Debug)]
pub struct Bucket {
    capacity: u32,
    tokens: u32,
}

impl Bucket {
    pub fn new(capacity: u32) -> Self {
        Self { capacity, tokens: capacity }
    }

    pub fn take(&mut self) -> bool {
        let available = self.tokens > 0;
        self.tokens = self.tokens.saturating_sub(1);
        available
    }

    pub fn refill(&mut self) {
        self.tokens = self.capacity;
    }
}
```

`Bucket` is tested without a runtime.

## One owner task instead of a lock

The task owns the state; clients hold a cloneable handle. The bounded channel
applies back pressure, and the task ends when every handle is dropped.

```rust
use std::time::Duration;
use tokio::sync::{mpsc, oneshot};

#[derive(Debug, Clone)]
pub struct RateLimiter {
    requests: mpsc::Sender<oneshot::Sender<bool>>,
}

/// The owner task stopped.
#[derive(Debug, PartialEq, Eq)]
pub struct Stopped;

impl RateLimiter {
    /// Returns the handle and the task; the caller spawns and awaits the task.
    pub fn new(capacity: u32, interval: Duration) -> (Self, impl Future<Output = ()> + Send) {
        let (requests, mut inbox) = mpsc::channel::<oneshot::Sender<bool>>(64);
        let task = async move {
            let mut bucket = Bucket::new(capacity);
            let mut refill = tokio::time::interval(interval);
            refill.tick().await; // the first tick completes immediately
            loop {
                tokio::select! {
                    request = inbox.recv() => match request {
                        // The client may have given up waiting
                        Some(reply) => drop(reply.send(bucket.take())),
                        None => break,
                    },
                    _ = refill.tick() => bucket.refill(),
                }
            }
        };
        (Self { requests }, task)
    }

    pub async fn take(&self) -> Result<bool, Stopped> {
        let (reply, answer) = oneshot::channel();
        self.requests.send(reply).await.map_err(|_| Stopped)?;
        answer.await.map_err(|_| Stopped)
    }
}
```

Use a `Mutex` instead when the critical section is short and has no `.await`:
it is less code.

## Bounded fan-out

```rust
use std::sync::Arc;
use tokio::{sync::Semaphore, task::JoinSet, time::timeout};

pub async fn fetch_all(ids: Vec<u64>, limit: usize) -> Vec<(u64, Result<String, String>)> {
    let permits = Arc::new(Semaphore::new(limit));
    let mut tasks = JoinSet::new();
    for id in ids {
        let permits = Arc::clone(&permits);
        tasks.spawn(async move {
            let _permit = permits.acquire_owned().await.expect("the semaphore is never closed");
            let result = match timeout(Duration::from_secs(5), fetch(id)).await {
                Ok(result) => result,
                Err(_) => Err("timed out".to_owned()),
            };
            (id, result)
        });
    }
    let mut results = Vec::new();
    while let Some(joined) = tasks.join_next().await {
        // A panic in a task surfaces here instead of being lost
        results.push(joined.expect("fetch does not panic"));
    }
    results
}
```

Dropping the `JoinSet` aborts its tasks, so a cancelled caller leaves nothing
behind. Results arrive in completion order.

## Graceful shutdown

```rust
use tokio::signal::unix::{SignalKind, signal};
use tokio_util::{sync::CancellationToken, task::TaskTracker};

pub async fn shutdown_signal() -> std::io::Result<()> {
    let mut terminate = signal(SignalKind::terminate())?;
    tokio::select! {
        result = tokio::signal::ctrl_c() => result,
        _ = terminate.recv() => Ok(()),
    }
}

pub async fn run(stop: impl Future<Output = ()>, deadline: Duration) -> Result<(), &'static str> {
    let cancel = CancellationToken::new();
    let tasks = TaskTracker::new();
    tasks.spawn(worker(cancel.clone()));

    stop.await;
    cancel.cancel();
    tasks.close();
    timeout(deadline, tasks.wait()).await.map_err(|_| "some tasks did not stop in time")
}

async fn worker(cancel: CancellationToken) {
    let mut tick = tokio::time::interval(Duration::from_secs(1));
    loop {
        tokio::select! {
            () = cancel.cancelled() => break,
            // Work outside select! runs to completion before the next check
            _ = tick.tick() => {}
        }
        process_batch().await;
    }
}
```

Choose a deadline below the grace period of the orchestrator (10 seconds for
`docker stop`).

## CPU work

- Inside async code: `tokio::task::spawn_blocking` for occasional work, a
  `rayon` pool with a `oneshot` reply for sustained parallel work.
- Without a runtime: `std::thread::scope` borrows local data without `Arc`.

## Event processing

- Pull instead of accepting pushes when the producer can be faster than the
  consumer; a bounded channel between stages carries the back pressure.
- Process each message idempotently. Acknowledge after the effect is stored.
- Route messages that keep failing somewhere visible instead of retrying forever.

## Tests

- `#[tokio::test(start_paused = true)]` advances timers without waiting
  (feature `test-util`).
- Synchronize with channels and `JoinHandle`s, never with sleeps.
- `loom` for hand-written lock-free code, when the project really needs it.
