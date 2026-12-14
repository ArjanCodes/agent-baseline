---
name: write-tests
description: Choose the right kind of test for a behaviour - integration, end to end, property, model, golden, differential, type or unit - and prove it fails when that behaviour breaks. Use when adding or changing a test, when proving a fix or a feature, or when asked how to test something.
---

# Write tests

A test guards one behaviour someone relies on. It fails when that
behaviour breaks, and only then. This skill picks the kind;
`references/kinds.md` says how to write each one, and "Tests" in the
`project` skill says where each kind lives and how to run it.

## Pick the kind

| The behaviour | Kind |
| --- | --- |
| Crosses a database, an outside service, a webhook or a permission check | Integration |
| A flow a person goes through in the browser or the app | End to end |
| Pure logic with many inputs: money, parsing, sorting | Property |
| A lifecycle with rules over sequences of actions | Model |
| An output other people or systems depend on: a public API, an email, a request to a service, a generated document | Golden |
| How a real outside service behaves, which its fake must copy | Differential |
| A value the compiler must refuse | Type |
| A small pure function with a few cases | Unit |

When two kinds fit, take the one higher in the table. A rule a machine can
check on the source, without running it, is a check instead (the
`add-check` skill).

## Prove it

- Run the test without the change and see it fail for the reason you
  expect, then with the change and see it pass. That failure is the
  proof the PR shows.
- A test that guards no behaviour goes (the `prune-tests` skill).
