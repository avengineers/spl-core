# 📚 Internals

```{toctree}
:maxdepth: 1
:caption: Internals

architecture/report_generation
release_integration
decisions/index
```

## SPL Project Structure

```{mermaid}
classDiagram
    class SPL {
       +variants: Variant[]
       +components: Component[]
    }
    class Variant {
       +name: string
       +configuration: Configuration
    }
    class Component {
       +name: string
       +sources: Source[]
       +test_sources: TestSource[]
       +prod_sources: ProductiveSource[]
    }
    class Source {
       +path: string
    }
    SPL "1" o-- "1..*" Variant
    SPL "1" o-- "1..*" Component
    Variant --> Component: configures
    Component "1" *-- "1..*" TestSource
    Component "1" *-- "1..*" ProductiveSource
    TestSource <|-- Source
    ProductiveSource <|-- Source
```

## Supported Build Targets

SPL Core reuses the concept of build kits from the VS Code extension *CMake Tools*. Currently, two build kits
are defined and supported:

* *prod*: compilation and linking of an executable for a specific target device.
* *test*: compilation, linking and execution of SW component tests, creation of documentation and reports.

### Build kit *prod*

```{req} Build Kit Prod
:status: done

SPL Core shall provide a build kit called 'prod'.
```

```{req} Build Kit Test
:status: done

SPL Core shall provide a build kit called 'test'.
```

### Build kit *test*

```{req} Support Component and Unit Testing
:status: done

Build kit 'test' shall provide a build target '<component>_unittests', that executes all tests of a SW component
and creates a junit.xml with the results.
```

```{req} Support Testing
:status: done

Build kit 'test' shall provide a build target 'unittests', that executes all tests of all SW components.
```

```{req} Support Testing of All Components
:status: done

Build kit 'test' shall provide a build target 'component_tests', that executes all tests of all SW components of a variant.
```

```{req} Support Integration Testing
:status: done

Build kit 'test' shall provide a build target 'integration_tests', that executes all tests of all integrations of a variant.
```

```{req} Support Creation of Documentation
:status: done

Build kit 'test' shall provide a build target '<component>_docs', that creates documentation of a SW component.
Precondition of this build target is the existence of a doc folder inside the component's folder containing at
least a conf.py.
```

```{req} Support Documentation
:status: done

Build kit 'test' shall provide a build target 'docs', that creates the documentation of all SW components.
```

```{req} Support Creation of a Component Report
:status: done

Build kit 'test' shall provide a build target '<component>_report', that creates a report of a SW component containing
the documentation, test specification and all test results.
Precondition of this build target is the existence of a conf.py and index.md inside the root folder of a component.
```

```{req} Creation of Sphinx Output
:status: open

Call of sphinx-build takes care of the dependencies and makes incremental builds.
SPL Core shall always start the docs target for generating the documentation and let sphinx-build handle the dependencies.
```

```{req} Configurable Sphinx Output
:status: done

The documentation shall be configurable. One should be able to generate the variant specific documentation, i.e.,
only the variant specific components and their features shall be part of the documentation.
```

```{req} Project Documentation
:status: done

The project's index.md file shall be static but changeable and configurable.
```

## Dependencies of Build Targets

The build targets `docs` and `reports` each run one Sphinx build that creates one document of the
variant, with all its components. The build targets `<component>_docs` and `<component>_report`
create one document per component.

The graph shows how the test targets depend on each other and on the merged files.
What each target runs and writes is in the {doc}`targets <../reference/targets>`.
An arrow points from a target or file to what it needs.

```{mermaid}
graph TB
    unittests --> coverage
    component_tests --> coverage
    coverage --> component_coverage["&lt;component&gt;_coverage"]
    component_tests_one["&lt;component&gt;_tests, &lt;component&gt;_unittests"] --> component_coverage
    component_coverage --> component_files["junit.xml, coverage.json (per component)"]
    integration_tests_one["&lt;integration&gt;_tests"] --> integration_coverage["&lt;integration&gt;_coverage"]
    integration_coverage --> integration_files["junit.xml, coverage.json (per integration)"]
    unittests --> overall_files["variant-junit.xml, variant-coverage.json"]
    unittests --> overall_html["reports/coverage/index.html"]
    component_tests --> components_view["components-junit.xml, components-coverage.json"]
    integration_tests --> integration_coverage
    integration_tests --> integrations_view["integrations-junit.xml, integrations-coverage.json"]
    reports --> overall_files
    reports --> components_view
    reports --> integrations_view
    reports --> coverage_overall_report
    coverage_overall_report --> overall_html
    overall_files --> component_files
    overall_files --> integration_files
    overall_html --> component_files
    overall_html --> integration_files
    components_view --> component_files
    integrations_view --> integration_files
```

## Folder Structure for Report Creation

```
<project root>
build/
   <Variant>/
      test/
      src/
         <Component>/
            doc/
            html/
               index.html (<Component>_DetailedDesign)
            test/
            html/
               index.html (<Component>_UnitTestResults-UnitTestSpecification)
            report/
            html/
               index.html (SWE.4-Report for <Component>, contains DD + Test Results + Test Spec)
            junit.xml
src/
   App/
      <Component>/
      doc/
         conf.py
         index.md
      src/
         <Component>.c
      test/
         <Component>_test.cc
         index.md
      conf.py
      index.md
```

## Sphinx Build Configuration

Sphinx build required configuration file(conf.py) and main md(index.md) file are located in same folder.
Because of this:

* we need conf.py and index.md files in the root directory
* the index.md file dynamically includes the target index.md
* the conf.py file needs to read a configuration file (config.json) to be able to find all the relevant files for the current CMake docs target

### conf.py

* conf.py is a static file and we do not know the path of config.json file, we need to get the path to it as an environment variable
* we should check, if environment variable(SPHINX_BUILD_CONFIGURATION_FILE) exists just load the content and store into the html_context(<https://www.sphinx-doc.org/en/master/usage/configuration.html#confval-html_context>)

### index.md

This file just includes the target index.md depending on the `docs` CMake target.

## Component Docs CMake Target

A component docs target `<component>_docs` will be created automatically if there is an index.md file in the component `doc` directory.
Only the files included in the `doc` folder are part of the report. Therefore, there will be no traceability to IDs from `src` or `test`.

Execution steps:

* we need to create config.json
* we need to create an index.md file which includes
  * component detailed design md file
* we need to call sphinx-build "pipenv run sphinx-build -b html . build/<Variant>/test/src/<Component>/docs/html"
  * source directory is always a project root directory and output directory is build/<Variant>/test/src/<Component>/docs/

## Component Reports CMake Target

* this target depends on `unittests` target
* we need to create config.json file
* we need to create an index.md file, which includes
  * component detailed design md file
  * component test results md file
  * component source documentation (generated by clanguru)
* we need to create a test_results.md file to include the component junit test results.
* we need to call sphinx-build "pipenv run sphinx-build -b html . build/<Variant>/test/src/<Component>/reports/html"
  * source directory is always a project root directory and output directory is build/<Variant>/test/src/<Component>/reports/

## Variant `docs` CMake Target

Variant documentation will be created by the `docs` CMake target.
This runs a sphinx-build using the project root index.md file as input.
Only the files included in the `doc` folder and inside each component's `doc` folder are part of the overall documentation. Therefore, there will be no traceability to IDs from `src` or `test`.

## Variant `reports` CMake Target

Variant reports will be created by the `reports` CMake target.
This runs a sphinx-build using the project root index.md file as input.
In addition to the variant documentation, the variant report includes the component reports which include not only the docs but also the test results and the test specification.
