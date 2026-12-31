---
name: implement-feature
description: Workflow for implementing or changing a feature in this Rust project, from requirement to validated, documented change (domain, concurrency, persistence, web layer, tests, docs). Use when asked to add or change domain logic, a worker, a command, an endpoint, a page, a schema or an external integration.
argument-hint: "[feature or change description]"
---

# Implement a feature

Feature: $ARGUMENTS

Work through the steps in order. Architecture and layer rules are in
`AGENTS.md`; read the rule file of each area before editing it.

In the main session, use `/orchestrate` when the user requests agent
coordination or the feature has useful independent scopes. Keep these
feature steps as the acceptance checklist for every delegated part. A
worker follows only its assigned steps and never invokes orchestration;
the main session owns integration, independent review and final validation.
Keep small or tightly coupled changes direct.

## 1. Understand the expected behavior

- Re-read the requirement. If an ambiguity would change the implementation
  (HTTP verb, response shape, need for a transaction, permission name), ask
  before writing code.
- Decide where the change belongs: a pure module (rule), the public API of
  a domain module or crate (operation), a task or thread (concurrent work), the
  web layer or CLI (contract with users) or an integration module.

For complex or cross-module changes, use plan mode or ECC planning when
available and useful, not both by default. For simple changes, proceed
directly. Apply only layers relevant to the actual project; do not add
web, persistence or async scaffolding to a library, CLI or worker unless
required.

## 2. Identify affected contracts

- Existing route (request/response shape, status code, verb)? A break needs
  approval (`AGENTS.md`, "Ask for explicit approval before").
- Public items, serialized formats, features or CLI arguments used by other
  crates or programs? Keep them compatible. A new enum variant or field can
  break callers too.
- Database schema? Follow `.claude/rules/database.md`.
- Contract consumed by another service (webhook payload, integration
  format)? Treat it as cross-service and be explicit about compatibility.

## 3. Find existing examples and building blocks

- Search the repository for a similar implementation first.
- Check the standard library and the crates in `Cargo.toml` before
  creating any helper (`.claude/docs/libraries.md`).
- Apply Ponytail guidance when enabled. Introduce traits, generics,
  macros and tasks only for concrete needs.

## 4. Domain

- Model the data first: enums and newtypes that rule out invalid states.
- Rules go in pure functions that return values or a typed error.
- Expose the operation; keep everything else private.

## 5. Concurrency

- Decide whether threads or async are needed at all
  (`.claude/rules/concurrency.md`).
- If so, define who owns each task, how it is cancelled, what happens when it
  fails or its queue is full, and what is lost in a restart.

## 6. Security and persistence

- New entry point (route, command, job, message from outside):
  authentication, an operation-specific authorization and input validation.
  Rules: `.claude/rules/security.md`.
- Never log sensitive data unredacted.
- Schema changes through a new migration; multi-step writes in a transaction.

## 7. Implement the smallest coherent change

Typical order, using only the steps the feature needs:

1. Types and pure functions, with their tests.
2. Migration and queries.
3. Domain operations.
4. Tasks, their channels and shutdown.
5. Integrations behind a trait when tests need a substitute.
6. Web layer or CLI: route, handler, response types, pages.
7. Settings in the configuration struct, wired in `main`.

With a web interface, steps 1 to 5 and the handlers belong to Sirius and the
interface part of step 6 to Vega; agree on routes and types first.

Don't refactor unrelated code; list improvement opportunities in the report.

## 8. Tests

Follow `.claude/rules/testing.md`: domain function → happy path and error
variants; task → API, cancellation and failure; endpoint → unauthorized, success,
invalid, missing; interface → main and rejected actions.

## 9. Validate and document

- Select native reviewers using the risk criteria in `CLAUDE.md`.
  Delegate `code-reviewer` for substantial implementation and
  `security-auditor` for security-sensitive changes, even small ones.
  Run independent reviews in parallel when useful. Use Ponytail or ECC
  only for concrete gaps. Consolidate findings and fix in-scope issues
  subject to approval gates before final validation.
- Run `/validate`. Repeat affected checks if further edits invalidate their
  results.
- Update `README.md` sections (architecture, configuration, API), `///` docs and the
  agent instructions if the change alters what they describe.

## 10. Report

State what changed (files, tasks, routes, schema), why, the decisions you made (ownership of tasks,
transaction boundaries, contracts) and why, remaining risks, and
the validation commands with their results, including skipped or failed
steps. Confirm that any approval-gated operation was approved before it ran.
