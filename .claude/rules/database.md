---
paths:
  - "migrations/**"
  - "crates/*/migrations/**"
  - ".sqlx/**"
  - "**/schema.rs"
  - "src/{db,storage,repository}/**"
  - "crates/*/src/{db,storage,repository}/**"
---

# Persistence rules

Only for projects with a database. The template installs no driver; `sqlx` and
`diesel` are the usual choices. Read it before writing a query in any module.
Patterns: `.claude/docs/database-patterns.md`.

## Boundaries

- Queries belong to the module that owns the table. Other modules use its
  public functions, not its rows or the connection pool.
- Row types stay in the storage module and convert to domain types with
  `TryFrom`, because stored data can be invalid too.
- Server-side fields (owner, role, status) are set explicitly, never copied from
  a request type.
- Back uniqueness and references with database constraints and map their
  violation to a domain error; a check in code alone races.

## Migrations

- Never edit a migration that has already been applied; create a new one.
- Dropping or renaming columns or tables, or changing types on tables that may
  hold real data, requires explicit human approval.
- A new version runs next to the old one during a deploy: add first, remove in a
  later release.
- Large tables: create indexes concurrently, and add constraints in steps.
- Decide who runs migrations (a separate command or startup) and document it.

## Queries and transactions

- Bind values; never build SQL with `format!` from input. For dynamic
  identifiers match against a fixed list.
- Prefer queries checked at compile time. With `sqlx` macros, commit the `.sqlx/`
  directory, because the image build has no database.
- Multi-step writes run in one transaction. No external calls inside it. A
  dropped transaction rolls back, so commit explicitly and handle its error.
- Never query inside a loop; load related rows in one query.
- Bound every list. Prefer keyset pagination for large or growing tables.
- Idempotent inserts use a unique index with `ON CONFLICT`.
- Limit the pool size and set an acquire timeout.
