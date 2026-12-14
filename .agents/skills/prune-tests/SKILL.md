---
name: prune-tests
description: Prune tests that guard no behaviour - tests of the past, of nothing, or of the implementation - and the code that exists only for them. Use when asked to prune or clean up tests, in a housekeeping full pass, or when a test breaks though no behaviour changed.
---

# Prune tests

Keep a test only if it depends on the intended behaviour: it changes only
when that behaviour changes, and fails only when it regresses. When
another test already guards the same behaviour, prune the copy.

## What to prune

A test that depends on:

- **The past:** it asserts that removed code stays gone, such as a
  removed feature or a module absent from its old path. Bringing the code
  back would be a decision, not a regression.
- **Nothing:** no change to the code can make it fail. It tests the
  browser or the framework (a button renders, a click fires), mocks the
  unit under test and asserts what the mock returns, or asserts what the
  type system already guarantees.
- **The implementation:** it changes whenever the code does, even when
  the behaviour didn't. Its expected value comes from the same logic as
  the code, or it asserts private state, internal call order or which
  helper ran.

## How

- Delete each test that guards no behaviour. Where one also covers
  behaviour something relies on, rewrite it against that behaviour.
- Delete production code that existed only for the tests you removed.
- In a housekeeping full pass, change nothing: list what to prune in one
  issue.

## Done

- Each test left would fail on a regression, and only on one.
- No test asserts code that no longer exists, and no two guard the same
  behaviour.
- No production code exists only for tests.

```diff
 test("applies the discount", () => {
-  const price = 100;
-  expect(applyDiscount(price, 0.2)).toBe(price - price * 0.2);
+  expect(applyDiscount(100, 0.2)).toBe(80);
 });
 test("adds an item to the cart", () => {
   cart.add(book);
-  expect(cart._items.length).toBe(1);
+  expect(cart.total()).toBe(book.price);
 });
-test("legacy exporter is gone", () => {
-  expect(existsSync("src/export/legacy.ts")).toBe(false);
-});
```
