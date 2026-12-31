---
paths:
  - "frontend/**"
  - "templates/**"
  - "static/**"
  - "crates/*/templates/**"
  - "crates/*/static/**"
  - "src/{http,api,web,routes,handlers}/**"
  - "crates/*/src/{http,api,web,routes,handlers}/**"
---

# Web layer rules

Only for projects with an HTTP API or a web interface. The template installs no
framework. Patterns: `.claude/docs/web-patterns.md`.

## Boundaries

- Handlers translate: they extract and validate input, call one domain
  function and map the result. Rules and queries live in the domain.
- The domain never depends on the web framework or on its status codes.
- Request and response types are separate from domain and storage types.
- Map each error variant to a response explicitly. Unknown errors return 500
  with a generic body and are logged with their cause.

## HTTP API

- Follow the route naming, response shape and pagination already in use. New
  projects: plural kebab-case resources, a versioned prefix (`/api/v1`),
  `PATCH` for partial updates.
- Bound every list endpoint, the request body size and the handling time.
- Handlers may be dropped when the client disconnects: use a transaction or a
  tracked task for work that must finish (`.claude/rules/concurrency.md`).
- Listen on `0.0.0.0`: inside a container `127.0.0.1` is not reachable.

## Interface (Vega)

- The interface lives in `frontend/` (a WebAssembly crate or a JavaScript
  application), or in `templates/` and `static/` when the server renders HTML.
- It uses the agreed API or template context and repeats no business rule. A
  Rust frontend may share request and response types through a small crate
  without server dependencies.
- Show loading, empty and error states. Keep user-facing text in the project's
  translation mechanism when it has one.
- Semantic HTML, labels, visible focus and keyboard operation are required.
- Keep automatic escaping on; never mark input as safe HTML.

## Authentication and authorization

- Authentication in middleware or an extractor, so a handler cannot compile or
  run without the identity. Authorization per operation, in the domain call.
- Security details: `.claude/rules/security.md`.

## Requires approval

Removing or renaming response fields, changing the response shape, verb or
pagination of an existing endpoint, or removing a required permission.
