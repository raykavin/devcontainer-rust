---
description: Add a configuration setting end to end - runtime value, validation, wiring, tests and docs - following the repository's configuration rules.
argument-hint: "<NAME or key> <type> <purpose, default and whether it is required>"
disable-model-invocation: true
---

# Add a configuration setting

Setting: $ARGUMENTS

1. **Design.** Decide the environment variable name, the field name, the type,
   the default and whether it is required. Ask if required-ness or the default is
   unclear. Secrets are configuration too: never a hard-coded default.
2. **Read it** where the project loads its settings, once, at startup. If there
   is no such place yet, create a `Config` struct with a constructor that takes
   the lookup function, so tests do not touch the process environment. Convert
   the type there and return an error that names the variable. Never use `env!`
   (`.claude/rules/rust.md`, "Configuration").
3. **Development** values go in `.devcontainer/.env.local`: tell the user which
   key to add, and add a placeholder to `.devcontainer/.env.example`. Never read
   the real file. Secrets use a type whose `Debug` hides the value.
4. **Use** the value through a function argument or struct field passed from
   `main`; don't read the environment elsewhere.
5. **Tests** for the conversion, the default and the error message.
6. Run `/validate` and update `README.md` if it documents configuration.
