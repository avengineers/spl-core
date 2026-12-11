# Architecture Decision Records (ADRs)

An Architecture Decision Record captures a single significant decision: its
context, the decision itself, the alternatives considered, and the consequences.

Conventions:

* One decision per file, named `NNNN-kebab-title.md` (zero-padded, sequential).
* Numbers are never reused. Superseded ADRs are kept and marked
  `Status: superseded by NNNN`.
* Use the [template](template.md) for new records.

```{toctree}
:maxdepth: 1

template
0001-report-navigation-is-jinja-driven
0002-build-wrapper-lives-in-the-spl
0003-release-job-uses-the-bot-identity-only-for-real-releases
0004-pytest-runs-get-a-configured-console-logger
0005-configure-writes-the-selected-variant-for-ubcode
0006-collect-pr-changes-always-runs-and-reports-renames
0007-components-are-defined-on-first-use
0008-component-tests-integration-tests-and-reports-have-their-own-targets
```
