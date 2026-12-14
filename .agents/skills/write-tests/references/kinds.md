# How to write each kind

## For every kind

- **Outcomes, not calls.** Assert what the user or the next system sees:
  rows in the database, requests an outside service received, the page.
  Never which functions were called.
- **Seams only at the edge.** Mock or fake only what the project does not
  own: an outside service, the clock, the network. Never the code under
  test.
- **No outside services.** Tests never reach a real outside service. A
  new integration gets a fake before it gets a test.
- **Unique data over cleanup.** When tests share a database, each one
  seeds rows with its own unique names and asserts only on what it
  created.
- **A rule gets a name.** The test of an invariant is named
  `invariant: <the rule>`, so a reader finds each rule's proof by name.

## Integration

Run the real code: handlers, actions, database code and webhook routes,
against a real or in-memory database and fakes of the outside services.
Nothing in the project's own code is mocked. A unit test that mocks the
database or a service goes once an integration test guards the same
behaviour.

## End to end

Drive the real build the way a person does. Do not mock the clock:
backdate a row in the database instead. Wait for the page to be ready
rather than retrying an action, because a retry repeats its side
effects. Put shared selectors and waits in one helper file, and add to it
rather than repeating them in each test.

## Property

- A generator makes the inputs; the test states what holds for all of
  them. Keep each suite offline and fast: about 100 to 300 runs per
  property.
- Generate only inputs the code can really get. A failure outside that
  domain is a named, expected failure, not a filter that hides it.
- A property that finds a real bug is not fixed in the test commit. Mark
  it as an expected failure with the counterexample in its name, and open
  an issue. The runner then flags the test when someone fixes the bug.
- To replay a failure, pin the seed (and path) the report gives, and drop
  it once the bug is fixed.

## Model

Run random sequences of commands against the real code and, after each
step, compare the state with a plain model of the rules, written from the
spec, not imported from the code. Give each family of rules its own
property, so a failure names the rule. A race that a random sequence hits
only by chance runs as a fixed sequence instead.

## Golden

- A golden is a committed file with an output that is a contract. The
  test renders the output, makes ids and times stable, and compares it
  with the file. Never snapshot a component tree or page markup, and
  never put real data in a golden.
- Make unstable values stable in one helper: ids become placeholders
  numbered by first appearance, times become `<time>`. Fix any other
  changing value in the test, not by loosening the comparison.
- CI never writes a golden: there, a missing or changed golden fails.
- To change one on purpose: change the code, run the test and read the
  diff; when every line is intended, update the golden and commit it with
  the change. The diff of the golden is the review of the new contract.

## Differential

The same scenario runs against the fake and against the real service in
a sandbox, and both are compared with one recorded results file. The
fake half runs with the normal tests; the real half runs on a schedule,
because it needs a key. When the fake half fails, fix the fake, not the
file. Change the file only from a recorded run against the real service.

## Type

Assert what a type accepts and what it refuses, both sides: the right
value fits and the wrong one does not. Write one with each branded type
or overload.

## Unit

Next to the code, for a small pure function. Expected values are
literals, never computed with the code's own logic.
