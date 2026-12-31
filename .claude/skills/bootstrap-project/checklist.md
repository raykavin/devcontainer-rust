# Project bootstrap checklist

Items marked **[decision]** require confirmation from the person responsible.
Skip sections that do not apply to the project.

## 1. Architectural decisions

- [ ] Confirm the domain and purpose; record them in `README.md`.
- [ ] **[decision]** Project type and application name:

  | Project | Command |
  | --- | --- |
  | Service, worker, event processor, agent platform, CLI | `make new` |
  | Library | `make new TYPE=lib` |
  | Several crates versioned together | `make new TYPE=workspace` |

- [ ] **[decision]** Async runtime or threads. A CLI or a CPU-bound program often
      needs no runtime (`.claude/rules/concurrency.md`).
- [ ] **[decision]** Database, if any, and where it runs in development.
- [ ] **[decision]** Is there a web interface: a WebAssembly or JavaScript
      application in `frontend/`, or server templates? It defines Vega's role
      (`AGENTS.md`, "Agent team").
- [ ] **[decision]** License, and whether crates are published. Then remove
      `publish = false` from those crates.

## 2. Project

- [ ] Run `make new ...` and `make check`.
- [ ] Name the domain modules or crates and their dependency direction.
- [ ] Add dependencies one by one, with only the features needed; share versions
      through `[workspace.dependencies]` in a workspace.
- [ ] Review `deny.toml`: accepted licenses, private registries and Git hosts.

## 3. Services and tasks (when used)

- [ ] Shutdown on SIGTERM and Ctrl+C with a deadline
      (`.claude/docs/concurrency-patterns.md`).
- [ ] Owner, failure policy and queue limit of every long-running task.

## 4. Configuration and secrets

- [ ] Every deployment setting is read and validated once at startup and
      documented in `README.md`.
- [ ] Development placeholders in `.devcontainer/.env.example`; real values
      only in `.env.local` or the deployment environment.

## 5. Database (when used)

- [ ] Host, user and password for development read from the environment.
- [ ] Decide who runs migrations, and the deploy step that calls them
      (`.claude/docs/database-patterns.md`).

## 6. Web (when used)

- [ ] Authentication approach **[decision]**; authorization per operation.
- [ ] Error mapping in one place from the first endpoint.
- [ ] Allowed origins, CSRF and session settings, body limits and timeouts reviewed.

## 7. Observability

- [ ] Sensitive fields identified up front; their types hide them in `Debug`.
- [ ] Log format and filter (`RUST_LOG`); spans or metrics for the main operations.

## 8. Production image

- [ ] Several binaries: `BIN` in the build command.
- [ ] `make release` works in the container and `make build` on the host.
- [ ] HTTP services: `/health` route and `HEALTHCHECK_URL`.
- [ ] System libraries of the crates in the build and runtime stages.

## 9. Quality and documentation

- [ ] CI pipeline that runs `make check` **[decision: provider]**.
- [ ] `README.md` describes the project: architecture, configuration, running
      and testing.
- [ ] `AGENTS.md` "Template status" removed, and its structure section updated
      to the real modules.

## 10. Deploy

- [ ] Registry naming decided (see `.claude/skills/deploy/deploy-config.md`).
- [ ] Orchestrator manifests and automated rollback only on explicit request.

Done when `/validate` passes and the definition of done in `AGENTS.md` holds.
