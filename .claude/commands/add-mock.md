---
description: Write a hand-written test double for a trait, passed explicitly to the code under test.
argument-hint: "<Trait> [test path]"
disable-model-invocation: true
---

# Add a test double

Trait: $ARGUMENTS

1. Find the trait. If the name is ambiguous, list the candidates and ask. If the
   boundary has no trait yet, propose one with only the methods its callers use;
   for a single function, a closure parameter is simpler than a trait.
2. Check how the caller receives its implementation. Prefer a generic parameter
   or `&dyn Trait` argument. If it is hard-coded, report that and propose the
   change instead of adding `cfg(test)` branches to production code.
3. Placement: inside the test module when one file uses it; in
   `tests/common/mod.rs` when several integration tests do. Reuse an existing
   double of the same trait.
4. Shape: record what happened and let the test choose the answer:

   ```rust
   #[derive(Default)]
   struct MailerStub {
       delivered: RefCell<Vec<Message>>,
       fail: bool,
   }

   impl Mailer for MailerStub {
       fn deliver(&self, message: &Message) -> Result<(), MailError> {
           if self.fail {
               return Err(MailError::Unavailable);
           }
           self.delivered.borrow_mut().push(message.clone());
           Ok(())
       }
   }
   ```

   Use `Mutex` instead of `RefCell` when the trait requires `Sync`.
5. Don't add `mockall` or another crate unless the project already uses it
   (`.claude/rules/testing.md`).
6. Run `cargo clippy --all-targets -- -D warnings` and the affected tests, and
   report the file created.
