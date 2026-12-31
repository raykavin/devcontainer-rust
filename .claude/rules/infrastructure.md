---
paths:
  - "Dockerfile"
  - ".dockerignore"
  - "Makefile"
  - "scripts/**"
  - ".devcontainer/**"
  - "deny.toml"
  - "rust-toolchain.toml"
  - ".github/**"
  - ".gitlab-ci.yml"
---

# Build, scripts and environment rules

## Makefile and scripts

- The Makefile is the task entry point; non-trivial targets delegate to
  `scripts/sh/*.sh`. Every path a script references must exist.
- The Makefile orchestrates initialization and the scripts do the work:
  `make init` runs the host steps in `.devcontainer/init/` and `make setup`
  the container steps in `.devcontainer/setup/`. Keep one concern per
  script, each runnable alone through its `init-<name>` or `setup-<name>`
  target, and declare real dependencies as prerequisites.
- `make build`/`make deploy` need Docker, which is not available inside the
  dev container; run them on the host.

## Production image (`Dockerfile`)

- Multi-stage: `cargo build --release --locked` on `rust:<version>-slim-trixie`,
  runtime on `debian:trixie-slim`, non-root user. Both stages use the same
  glibc. `make build` passes the Rust version selected for the dev container.
- `scripts/sh/release.sh` holds the release steps for the image and for `make
  release`. `BIN` selects one of several binaries.
- A crate that needs a system library adds it in three places: the dev
  container, the build stage (`-dev` package) and the runtime stage.
- Don't cache `target/` in a BuildKit mount: Cargo compares modification times,
  and a cache shared by projects can reuse the artifacts of another one.
- `tini` is PID 1, so binaries without a SIGTERM handler still stop at once.
- Every `COPY` source must exist and must not be excluded by `.dockerignore`.
- The health check requests `HEALTHCHECK_URL` when it is set; otherwise a running
  process counts as healthy.
- Never copy secrets into an image. Settings are runtime environment variables.

## Static analysis configuration

- rustfmt and Clippy run with their defaults, warnings as errors. Add
  `rustfmt.toml`, `clippy.toml` or `[lints]` entries only for a concrete need,
  with the reason in a comment.
- `deny.toml` is the dependency policy. Exceptions carry a reason.

## Dev container

- `.devcontainer/devcontainer.json`, `docker-compose.yml` and `.env.example`
  are versioned; `.env.local` holds personal values and is gitignored.
  `containerEnv` overrides `env_file`, so personal values never go in
  `containerEnv`.
- Named volumes `~/.cargo` and `~/.claude` persist across rebuilds; never delete
  them. The toolchain is in the image (`/usr/local/rustup`): add components and
  targets in `.devcontainer/Dockerfile`, or they disappear with a rebuild.
- cargo-deny and cargo-llvm-cov are pinned by version and checksum in
  `.devcontainer/Dockerfile`; update both architectures together.
- Offer only versions with a `rust:<version>-slim-trixie` tag in
  `.devcontainer/init/project.sh`.
- Lifecycle steps must be idempotent: `make setup` (`postCreateCommand`,
  once per container), `post-start.sh` (every start), and every
  `.devcontainer/setup/` step, which skips work already done. AI tooling
  and Ruflo never fail `make setup`. Setup targets refuse to run outside a
  container.
- The `.devcontainer/init/` steps run on the host and must only need `make`,
  POSIX `sh` and standard Unix utilities (`sed`, `grep`, `od`, `mktemp`);
  everything else is installed inside the container. Each step offers the
  current values as defaults and edits only its own files. Check them with
  `sh .devcontainer/test-init.sh`.

## CI/CD

- Changes to the production build or deploy pipeline require approval.
