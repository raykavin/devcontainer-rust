# Usage Manual

Step-by-step guide to working with this template: creating a project,
day-to-day development inside the dev container, working with Claude Code,
building the production image and fixing common problems.

`README.md` is the overview and reference (layout, `make init` answers,
init and setup steps, AI tooling behavior, MCP details); this manual links to
it instead of repeating it. Architecture and coding rules live in `AGENTS.md`.

## Contents

1. [Prerequisites](#1-prerequisites)
2. [Create a project from the template](#2-create-a-project-from-the-template)
3. [Join an existing project](#3-join-an-existing-project)
4. [Configure the environment](#4-configure-the-environment)
5. [Daily development](#5-daily-development)
6. [Turn the template into a project](#6-turn-the-template-into-a-project)
7. [Work with Claude Code](#7-work-with-claude-code)
8. [Manage the optional AI tooling](#8-manage-the-optional-ai-tooling)
9. [Use ECC with this template](#9-use-ecc-with-this-template)
10. [Extend the AI setup](#10-extend-the-ai-setup)
11. [Build and publish the production image](#11-build-and-publish-the-production-image)
12. [Persistent data and resets](#12-persistent-data-and-resets)
13. [Troubleshooting](#13-troubleshooting)

## 1. Prerequisites

On the host you only need:

- Docker with Compose v2 (Docker Engine on Linux, Docker Desktop on macOS or
  Windows).
- VS Code with the Dev Containers extension
  (`ms-vscode-remote.remote-containers`).
- Git, `make` and a POSIX shell to run `make init` (Linux, macOS or WSL).
- Optional: the `code` command on your `PATH`, so `make init` can open the
  container for you.

Rust, Node.js, Claude Code and every other tool are installed inside the
container. Nothing else is required on the host.

## 2. Create a project from the template

1. Clone the template under the new project's name, start a new history and
   run the configurator:

   ```sh
   git clone https://github.com/raykavin/devcontainer-rust.git my-service
   cd my-service
   rm -rf .git
   make init
   ```

   `make setup-git` creates the new repository on the first start, with your
   identity, initial branch and `origin`. Commit when you are ready; nothing
   is pushed for you.

   To receive later template updates, keep the history instead of removing
   `.git`, and rename the remote:

   ```sh
   git remote rename origin template
   git remote set-url --push template DISABLED   # never push to the template
   ```

   Later run `git fetch template` and `git merge template/main`. The merge
   touches only template files; review it like any other change.

   Clone each project into its own directory with its own name: the container
   and its volumes are named after them.

2. Answer the questions (Enter accepts the default shown in brackets). The
   steps run in this order: project name, Rust version and timezone
   (`init-project`); Git identity, remote and initial branch (`init-git`);
   whether to install Claude Code and ECC, and which Claude Code add-ons you
   want (`init-ai`, section 7); the Ruflo profile (`init-ruflo`). Each step
   saves its answers when it finishes. Where each answer is stored: README,
   [Configure](README.md#2-configure).

3. At the end, `make init` prints the configuration and offers to open VS
   Code directly in the dev container. Answer `n` to open it later: run
   `make init-open`, or open the folder in VS Code and run **Dev Containers:
   Reopen in Container**.

4. Wait for the first build. The container runs `make setup`, which
   configures Git, the AI tooling, Ruflo, private dependencies, the locked
   crates and the shell; follow its progress in the terminal
   VS Code opens. It takes a few minutes the first time; later rebuilds reuse
   the cached volumes and skip what is already installed. Steps, order and
   dependencies: README, [Initialization and setup](README.md#initialization-and-setup).

5. Check the environment in the container terminal:

   ```sh
   rustc --version
   cargo deny --version
   make help
   claude --version        # if you chose Claude Code or ECC
   ```

6. Create the Cargo project (section 6) and finish the manual steps: tokens in
   `.devcontainer/.env.local` (section 4) and the Claude Code sign-in
   (section 7).

### Change one setting later

Every answer belongs to one step, and a step can run alone. It offers the
current values as defaults and edits only its own files:

| To change | On the host | Then |
| --- | --- | --- |
| Project name, Rust version, timezone | `make init-project` | Rebuild the container |
| Git identity, remote, initial branch | `make init-git` | Rebuild the container |
| Claude Code, ECC, add-ons | `make init-ai` | Rebuild, or `make ai-setup` in the container for new add-ons |
| Ruflo profile | `make init-ruflo` | `make ruflo-setup` in the container |
| Check the current values | `make init-summary` | — |

Inside the container, re-run a setup step the same way: `make setup-rust`,
`make setup-private`, `make ai-setup` or the whole `make setup`. Finished work
is skipped.

## 3. Join an existing project

After cloning a project created from this template:

```sh
make init-git    # creates .devcontainer/.env.local and asks for your Git identity
# add any tokens you need to .devcontainer/.env.local
```

`make init-git` changes only your gitignored `.env.local`; the project's
versioned choices (Rust version, AI tooling, Ruflo profile) stay as committed.
To create the file by hand instead:
`cp .devcontainer/.env.example .devcontainer/.env.local`, then edit it.

Then open the folder in VS Code and run **Dev Containers: Reopen in
Container**. The container does not start without `.devcontainer/.env.local`.
`make setup` fetches the locked dependencies.

The file is gitignored and stays on your machine. If you want personal
Claude Code instructions, also copy `CLAUDE.local.example.md` to
`CLAUDE.local.md` (section 7).

## 4. Configure the environment

### Personal settings: `.devcontainer/.env.local`

Loaded into the container by `docker-compose.yml` (`env_file`). Never commit
it; `.devcontainer/.env.example` is the versioned template.

| Variable | Used for |
| --- | --- |
| `PROJECT_NAME` | Default crate name of `make new`, in lowercase |
| `TZ` | Container timezone |
| `GIT_CONFIG_DEV_USERNAME`, `GIT_CONFIG_DEV_EMAIL` | `git config --global user.name/user.email` |
| `GIT_REPO_ADDRESS`, `GIT_INIT_DEFAULT_BRANCH` | `origin` remote and initial branch |
| `GIT_PRIVATE_HOST`, `GIT_CONFIG_TOKEN` | Private Git dependencies over HTTPS (both required) |
| `CARGO_REGISTRIES_<NAME>_INDEX`, `CARGO_REGISTRIES_<NAME>_TOKEN` | Private Cargo registry, read by Cargo itself |
| `AI_VEGA_SCOPE` | Optional: `frontend` or `backend` role for `make ai-vega` |
| `GITHUB_PERSONAL_ACCESS_TOKEN`, `CONTEXT7_API_KEY` | Optional MCP servers |

Rules:

- Values are read literally. Wrap a value in single quotes if it contains
  `$` or ` #`.
- Changes apply only to a new container: run **Dev Containers: Rebuild
  Container**. Reloading the window is not enough.
- Every lifecycle step is idempotent, so rebuilding is always safe.

### Private dependencies

- **Git dependencies.** `make setup-private` (`.devcontainer/setup/private.sh`)
  runs on container creation and skips itself when `GIT_PRIVATE_HOST` or
  `GIT_CONFIG_TOKEN` is not set. Git then authenticates with your token on
  `https://<GIT_PRIVATE_HOST>/`, and Cargo fetches through the Git command. Use
  a read-only token.
- **Cargo registry.** No step is needed: Cargo reads the two variables. For a
  registry named `company` set `CARGO_REGISTRIES_COMPANY_INDEX` and
  `CARGO_REGISTRIES_COMPANY_TOKEN`, then use
  `my-crate = { version = "1", registry = "company" }`.
- **Policy.** Add the host or registry under `[sources]` in `deny.toml`;
  `make security` rejects unknown ones.

Credentials stay in `.env.local` and the container's Git configuration, never in
the repository. `make build` has no access to them: a production build with
private crates needs a [build secret](https://docs.docker.com/build/building/secrets/)
in `Dockerfile`, never a build argument.

### Application configuration

- Read environment variables once at startup into a typed struct, validate them
  and stop with a message that names the variable.
- Development values go in `.devcontainer/.env.local`. A gitignored
  `config/*.secret.*` file is possible for settings that do not fit a variable.
- Never use `env!` for settings: the value is compiled into the binary.
- Add new settings with `/add-config` in Claude Code, or by hand following
  `.claude/rules/rust.md` ("Configuration").

## 5. Daily development

All commands run in the container terminal (fish shell) from the repository
root.

| Task | Command |
| --- | --- |
| Compile, warnings as errors | `make compile` |
| Format | `make format`; check only: `make format-check` |
| Run tests | `make test`; by name: `make test ARGS="greets"` |
| Coverage | `make coverage` (HTML report in `target/llvm-cov/html/`) |
| Static analysis | `make lint` (Clippy) |
| Documentation | `make doc` (HTML in `target/doc/`) |
| Vulnerable crates, licenses, sources | `make security` |
| Everything above except coverage | `make check` |
| Run the application | `make run`; with arguments: `make run ARGS="--help"`; one of several binaries: `BIN=name` |
| Fetch or update dependencies | `make deps` · `make deps-update` |
| Add a dependency | `cargo add serde --features derive` |
| Remove build artifacts | `make clean` |
| Debug | VS Code **Run and Debug**, or **Debug** above a `main` function or test |

Notes:

- `ARGS` goes to the program in `make run` and to `cargo test` in `make test`.
  After `--` it reaches the test binary: `make test ARGS="-- --nocapture"`.
- rust-analyzer checks with Clippy on save and builds in its own directory inside
  `target/`, so it does not block the terminal. This uses more disk space; `make
  clean` frees it.
- The first `make security` downloads the advisory database to `~/.cargo`.
- Port 8080 is published on the host's loopback interface. A server must listen
  on `0.0.0.0` inside the container to be reachable.
- VS Code **Tasks: Run Task** offers tests, checks and the AI sessions.
  To bind a key, add this to your user `keybindings.json`:

  ```json
  { "key": "ctrl+alt+p", "command": "workbench.action.tasks.runTask", "args": "AI: Polaris (Tech Lead)" }
  ```

### Where new code goes

The defaults and dependency rules are in `AGENTS.md` ("Structure and
boundaries"). A typical feature touches, in order:

| Step | Location |
| --- | --- |
| Types and rules, as pure functions | `src/<area>.rs` or `src/<area>/` |
| Migration and queries, with a database | `migrations/`, storage module of the area |
| Public operation of the area | `src/<area>.rs`, exported in `src/lib.rs` when needed |
| Task, when work runs concurrently | The area's module; started and awaited from `main.rs` |
| Client of an external service | `src/<service>.rs` |
| Route or command | `src/http/`, `src/cli.rs` |
| Page or component | `frontend/`, `templates/` |
| Tests | Next to the code, and `tests/` for the public API |

In a workspace the same layout repeats inside `crates/<crate>/`.

```mermaid
flowchart TD
    M["main: settings, wiring, shutdown"] --> E["Entry points: HTTP, CLI, message consumer"]
    E --> D["Domain: types and rules"]
    M --> T["Owned tasks"]
    T --> D
    I["Storage and external clients"] --> D
    M --> I
```

Arrows point to what a part depends on: the domain depends on nothing else.

Before writing infrastructure code, check what the standard library and the
present dependencies provide (`.claude/docs/libraries.md`).

### Definition of done

A change is complete when `make check` passes, new behavior has tests, public contracts are preserved,
and the docs are updated. The full list and the changes that need approval
are in `AGENTS.md` ("Working agreement").

## 6. Turn the template into a project

Run `/bootstrap-project` in Claude Code, or follow
`.claude/skills/bootstrap-project/checklist.md` by hand.

The template starts with a Hello World application in `src/` and `tests/`. Use
`make run` and `make check` to confirm that the environment works. `make new`
then replaces it with the type you choose:

| You are building | Command in the container |
| --- | --- |
| Service, worker, event processor or AI agent platform | `make new` |
| CLI | `make new` |
| Library | `make new TYPE=lib` |
| Several crates versioned together | `make new TYPE=workspace` |

Then run `make check`.

`make new` deletes the starter only while its files are unchanged. After you
edit it, the command stops and changes nothing: either continue from the
starter and rename `my-app` and `my_app`, or move your files elsewhere first.
The `LICENSE` file covers the template; choose the license of your project.

**Web service.** Add a framework to an application, for example:

```sh
cargo add axum serde_json
cargo add tokio --features rt-multi-thread,macros,net,signal
cargo add serde --features derive
```

`.claude/docs/web-patterns.md` has a router with error mapping, authentication
extractor, graceful shutdown and tests. Listen on `0.0.0.0:8080` and add a
`/health` route for `HEALTHCHECK_URL`.

**CLI.** `cargo add clap --features derive`. `make release` builds the binary;
it runs on Linux systems with the same or a newer glibc than Debian 13.

**Workspace.** Add crates with `cargo new --lib crates/billing`. They inherit the
version, edition, `publish = false` and lints from the root `Cargo.toml`. With
several binaries pass `BIN=<name>` to `make run` and `make build`.

**Library.** To publish it, remove `publish = false` and add `license`,
`description` and `repository` to `Cargo.toml`. `cargo publish` asks for approval
in Claude Code.

**Web interface in Rust.** Add the `wasm32-unknown-unknown` target in
`.devcontainer/Dockerfile` and the build tool of your framework (`trunk`, `dx` or
`cargo-leptos`), then create the application in `frontend/`.

## 7. Work with Claude Code

### First session

1. Open the Claude Code panel in VS Code, or run `claude` in the terminal,
   and sign in. Sign-in is never automated; credentials persist in the
   `claude_code` volume, so you sign in once per machine, not per rebuild.
2. Accept the folder trust prompt. Until you do, the project's permissions,
   hook and MCP approvals in `.claude/settings.json` are ignored.
3. Optional: create `CLAUDE.local.md` from `CLAUDE.local.example.md`
   (`make init-ai` does it for you) with personal preferences. It is gitignored
   and loads in every session.

Claude reads `CLAUDE.md` and `AGENTS.md` at startup, and the rules in
`.claude/rules/` when it touches matching files. You don't need to repeat
the project's conventions in your prompts.

### Named sessions

Use this optional mode to work with terminals you control. Start from a
trusted repository with a committed HEAD. Open four terminals as the same
user in the same container and run one line in each from the project root.

```sh
make ai-polaris
make ai-sirius
make ai-vega
make ai-rigel
```

In VS Code, the task "AI: Team" opens the same four sessions side by side.
Each command starts only its own session. You can omit an unused writer.
For a dedicated code review session, run `make ai-nash` in a fifth terminal.
Otherwise Polaris delegates Nash's review to the existing `code-reviewer`
subagent on demand. Use one review route per revision.

Polaris coordinates with Sonnet and the Opus advisor. Sirius owns the
backend: domain, async tasks, persistence, integrations and HTTP handlers.
Vega owns the web interface: `frontend/`, or templates and static assets. In a
project without one, Vega is a second backend writer for adapters,
persistence and integrations. Set `AI_VEGA_SCOPE` to `frontend` or `backend`
to override the detection, for example before the first page exists. Each writer gets a fresh
`--worktree` based on local HEAD, without `target/`, so its first build
compiles every dependency. Uncommitted changes stay in the main
checkout. Rigel and Nash use that checkout without direct editing or
delegation tools. They retain Bash, so their instructions limit its use
to testing and inspection for Rigel and read-only inspection for Nash.

In Polaris, run `/list-agents` and confirm the local names and working
directories. Then try the following request.

```text
/orchestrate sessions Implement the agreed order search endpoint and the page that shows it, then check the acceptance criteria and review the diff.
```

Polaris sends the agreed contract, task ID, baseline, owned paths and checks
to each selected writer. The writers leave their changes uncommitted.
Polaris verifies the reports and integrates the changes. Two independent
checks can then run in parallel on the same revision.

- **Rigel (QA)** tests behavior against the acceptance criteria. The report
  includes expected and observed results, failures and skipped checks.
- **Nash (code review)** checks the diff for correctness, architecture,
  security risks, performance and test quality. Findings include severity
  and source locations.

Polaris checks both reports, coordinates fixes and runs `/validate`.
Keep worktrees until integration is verified.
For a new baseline, start new writers after closing the old sessions.
Only publish or merge with explicit approval.

**If a session is missing**, check `claude --version`, project trust and
[local messaging](https://code.claude.com/docs/en/cross-session-messaging).
The CLI needs access to local sockets. If messaging is unavailable, paste
each unsent assignment into its intended terminal and return the JSON
report to Polaris. Relay QA and dedicated code review reports separately.
If delivery is uncertain, check the receiving terminal before resending
or switching to a subagent.

**Custom names** are optional. Set any of `AI_POLARIS_NAME`,
`AI_SIRIUS_NAME`, `AI_VEGA_NAME`, `AI_RIGEL_NAME` and `AI_NASH_NAME` in
`.devcontainer/.env.local` and rebuild, or export the same values in all
terminals before launch. For example, `export AI_POLARIS_NAME=Orion`
renames the lead while the command stays `make ai-polaris`. Use distinct
names with letters, digits, dots, underscores or hyphens. Avoid a leading
hyphen. For individual work, `make ai` has no profile or roster.

### Coordinate a complex change

Start `make ai`. Try `/orchestrate pipeline Trace the event flow and verify the contract`
for dependent stages. Use `/orchestrate workers Implement two independent message consumers`
after agreeing on the shared contracts and tests. The coordinator checks
the current commit, assigns exact files to `rust-implementer` or
`frontend-implementer` and inspects the worktrees before integration. Uncommitted inputs stay in
the main session. The coordinator runs the combined checks there.

Check each JSON handoff against the actual worktree, including untracked
files. In `/orchestrated-run`, inspect `reason` on rejected reports and
`summaryReason` on rejected synthesis. Keep successful siblings and resolve
the missing evidence before integration. A received report still requires
independent verification.

Use `/orchestrate compare` or `swarm` for independent hypotheses. Request
`mesh` for a direct peer exchange or `hierarchical` for one lead with
specialists. These investigations are read only. Check `/tasks` or
`/workflows` for actual runs. Ruflo remains optional.

Run `make ai-test` for the offline suite and `make ai-test-cli` for the
installed CLI with a local simulated provider. See the
[orchestration guide](.claude/docs/orchestration.md) for structured
inputs, costs and how to handle blocked or incomplete results.

### Start a Sonnet session with an Opus advisor

From the project root inside the container, run `make ai`. It starts
`claude --model sonnet --advisor opus` for this session. Sonnet edits files,
runs checks and can ask Opus for guidance on a difficult decision. `Explore`
uses Haiku for file searches. In a project built from this template,
ask it to locate a trait, its implementations and its callers and return
file and line references.

To use the same models when starting from VS Code, merge these two keys
into your `.claude/settings.local.json` and open a new Claude session.

```json
{
  "model": "sonnet",
  "advisorModel": "opus"
}
```

Check `/advisor` for the selected advisor and `/tasks` for the model of a
running subagent. The transcript shows `Advising` and the result when an
advisor call occurs. The advisor is experimental and requires a compatible
CLI, provider and model pair. If unavailable, `claude --model opusplan`
uses Opus in plan mode and Sonnet for execution when both are available.
See the [advisor requirements](https://code.claude.com/docs/en/advisor#requirements).

To measure usage, run the same task in two fresh checkouts of the same
commit. Use your usual setup in one and `make ai` in the other. Record
`/usage` before and after each run and compare API cost or subscription
usage alongside validation results and rework. Each advisor call reads the
full conversation, and eligible subagents can also consult it.

### Skills and commands

Type `/` in Claude Code to list them.

| Use | Type |
| --- | --- |
| Implement a feature end to end | `/implement-feature Add an importer that retries failed files with backoff` |
| Fix a bug test-first | `/fix-issue The worker stops silently when a request times out` |
| Review pending changes | `/review-changes` (or `/review-changes main..HEAD`, or file paths) |
| Add tests | `/add-tests src/billing.rs` |
| Hand-written double of a trait | `/add-mock Mailer` |
| New configuration setting | `/add-config IMPORT_CONCURRENCY usize parallel imports, default 10, optional` |
| Dependency audit | `/audit-deps` |
| Run the definition-of-done checks | `/validate` |
| Bootstrap the template | `/bootstrap-project` |
| Build and push the image (on the host) | `/deploy` |

Claude can also start `/orchestrate`, `/implement-feature` and `/validate` on its own when a
request matches them. The others run only when you type them. Details and
the reasoning behind the split are in `CLAUDE.md`. With ECC installed, its
commands show up in the same menu as `/ecc:<name>` (section 9).

### Optional add-ons

Installed when you select them in `make init-ai` (sources, licenses and install
method: README, [Add-ons](README.md#add-ons)). See what you have with
`claude plugin list` and `ls ~/.claude/skills`.

| Add-on | How to use it | Notes for this repository |
| --- | --- | --- |
| `ponytail` | Always on. `/ponytail lite\|full\|ultra\|off` changes the level; `/ponytail-review` reviews the current diff, `/ponytail-audit` the whole repository | Aims for the smallest change that solves the task and prefers what the project already has and the standard library, which matches the rule in `.claude/rules/rust.md`. Its band (cost, tokens, agent time above the prompt) shows in the terminal CLI, not in the VS Code panel; `/ponytail band` hides it. Task data stays local in `~/.config/ponytail/band/`; no webhook is configured |
| `grill-me` | `/grill-me` before `/implement-feature`, to settle open decisions | Asks in rounds, with a recommended answer for each question, and looks up in the code what it can answer itself |
| `caveman` | `/caveman` or "caveman mode"; "stop caveman" or "normal mode" to go back | Shortens prose only: code, commands, paths and error messages stay exact. Off until you call it |
| `agent-browser` | Ask Claude to open a page, check a UI or take a screenshot. The CLI is on your PATH too: `agent-browser open example.com`, `agent-browser snapshot -i`, `agent-browser close` | Its skill tells Claude to prefer it over other web tools, so Claude may open a browser where a plain fetch would do; say so if you want otherwise. Chrome is downloaded again on each new container |
| `find-skills` | Ask "is there a skill for X?" | Installing runs `npx skills add`, which asks for your permission. Install globally (`-g`): a project install writes into this repository's `.claude/skills/` and shows up in `git status`. Read a third-party skill before keeping it |

The repository's `AGENTS.md`, `CLAUDE.md` and rules still win when an add-on
suggests something different.

### Renew context with a handoff

See the [Handoff guide](.claude/docs/Handoff.md) for the recommended daily
routine, work-cycle diagram, and multi-agent checkpoint guidance.

Based on [Aysllan Ferreira's handoff guide](https://cta.aysllan.com/plano).
The native `/handoff` skill implements the guide's six-part handoff
without requiring an external plugin or additional installation.

1. When a session grows long, starts repeating mistakes, or needs to
   pause for the day, invoke `/handoff` (or `/handoff foca no <problem>`).
2. Claude checks actual files and Git state, writes `handoff.md` in
   the project root, and shows failed attempts and the next step for
   confirmation.
3. After confirming, run `/clear` yourself or open a new session in
   the same project.
4. Run `/handoff ler` (English alias: `/handoff read`). Claude verifies
   the files against the handoff, reports drift and asks whether to
   proceed before implementing.

The file records objective, current state (tested and untested), files
involved, changes made, failed attempts (FAILED, DISCARDED, DO NOT REPEAT)
and the first next step. Explicitly recording why attempts failed is
essential; do not turn this into a generic conversation summary.

The handoff is local and ignored by Git by default. It never replaces
commits, project rules, tests or required approvals. Do not include
secrets; inspect it before sharing. Earlier compacted history may be
missing, and the skill must disclose that limitation. No fixed context
threshold or automatic clearing is imposed. Use it for long sessions,
not every minor edit; keep normal project validation and reviewer
selection after resuming. Ponytail, Caveman and ECC remain optional.

### A typical feature workflow

1. Describe the feature with `/implement-feature`. For large changes, ask
   for a plan first (plan mode: Shift+Tab in the CLI) and approve it.
2. Answer the questions Claude raises: API contract, schema changes and
   anything listed under "Ask for explicit approval before" in `AGENTS.md`.
3. Run `/review-changes` and ask Claude to fix the findings you agree with.
4. Make sure `/validate` passed, then review the diff and commit yourself.

### Guardrails

| Behavior | Examples |
| --- | --- |
| Runs without asking | `cargo check/build/test/clippy/doc`, `cargo fmt --check`, `cargo deny check`, dependency queries, the matching `make` targets, read-only Git |
| Asks first | `git push`, `git reset --hard`, `git clean`, `make build/deploy`, `cargo publish/yank/login/install`, destructive `sqlx` and `diesel` commands, and write options of the commands above: `cargo clippy --fix`, `--target-dir`, `git diff/log/show --output` |
| Denied | Reading `.devcontainer/.env.local`, `config/*.secret.*`, `.env*`, Cargo credentials |
| Blocked by the hook | `--no-verify`, deleting `~/.cargo`, `~/.claude` or `.git`, printing secret files |

When the hook blocks a command, Claude explains why it needed it. If you
agree, run the command yourself. Personal permission tweaks go in
`.claude/settings.local.json` (gitignored), never in the shared
`settings.json`.

### MCP servers

None is active by default. `.mcp.example.json` has GitHub and Context7: follow
README, [MCP servers](README.md#mcp-servers), and check with `/mcp` inside Claude
Code.

For Rust code intelligence install the official plugin once per developer. It uses
the `rust-analyzer` of the image:

```sh
claude plugin install rust-analyzer-lsp@claude-plugins-official
```

### Other agents

Codex, Cursor, Copilot and other agents read `AGENTS.md` at the repository
root. It points to the rules and references under `.claude/` as plain
Markdown files, so those agents can follow the same conventions. The template
does not install their CLIs. To use Codex in the container, install it there
(Node.js is available after `make ai-setup`) and start it at the repository
root. The named sessions, subagents and hooks are specific to Claude Code.

## 8. Manage the optional AI tooling

| Task | How |
| --- | --- |
| Change what is installed | Run `make init-ai` on the host (or edit `AI_INSTALL_CLAUDE`, `AI_INSTALL_ECC` and the `ai:claude-extension` line in `.devcontainer/devcontainer.json`), then rebuild |
| Retry a failed install | `make ai-setup` in the container |
| Update the Claude Code CLI | `claude update` (the VS Code extension updates through VS Code) |
| Check installed plugins | `claude plugin list` |
| Pause ECC / remove ECC | `claude plugin disable ecc@ecc` / `claude plugin uninstall ecc@ecc` |
| Change the add-ons | Run `make init-ai` on the host (or edit `AI_ADDONS` in `.devcontainer/devcontainer.json`), then rebuild or run `make ai-setup` |
| Update a skill add-on | Run its install command again: `npx skills add <repo> --skill <name> --global --agent claude-code --copy` (repositories in README, [Add-ons](README.md#add-ons)) |
| Remove an add-on | `claude plugin uninstall ponytail@ponytail`; for a skill, delete its folder in `~/.claude/skills/`; `sudo npm uninstall -g agent-browser` |
| Configure ECC hooks | `/plugin configure ecc@ecc` inside Claude Code |

Turning a choice off stops future installs; it does not uninstall what is
already in the `claude_code` volume. ECC adds roughly 35k tokens of context
to every session; read README, [AI tooling](README.md#ai-tooling) before
enabling it, and section 9 for how to use it here.

## 9. Use ECC with this template

[ECC](https://github.com/affaan-m/ECC) is a generic, multi-language plugin
(version 2.2.3: 72 agents, 328 skills, 99 commands, plus hooks). Nothing in
the repository has to change to use it: once installed, all of it is
available under the `ecc:` namespace. Only a few pieces matter for a
Rust project, and some of them conflict with this repository's rules.

### Recommended daily workflow

Use Ponytail full mode for ordinary work and ECC on demand with minimal
hooks. The installer prints these recommendations without changing user
preferences. Keep project guardrails active.

| Task | Workflow |
| --- | --- |
| Small bug or feature | Existing code, standard library first; minimal coherent change; native validation |
| Complex or cross-module feature | Plan mode or ECC planning; implementation; targeted review; validation |
| Substantial diff | Native review; Ponytail simplicity review if available; an ECC specialist only for a concrete gap |
| Repository simplification | Explicit Ponytail audit; agree on scope; implement and validate |

Preserve public contracts, boundaries, error semantics, cancellation and
tests. Do not introduce an async runtime or layers
into libraries or CLI projects without a requirement. Skip unrelated
language specialists. Use `/context` to inspect usage, `/compact`
at logical milestones and `/clear` between independent tasks after retaining
needed decisions. Compare token usage, diff size, dependencies and
regressions across comparable tasks rather than minimizing lines alone.
No global model or compaction threshold is imposed.

### Communication efficiency with Caveman

Caveman is an optional skill, not an always-on hook. Claude is instructed
to select it automatically for routine development communication when
installed, enabled and callable. You can also invoke `/caveman` manually
and say "stop caveman" to return to normal communication; that preference
must be respected. Keep progress updates, summaries and validation reports
concise, but retain technical details, failures and blockers. Documentation,
source code, commit messages, pull requests and application content retain
their normal quality and style. Expand architectural or security explanations
when needed. If the skill is unavailable, use concise communication directly.

Ponytail targets implementation complexity; Caveman targets conversational
output; ECC provides targeted development assistance. None is a substitute
for project rules or validation.

### Native review agents

The project reviewers are the primary review layer; ECC and Ponytail
supplement concrete gaps, not every review.

| Agent | Model | Automatic trigger |
| --- | --- | --- |
| code-reviewer | Sonnet | Substantial features, non-trivial fixes, contract changes and refactors |
| security-auditor | Opus | Security-sensitive changes, regardless of size |

Explicit review requests also trigger the relevant reviewer. Trivial
low-risk fixes can be inspected directly. Reviewers are read-only,
do not spawn other agents, and report evidence, impact and suggested
fixes using Critical, Blocking, Should fix and Nit; security severity
is retained separately. The parent may run independent reviews in parallel,
deduplicate findings, correct in-scope issues and validate. Reuse review
results only for unchanged inputs. Model choices are per agent, not a
global subagent model override. If delegation is unavailable, report the
limitation and review directly.

### Calling ECC components

| Component | How |
| --- | --- |
| Commands and skills | Type `/ecc:<name>`, e.g. `/ecc:rust-review`, `/ecc:plan "Add customer import"` |
| Subagents | Claude may delegate to them based on their description. Ask explicitly with `@agent-ecc:<name>` or "use the ecc:rust-reviewer agent" |
| Hooks | Run automatically in every session, alongside the project's hook |

The prefix keeps ECC apart from the repository: `code-reviewer` is the
project's subagent, `ecc:code-reviewer` is ECC's.

### What is useful here

Start with the repository's own tool; use ECC as a complement.

| Need | Repository first | ECC complement |
| --- | --- | --- |
| Plan a large change | Plan mode, then `/implement-feature` | `/ecc:plan "<feature>"`: a written plan from the `planner` agent before any code |
| Review changes | `/review-changes` | `/ecc:rust-review` (agent `rust-reviewer`) for a second opinion |
| Fix compile or borrow checker errors | `/validate` to see the failures | `/ecc:rust-build` (agent `rust-build-resolver`): small fixes until the build passes |
| Test patterns | `/add-tests`, `/fix-issue` | `/ecc:rust-test`, skill `rust-testing` |
| Rust idioms | `.claude/rules/rust.md`, `.claude/rules/concurrency.md` | Skill `rust-patterns` |

### Conflicts and which side wins

The repository's `AGENTS.md`, `CLAUDE.md` and `.claude/rules/` win when ECC
says something different; `CLAUDE.md` tells Claude so. Known differences:

- **Coverage.** `/ecc:rust-test` and the `tdd-guide` agent aim for 80%+ coverage. This repository has no coverage gate unless a task asks for one
  (`.claude/rules/testing.md`); treat the number as a suggestion.
- **Proactive agents.** The descriptions of `rust-reviewer`, `code-reviewer`, `planner` and `tdd-guide` ask Claude to use them proactively. If Claude
  delegates to them where you expected the repository's workflow, name the
  tool you want (`/implement-feature`, `/review-changes`).
- **Architecture.** ECC's patterns are generic and don't know this project's
  boundaries, and may suggest crates that it does not use. Follow `AGENTS.md` and
  `.claude/docs/libraries.md`.
- **Rule packs.** Don't copy ECC's `common` rule pack into `~/.claude/rules`
  (README, [AI tooling](README.md#ai-tooling)).

### Context cost

- ECC adds about 35k tokens of always-on context
  (`claude plugin details ecc@ecc`).
- Every skill and command name is listed in every turn. Their descriptions
  share a budget of 1% of the context window, and the least-used
  descriptions are dropped first. With hundreds of ECC entries, Claude rarely
  finds one on its own: call the ones you want by name.
- Pause ECC when you don't need it: `claude plugin disable ecc@ecc` (and
  `enable` later). To turn it off only in this project, on your machine,
  add this to `.claude/settings.local.json`:

  ```json
  { "enabledPlugins": { "ecc@ecc": false } }
  ```

### Hooks and profiles

ECC's hooks need Node.js 18 or later (installed by `make ai-setup`). Choose how
much they do with `/plugin configure ecc@ecc`:

| Option | Effect |
| --- | --- |
| `hook_profile: standard` (default) | Adds GateGuard, which asks Claude for concrete facts before the first edit of each file and before Bash commands, and config protection, which blocks edits to existing linter and formatter configs. Its end-of-turn format and type check covers JS/TS only |
| `hook_profile: minimal` | Keeps a small set of session hooks (session summary and evaluation, cost tracking, hookify rules) |
| `hooks_enabled: false` | Keeps ECC's skills, commands and agents without any hook |

`minimal` is a reasonable start for this repository: the project's own hook
already blocks destructive commands, and most of the `standard` extras
target JS/TS or add questions before edits. Switch to `standard` if you
want GateGuard's checks.

## 10. Extend the AI setup

Keep shared, tool-agnostic guidance in `AGENTS.md` and Claude Code-specific
notes in `CLAUDE.md`. Everything else has a dedicated place:

| To add | Create | Notes |
| --- | --- | --- |
| A mandatory rule for an area | `.claude/rules/<area>.md` | Start with a `paths:` list so it loads only for matching files; add it to the table in `AGENTS.md` |
| Background or patterns | `.claude/docs/<topic>.md` | Never loaded automatically; reference it from a rule or skill |
| A multi-step procedure | `.claude/skills/<name>/SKILL.md` | `name` and `description` frontmatter; add `disable-model-invocation: true` if only people should start it |
| A prompt shortcut | `.claude/commands/<name>.md` | `description`, `argument-hint`, `$ARGUMENTS` in the body; this repository marks commands `disable-model-invocation: true` |
| A specialized reviewer or helper | `.claude/agents/<name>.md` | `name`, `description`, `tools`; read-only agents also set `disallowedTools: Write, Edit` |
| A command that must never run | `.claude/hooks/validate-bash.sh` | Add a pattern and a `block` message; keep the list short |
| How a `domain-lead` may delegate | `.claude/hooks/limit-delegation.cjs` | Keep the allowed list read-only; update `.claude/tests/test-limit-delegation.cjs` |
| A shared permission | `.claude/settings.json` | `allow`, `ask` or `deny` rules |

Use the existing files as models, avoid names that clash with built-in
commands (`/review`, `/init`, `/security-review`, ...) and list new skills
and commands in `CLAUDE.md`.

## 11. Build and publish the production image

Docker is not available inside the dev container: run these on the host.

```sh
make build PROJECT_NAME=my-service VERSION=1.2.0   # image my-service:1.2.0
make deploy PROJECT_NAME=my-service VERSION=1.2.0  # docker push my-service:1.2.0
```

- The image is built with the Rust version selected for the dev container and
  contains one binary, without the toolchain.
- With several binaries select one: `make build BIN=worker PROJECT_NAME=...`.
- `make deploy` pushes the image name as built, which targets Docker Hub. For
  another registry include it in `PROJECT_NAME` in both commands
  (`.claude/skills/deploy/deploy-config.md`).
- Pass settings as environment variables and program arguments after the image:

  ```sh
  docker run --rm -p 8080:8080 \
    -e DATABASE_URL -e HEALTHCHECK_URL=http://localhost:8080/health \
    my-service:1.2.0 serve
  ```

- The health check requests `HEALTHCHECK_URL`. Without it a running process counts
  as healthy, which is enough for workers but not for HTTP services.
- Handle SIGTERM to finish running work (`.claude/docs/concurrency-patterns.md`).
  Without a handler the process stops at once.
- Every source change recompiles the dependencies in the image; only downloads are
  cached. For large projects consider
  [cargo-chef](https://github.com/LukeMathWalker/cargo-chef) in `Dockerfile`.
- To try the optimized binary without an image, run `make release` in the dev
  container.
- In Claude Code, `/deploy` runs the pre-flight checks and asks before
  building or pushing.

## 12. Persistent data and resets

Three named volumes survive rebuilds:

| Volume | Mounted at | Holds |
| --- | --- | --- |
| `cargo_home` | `/home/vscode/.cargo` | Downloaded crates, advisory database, `cargo install` binaries, Cargo credentials |
| `ruflo_data` | `/home/vscode/.ruflo-project` | Ruflo CLI and memory, empty while the profile is `off` |
| `claude_code` | `/home/vscode/.claude` | Claude Code credentials, settings, history, plugins |

- Sign out of Claude Code: `/logout` inside Claude Code.
- Full reset: close VS Code, find the project's volumes with
  `docker volume ls` (their names start with the Compose project name) and
  remove them with `docker volume rm`. You will need to sign in to Claude
  Code again, and crates will be downloaded again.
- `target/` is in the project directory; `make clean` removes it.
- Free disk space used by old image layers: `docker builder prune` on the
  host.

## 13. Troubleshooting

| Symptom | Cause and fix |
| --- | --- |
| Container doesn't start; Compose says `.env.local` is not found | Create it: `cp .devcontainer/.env.example .devcontainer/.env.local` |
| Changed `.env.local` but nothing changed | Run **Dev Containers: Rebuild Container**; env files are read when the container is created |
| Port 8080 already allocated | Another container from this template is running. Stop it or change the published port in `docker-compose.yml` |
| Build log shows "AI tooling setup incomplete" | Usually network or proxy. Fix it and run `make ai-setup`; the rest of the container works |
| `make ai-setup` fails while installing Node.js | `.devcontainer/setup/node.sh` downloads Node.js from nodejs.org (the orchestration checks, ECC and add-ons need it; add-ons need 22.20 or later). Allow access to nodejs.org through your proxy and retry |
| agent-browser can't start Chrome | Run `agent-browser install --with-deps` again; it reinstalls the browser and its system libraries |
| `claude: command not found` | Claude Code wasn't selected or its install failed: `make ai-setup`, then open a new terminal |
| Claude ignores project permissions, hook or MCP approvals | The folder isn't trusted yet: accept the trust prompt in a new session |
| `claude mcp list` warns `Missing environment variables` | Set the variable in `.devcontainer/.env.local` and rebuild |
| ECC's `chrome-devtools` MCP server shows as failed | Expected: it needs Chrome and `npx`, which this container doesn't have. Harmless |
| A Bash command was blocked by `validate-bash.sh` | Intended guardrail (section 7). Run the command yourself if you really need it |
| `make ...` says there is no `Cargo.toml` | Create the project with `make new` (section 6) |
| `make new` says `Cargo.toml` already exists | The starter was changed or a project exists; see section 6 |
| `make security` reports an unlicensed crate | Your own crate has no `license`: add one, or `publish = false` |
| `make security` rejects a license or source | Decide whether to accept it, then add it to `deny.toml` with a reason |
| `make security` reports an advisory | Update the crate (`cargo update -p <crate>`). Ignore it only with a reason in `deny.toml` |
| A crate fails to build and mentions `pkg-config`, a header or `cmake` | Install the system library in `.devcontainer/Dockerfile` and in both stages of `Dockerfile`, or enable the crate's bundled or rustls feature |
| The production binary stops with "error while loading shared libraries" | Add the library to the runtime stage of `Dockerfile` |
| `could not determine which binary to run` | Pass `BIN=<name>`, or set `default-run` in `Cargo.toml` |
| The server is not reachable on the host | It must listen on `0.0.0.0:8080`, not on `127.0.0.1` |
| `Blocking waiting for file lock on build directory` | Another Cargo command is running; it continues when that one ends |
| A component or target added with `rustup` disappeared | The toolchain is part of the image: add it in `.devcontainer/Dockerfile` |
| Container creation stops with an error from `make setup` | A required step failed (Git, private access, dependencies, shell). Fix the cause and run `make setup`, or only the failed step, in the container terminal |
| `make setup-...` says it runs inside the dev container | Setup targets change global Git and system settings, so they refuse to run on the host. Use `make init` there |
