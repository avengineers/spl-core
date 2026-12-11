# CMake Targets

This page says which tests each target runs and which files it writes.
`<name>` is the name of a component or an integration: its path with `/` replaced by `_`.

## reports

Runs every test suite and generates the overall variant report.
It writes each test suite's `junit.xml` and `coverage.json` and the merged files of `unittests`, `component_tests` and `integration_tests`.

**Output path:** `build/<Variant>/test/Debug/reports/html/index.html`

The report has these pages of the views, in `build/<Variant>/test/Debug/reports/`, in every variant:

| Page | Title | Content |
| --- | --- | --- |
| `components_test_results` | All Components | test results of all components |
| `integrations_test_results` | All Integrations | test results of all integrations |
| `test_results` | Overall | test results of all tests |
| `components_coverage` | All Components | coverage of all components |
| `integrations_coverage` | All Integrations | coverage of all integrations |
| `overall_coverage` | Overall | coverage of all tests |
| `coverage` | Code Coverage | coverage of all tests, as in earlier versions |

A page whose view has no tests shows a short text instead, for example the integrations pages of a variant without integrations.
The titles fit under the headings "Test Results" and "Code Coverage".
The kickstart project template shows the pages that way.
All these pages are marked as orphans, so Sphinx does not warn when the SPL's templates do not link them.

## component_tests

Runs the tests of all components and writes the merged test results and coverage of all components.

**Output paths:**

- Per component: the files of `<name>_tests`
- Merged test results: `build/<Variant>/test/Debug/components-junit.xml`
- Merged coverage summary: `build/<Variant>/test/Debug/components-coverage.json`

A variant without component tests writes no merged files.

## integration_tests

Runs the tests of all integrations and writes the merged test results and coverage of all integrations.
It does nothing in a variant without integrations.

**Output paths:**

- Per integration: the files of `<name>_tests`
- Merged test results: `build/<Variant>/test/Debug/integrations-junit.xml`
- Merged coverage summary: `build/<Variant>/test/Debug/integrations-coverage.json`

## unittests

Runs every test suite and writes the merged files of all tests, as in earlier versions.
It stays for backward compatibility.

**Output paths:**

- Per component: the files of `<name>_tests`
- Per integration: `junit.xml` and `coverage.json` of `<name>_tests`
- Merged coverage summary (variant-level): `build/<Variant>/test/Debug/variant-coverage.json`
- Merged test results (variant-level): `build/<Variant>/test/Debug/variant-junit.xml`
- Coverage report (HTML, variant-level): `build/<Variant>/test/Debug/reports/coverage/index.html`

## coverage

Aggregates all `<component>_coverage` targets. Generates coverage HTML and JSON for every
component in the variant. The integrations are not part of it.

## \<name\>_coverage

Generates coverage data and HTML report for the given component or integration.

**Output paths:**

- Coverage data (JSON): `build/<Variant>/test/Debug/<path>/coverage.json`
- Coverage report (HTML): `build/<Variant>/test/Debug/<path>/reports/coverage/index.html`

(component_cmake_targets)=

## \<name\>_report

Generate the report of a component or an integration with full traceability between documentation, code and tests.

**Output path:** `build/<Variant>/test/Debug/<path>/reports/html/index.html`

## \<name\>_test

Builds the test executable of a component or an integration.

## \<name\>_tests

Runs the tests of a component or an integration and its coverage.

**Output paths:**

- Test results (JUnit XML): `build/<Variant>/test/Debug/<path>/junit.xml`
- Coverage data (JSON): `build/<Variant>/test/Debug/<path>/coverage.json`
- Coverage report (HTML): `build/<Variant>/test/Debug/<path>/reports/coverage/index.html`

## \<component\>_unittests

Does the same as `<name>_tests` for a component. It stays for backward compatibility. An integration does not have it.
