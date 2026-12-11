# 0007 — Components are defined on first use

- Status: accepted
- Date: 2026-12-11
- Deciders: SPL Core maintainers, Product Owner

## Context

An integration puts several components together in one test. It names them by path, as
`spl_add_component` and `spl_add_required_interface` do. Before, an integration was a component
that listed the source files of other components by path. That hard-coded the layout of other
components, needed a guard in the variant, and kept include folders in step by hand.

Naming components raises three problems:

- A named component may be defined later in `parts.cmake`, or not at all by the variant.
- A component's `CMakeLists.txt` must be entered only once, because entering it defines the component.
- The order of the lines in `parts.cmake` must not matter.

## Decision

**A component is defined on first use, and only once. The variant's `spl_add_component` and the
integration's `spl_add_source_component` and `spl_add_mockup_component` all follow this rule.**

- If the component is not defined yet, the macro enters its folder and defines it.
  If it is defined, the macro uses its record.
- Every component records itself: its target name and its compiled sources (no header files).
  An integration reads the include folders and compile definitions from the component's target.
  For a component added with a target executable, the record is per component and executable.
- All components are treated the same. A component that only an integration names is a full
  component in the test build kit: it has its own unit tests and appears in the component views
  of the variant report. In the prod build kit, integrations add nothing, so it is not part of the product.
- A component first defined inside an integration gets the variant's lists as they were at the
  `spl_add_integration` line, not the integration's own lists.
- Each integration compiles its sources itself. The component targets and every integration compile
  the same sources separately, so a compile option of an integration, such as a forced include,
  applies only to that integration.

An integration is declared in two places: the variant registers it with `spl_add_integration`, and
its own `CMakeLists.txt` ends with `spl_create_integration`.

## Alternatives considered

- **A flag on `spl_create_component`.** The component keeps listing file paths of other components,
  and the variant keeps its guard. Rejected: it keeps the problems this decision removes.
- **Resolve the names at the end of configure.** Needs a second pass over all components.
  Rejected: the rule above needs no extra step and no order.
- **`spl_add_subcomponent`.** Rejected: in yanga subcomponents are added to the variant, the opposite
  of what happens here.

## Consequences

- Positive: an integration names components, not files. It may name a component that the variant
  does not select. The order of `spl_add_component`, `spl_add_source_component` and `spl_add_mockup_component` lines does not matter for the tests and their results. `spl_add_named_component` is not covered.
- Negative / trade-offs:
  - A source compiled with different options in several integrations is counted per integration.
    The overall coverage merges them by file and line.
  - A component first defined in an integration sees the variant's lists as they were at the
    `spl_add_integration` line. Put `spl_add_integration` after the lists that such a component needs.
  - A source of a component that an integration names has an entry in `compile_commands.json` from each
    target that compiles it, and the entry of an integration or of its `<name>_mockup` can come first.
    clanguru reads only the first entry, so the source docs of such a component can be read with the
    integration's options.
- Follow-ups: a shared test component (`spl_add_test_component`) waits until an SPL needs shared test code.
  The integration's compile of component sources could be left out of `compile_commands.json`: for
  `<name>_mockup` with `EXPORT_COMPILE_COMMANDS OFF`, for the source components only with a target of
  their own, because the integration's own sources need their entries for their source docs.
