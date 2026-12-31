---
paths:
  - "src/**"
  - "crates/*/src/**"
  - "config/**"
  - "templates/**"
  - "deny.toml"
---

# Security rules

No real secret value may appear in any file, log, example or response of
this repository, only the mechanism that provides it.

## Authentication and authorization

- Use an established crate or an identity provider. Never write token
  verification, password hashing or cryptography by hand.
- Authorize each operation on the resource it touches, including tenant
  isolation. A route guard alone does not protect background jobs, message
  consumers or other callers of the domain.
- Verify signature, algorithm, expiration, issuer and audience of tokens.

## Untrusted input

- Memory safety does not validate input. Limit the size of bodies, collections
  and recursion before allocating, and use `#[serde(deny_unknown_fields)]`
  where an unexpected field is an error.
- Input never causes a panic: no `unwrap`, `[]` indexing, slicing of strings or
  unchecked arithmetic on it. A panic in a request is a denial of service.
- Convert numbers with `try_from`, not `as`, which truncates silently.
- Run programs with `Command::new` and `args`, never `sh -c` with interpolation.
  Pass `--` before values that could look like options.
- Canonicalize file paths and check that they stay inside the allowed directory.
  `Path::join` with an absolute path discards the base.
- SQL uses bound values only (`.claude/rules/database.md`).
- Outbound requests to addresses supplied by users need an allowlist (SSRF),
  including redirects.

## Unsafe code and dependencies

- `unsafe` follows `.claude/rules/rust.md`. FFI validates pointers and lengths at
  the border and never lets a panic cross it.
- Build scripts and procedural macros run arbitrary code at compile time. Review
  new dependencies with that in mind.

## Sessions, CSRF, origins

- Session cookies are signed or encrypted, `HttpOnly`, `SameSite` and `Secure`
  outside local HTTP. A state-changing route that uses the session cookie needs
  CSRF protection; report a gap and treat the fix as a change needing approval.
- List allowed CORS origins explicitly; never `*` with credentials.

## Secrets and configuration

- Real values only in deploy-time environment variables,
  `.devcontainer/.env.local` or a gitignored `config/*.secret.*`. `env!` and
  `include_str!` put the value in the binary.
- Keep secrets in a type whose `Debug` hides them (`secrecy`, or a newtype), and
  compare them in constant time.
- Never commit a real value, not even temporarily or on a feature branch.
- If you see something that looks like a real credential, don't reproduce
  it anywhere; report only its location.

## Sensitive data and abuse

- Redact national IDs, emails, phone numbers and banking data before logging.
  `#[derive(Debug)]` prints every field: implement it by hand for types that hold
  them.
- Webhooks: verify the signature over the raw body, in constant time.
- Recommend rate limiting for public login and webhook endpoints.

## Checks

`make security` runs `cargo deny check`: advisories, licenses, duplicate and
wildcard versions, and sources. Accept a finding in `deny.toml` only with a
written reason.
