---
name: bootstrap-project
description: Turns a fresh clone of this Rust devcontainer template into a real project - Cargo project generation, module and crate boundaries, configuration, quality checks, CI and production image - confirming each architectural decision with the user. Use when starting a new project from the template or when asked to set up, bootstrap or initialize the project.
disable-model-invocation: true
---

# Bootstrap a project from the template

Goal: leave the repository compiling, tested and documented for the real
project, without inventing decisions.

## How to run it

1. Read `AGENTS.md` (template status) and `README.md`.
2. Walk through [checklist.md](checklist.md) section by section.
3. Items marked **[decision]** need the user's answer. Collect them in a
   single question round at the start, with a recommendation for each; don't
   decide alone.
4. Apply the changes for each section, then run `/validate`.
5. Report: decisions taken (and by whom), files changed, items left open.

## Notes

- `make init` (host) already configured the dev container: project name,
  Rust version, Git, timezone and AI tooling. Don't redo that here; a
  single answer can be changed later with its `make init-<step>` target.
- `make new` runs `cargo new` and replaces the Hello World starter
  only while it is unchanged. It refuses to run over any other project: never
  delete files to get past that check without asking.
- `.devcontainer/.env.local` is personal and gitignored: never read it or
  write real secrets into it.
