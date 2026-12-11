(start_new_integration)=

# How to Start Working on an {ref}`Integration <glossary_integration>`

An integration tests several components together.
What it compiles, links and mocks is described in {ref}`spl_create_integration <spl_create_integration>`.

```{attention}
As a precondition to this guide, you should have the components you want to put together.
If you haven't done this yet, please refer to the guide on how to {ref}`start working on a component <start_new_component>`.
```

## Integration directory structure

An integration has its own directory with a `CMakeLists.txt`, its test sources and, for reports, a `doc/index.md`:

```
<project root>
└── test
    └── integration_ab
        ├── doc
        │   └── index.md
        ├── forced
        │   └── forced.h
        ├── mockup
        │   └── clock.c
        ├── test
        │   └── test_integration_ab.cc
        └── CMakeLists.txt
```

The name of the integration is its path with `/` replaced by `_`, here `test_integration_ab`.

Put all integrations of your project in one folder at the project root, here `test`.
The variant report has one page per integration, named `<name>_index`.
With one folder, all these names start with `test_`, so one toctree glob such as
`/build/**/reports/test_*_index` selects all of them.
In a variant without integrations the glob selects nothing: the chapter stays empty, and Sphinx prints
the warning `toctree glob pattern ... didn't match any documents`. A build that turns warnings into errors stops there.
A glob for the component pages must not select the integrations: with all components in `src`, use
`/build/**/reports/src_*_index`, not `*_index`.

## Describe the integration - `CMakeLists.txt`

Name what the integration puts together, then create it.
Call the component macros before `spl_create_integration`:

```cmake
spl_add_test_source(test/test_integration_ab.cc)
spl_add_mockup_source(mockup/clock.c)
spl_add_source_component(src/comp_a)
spl_add_source_component(src/comp_b)
spl_add_mockup_component(src/comp_m)
spl_create_integration(LONG_NAME "Integration of A and B")
target_compile_options(test_integration_ab PRIVATE -include ${CMAKE_CURRENT_LIST_DIR}/forced/forced.h)
```

- {ref}`spl_add_test_source <spl_add_test_source>`: the test sources. An integration needs at least one.
- {ref}`spl_add_source_component <spl_add_source_component>`: a component under test.
  The integration compiles its sources again and counts them in its coverage.
- {ref}`spl_add_mockup_component <spl_add_mockup_component>`: a component that the components under test need in order to run.
  The integration compiles its sources again, with the test options and without coverage, and links them. They are not mocked.
- {ref}`spl_add_mockup_source <spl_add_mockup_source>`: a file that belongs to no component and is linked the same way.
- {ref}`spl_create_integration <spl_create_integration>`: creates the integration.
- `target_compile_options`: compile options that apply only to this integration. Set them on the
  object library, which has the name of the integration, after `spl_create_integration`.
  The mockup code and the options that carry over from a component are described in {ref}`spl_create_integration <spl_create_integration>`.
  Do not use directory-wide commands such as `add_compile_options`, `add_compile_definitions` or `include_directories`.
  A component first defined inside an integration is entered from the integration's folder and inherits its directory properties.

The integration compiles the sources of its source components, and `<name>_mockup` those of its mockup
components. `compile_commands.json` has an entry from each target that compiles a source: from every
integration that names its component, and from the component itself if it has unit tests (a component
without unit tests compiles nothing in the test build kit). clanguru reads only the first entry of a file,
and the entry of an integration can come first, also when the component compiles the source itself. So the
source docs of a component that an integration names can be read with the options of that integration or of its
`<name>_mockup`, and show what they change, for example a doc comment inside an `#ifdef` that a forced
include of the integration defines.

The component does not have to be in your variant. If nothing has defined it yet,
the integration defines it, with its own unit tests.
See {doc}`ADR 0007 <../internals/decisions/0007-components-are-defined-on-first-use>`.

## Register the integration in the variant - `parts.cmake`

Add one line to the `parts.cmake` of every variant that should build the integration:

```cmake
spl_add_integration(test/integration_ab)
```

Only the test build kit builds integrations. The prod build kit ignores this line.

- Put this line after any `spl_add_named_component` line, because `spl_add_named_component` does not define components on first use.
- Put this line after the `spl_add_include` lines. A component that is first defined by the integration sees the lists as they are at this line.
- Put the integration folder outside every component folder. The coverage and the gcda cleanup of a component scan its whole binary folder, so an integration inside it would mix into the results of that component.

## Run the integration

Build the integration's targets, named like the integration:

```
build.ps1 -build -variants <variant> -target test_integration_ab_tests
build.ps1 -build -variants <variant> -target test_integration_ab_report
```

To run all integration tests of a variant, build the `integration_tests` target.
Which tests each target runs and which files it writes is in the {doc}`targets <../reference/targets>`.
If your SPL keeps its own `build.ps1`, copy the `_tests` check of `Get-BuildKit` from the kickstart `build.ps1`, or pass `-buildKit test`. Otherwise `Get-BuildKit` guesses the prod kit and the build stops with a missing target.

## Add the integration pages to your own Sphinx templates

The kickstart template already has the integration pages. If your SPL has its own Sphinx files
(`index.md`, `doc/components/index.md`, `conf.py`), add the same to them. Copy from
`src/spl_core/kickstart/templates/project/`:

- `doc/integrations/index.md`: the page that lists the integrations. It shows a short text in a variant
  without integrations.
- `index.md`: the toctree line for `doc/integrations/index`, and the toctrees "Test Results" and
  "Code Coverage" with the pages of the views. Every variant has them; the targets reference lists their names.
- `conf.py`: remove the exclude of `**/test_results.rst`, if it has one. It hides the page `test_results`.
