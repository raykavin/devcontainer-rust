# Deploy configuration

## Make targets

| Target | Runs | Variables |
| --- | --- | --- |
| `make build` | `scripts/sh/build.sh $(PROJECT_NAME) $(VERSION) $(RUST_VERSION)` → `docker build` | `PROJECT_NAME` (default `my-app`), `VERSION` (default `1.0.0`), `RUST_VERSION` (read from `docker-compose.yml`), `BIN` (optional, selects one of several binaries) |
| `make deploy` | `scripts/sh/deploy.sh $(PROJECT_NAME) $(VERSION)` → `docker push <image>:<version>` | `PROJECT_NAME`, `VERSION` |

`VERSION` tags the image. The crate version comes from `Cargo.toml`; keep both
aligned.

## Image (`Dockerfile`)

- Build stage `rust:<version>-slim-trixie`: `cargo build --release --locked`
  through `scripts/sh/release.sh`. Downloaded crates are cached between builds.
- Runtime stage `debian:trixie-slim`, non-root user `app` (uid/gid 1001), binary
  in `/app/bin`, timezone from `TZ`, CA certificates.
- `/app/bin/app` is a link to the binary, whatever its name. The entrypoint runs
  it under `tini`; arguments go to the binary:

  ```sh
  docker run --rm <image> --help
  ```

- `HEALTHCHECK` requests `HEALTHCHECK_URL` when it is set. Without it a running
  process counts as healthy, so set it for every HTTP service.

## Runtime environment

| Variable | When |
| --- | --- |
| Variables read by the program | Always; the image sets no default for them |
| `HEALTHCHECK_URL` | HTTP services, e.g. `http://localhost:8080/health` |
| `RUST_LOG` | Log filter, with `tracing-subscriber` or `env_logger` |
| `RUST_BACKTRACE` | `1` to print a backtrace on panics |

## Registry naming

`deploy.sh` pushes `<PROJECT_NAME>:<VERSION>` exactly as built, which targets
Docker Hub. To push elsewhere, include the registry in the name of both calls:

```sh
make build  PROJECT_NAME=registry.example.com/team/my-app VERSION=1.2.0
make deploy PROJECT_NAME=registry.example.com/team/my-app VERSION=1.2.0
```

## Pre-flight checks

- [ ] `/validate` passed for the commit being built; working tree clean.
- [ ] `Cargo.lock` is committed.
- [ ] Several binaries: `BIN` names the one to ship.
- [ ] System libraries needed at run time are in the runtime stage.
- [ ] With `sqlx` macros: `.sqlx/` is committed and current.
- [ ] Migrations of this version are compatible with the running version.
- [ ] No secrets in the build context (`.dockerignore` excludes
      `.devcontainer/`, `.env*` and `config/*.secret.*`) and none read at
      compile time.
- [ ] The version tag was never pushed before.
