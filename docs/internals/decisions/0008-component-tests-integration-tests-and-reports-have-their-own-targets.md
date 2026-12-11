# 0008 — Component tests, integration tests and reports have their own targets

- Status: accepted
- Date: 2026-12-17
- Deciders: SPL Core maintainers, Product Owner

## Context

A variant can have integrations next to its components (ADR 0007). Before integrations, the test
build kit had one target for the tests of a variant, `unittests`, and one per component,
`<component>_unittests`. `unittests` ran every test suite and wrote the overall files of the
variant: `variant-junit.xml`, `variant-coverage.json` and `reports/coverage/index.html`.
Pipelines and `BaseVariantTestRunner` build `unittests` and read these files.

The test suites of integrations are not unit tests. The variant report shows the results of all
components, of all integrations and of all tests, for test results and for coverage.

## Decision

**`component_tests` runs the component tests, `integration_tests` runs the integration tests,
and `reports` runs all tests and builds the variant report. `unittests` stays as it is.**

- Each component and each integration has `<name>_test` (builds the test executable),
  `<name>_tests` (runs the tests and their coverage) and `<name>_report`.
- `component_tests` writes the merged files of all components, `integration_tests` those of all
  integrations, and `reports` writes the merged files of all views and the overall files.
- `unittests` and `<component>_unittests` keep what they did before, for backward compatibility.
  An integration has no `<name>_unittests`.
- `reports` writes the pages of all three views in every variant. A view without tests keeps its
  pages, with a short text.
- `SplBuild` lists the same artifacts per test suite for `component_tests` and `integration_tests`
  as for `unittests`.

What each target writes is in the targets reference (`docs/reference/targets.md`).

## Alternatives considered

- `unittests` runs only the component tests. Rejected: existing pipelines build `unittests` and
  read the overall files, which then would not be written in a variant with integrations.
- Targets `component_reports` and `integration_reports`. Rejected: there is no use case for them.
- Select tests by markers, with more targets for other selections. Rejected for now: the views
  of the report need no selection, and how markers would be passed to the tests is not decided.

## Consequences

- Positive: the name of each new target says which tests it runs, each view of the report has
  the target that writes its files, and existing pipelines keep working.
- Negative / trade-offs: two targets do the same for a component (`<component>_tests` and
  `<component>_unittests`), and `unittests` runs the integration tests although its name says
  unit tests. A build wrapper of the SPL that guesses the build kit from the target name must
  know `component_tests`, `integration_tests` and `<name>_tests` (ADR 0002).
- Follow-ups: none.
