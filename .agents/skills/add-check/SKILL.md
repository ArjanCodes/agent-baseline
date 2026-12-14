---
name: add-check
description: Turn a rule into a check that fails the build - a type, a linter rule, a custom lint rule, or a scan test over the source. Use when a rule could be enforced by a machine, when an agent repeats a mistake, when a line in a skill, AGENTS.md or a doc states something a check could decide, or when asked to add a lint rule.
---

# Add a check

A check replaces prose ("Checks over prose" in the `guidelines` skill).
Once it lands, delete the line in the skill, `AGENTS.md` or doc that
stated the rule, in the same PR.

## Pick the form

Take the first form that can decide the rule:

1. **A type**, when the compiler can make the wrong state impossible to
   write. Prove it with a type test (the `write-tests` skill).
2. **A rule that ships with the linter.** Turn it on in its config.
3. **A custom lint rule**, when the rule is a pattern in one file: a call
   without an option, an import from a forbidden place, an expression in
   the wrong layer.
4. **A scan test**, when the rule spans files or needs a table: each
   handler behind its guard, which module may import which.
5. **A behaviour test** (the `write-tests` skill), when only running the
   code shows the rule holds.

Prose stays only for judgment no form above can make.

## A custom lint rule

- One rule per file, named for what it forbids (`no-unbounded-query`).
- Its message says what to do instead. When the rule allows deliberate
  exceptions, the message names the suppression to use, with a reason.
- Prove it with a fixture it must flag, with the count of findings, and a
  fixture of the right way it must pass, with the near misses you thought
  of.
- Make the lint step fail on warnings, so a rule that matches existing
  code fails the build at once.

## A scan test

- List the files with `git ls-files`, or walk one folder, and read them as
  text. Skip mocks and tests unless the rule is about them.
- The failure lists each offending `file:line` and what to do instead.
- Test the matcher itself on small strings too, so a broken pattern can't
  pass the whole repo by matching nothing.
- Keep regular expressions free of overlapping alternatives, which can
  backtrack for a long time on long input.

## Existing violations

- Fix the ones whose fix is trivial and changes no behaviour.
- Put the rest on an allowlist in the check, or behind a suppression with
  the reason, and file one issue that lists them. Never change money,
  auth or other "Always for review" behaviour (the `unattended-work`
  skill) in the PR that adds the check.

## Done

- The check fails on the bad fixture and passes on the good one.
- The project's checks pass ("Checks" in the `project` skill).
- The prose the check replaces is gone.
