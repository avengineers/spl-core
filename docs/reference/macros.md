(cmake-macro-reference-label)=

# CMake Macros

(cmake-macro-spl-add-component)=

## spl_add_component

Add a component to a variant.

```cmake
spl_add_component(<component_path> [<target_executable>])
```

This macro is intended to be used in the variant's parts.cmake file to add a component to the variant.

The arguments are:

`<component_path>`
: The relative path from project root to the component's directory.

`<target_executable>` *(optional)*
: The name of the target executable that this component should be linked to. If not specified, the component will be linked to the default target defined by `LINK_TARGET_NAME`. This parameter enables multi-binary support, allowing different components to be linked to different executable targets.

Examples:

Adding a component to the variant in its parts.cmake:

```cmake
spl_add_component(src/led_driver)
```

This example adds a component located in the "src/led_driver" directory to the variant using the default target.

Adding a component to a specific target executable:

```cmake
spl_add_component(src/led_driver app1)
```

This example adds a component to be linked specifically to the `app1` executable target. The component name will be prefixed with the target name to ensure uniqueness (e.g., `app1_src_led_driver`).

## spl_add_named_component

Add a named component to a variant.

```cmake
spl_add_named_component(<component_name> [<target_executable>])
```

This macro is intended to be used in the variant's parts.cmake file to add a named component to the variant.

The arguments are:

`<component_name>`
: The name of a CMake variable that contains the path (either absolute or relative from project root) to the component's directory.
  The variable name becomes the name of the component in the build system.

`<target_executable>` *(optional)*
: The name of the target executable that this component should be linked to. If not specified, the component will be linked to the default target defined by `LINK_TARGET_NAME`. This parameter enables multi-binary support, allowing different components to be linked to different executable targets.

Examples:

Adding a named component to the variant in its parts.cmake:

```cmake
set(LED_DRIVER_COMPONENT src/led_driver)
spl_add_named_component(LED_DRIVER_COMPONENT)
```

This example adds a named component to the variant using the variable `LED_DRIVER_COMPONENT` that contains the path to the component's directory.

```cmake
set(LED_DRIVER_COMPONENT ${CMAKE_CURRENT_SOURCE_DIR}/some_package/src/led_driver)
spl_add_named_component(LED_DRIVER_COMPONENT)
```

This example adds a named component to the variant using the variable `LED_DRIVER_COMPONENT` that contains the absolute path to the component's directory.

Adding a named component to a specific target executable:

```cmake
set(LED_DRIVER_COMPONENT src/led_driver)
spl_add_named_component(LED_DRIVER_COMPONENT app2)
```

This example adds a named component to be linked specifically to the `app2` executable target. The component name will be prefixed with the target name to ensure uniqueness (e.g., `app2_LED_DRIVER_COMPONENT`).

## spl_add_include

Add an include directory to the project's list of include directories.

```cmake
spl_add_include(<include_directory>)
```

This macro is intended to be used in the variant's parts.cmake file to add an include directory to the build's list of include directories,
making header files in this directory accessible to the compiler.

The arguments are:

`<include_directory>`
: The relative path to the include directory you want to add to the build's list of include directories.

Example:

Adding an include directory to the project:

```cmake
spl_add_include(include/my_library)
```

This example adds the "include/my_library" directory to the project's list of include directories, making header files within this directory accessible to the project's source code.

(spl_add_source)=

## spl_add_source

Add a source file of a component to the list of sources to be compiled.

```cmake
spl_add_source(<file_name> [COMPILE_OPTIONS "<option 1>" "<option 2>" ...])
```

This macro is intended to be used in a component's CMakeLists.txt (or included .cmake file) to add a source file to the list of files to be compiled for the current component.

The arguments are:

`<file_name>`
: The relative path to the component's source file.

`COMPILE_OPTIONS`
: Additional compiler options specific to this source file to be added to the default compiler options defined by the toolchain file.

Example:

Adding a source file to the component:

```cmake
spl_add_source(src/led_driver_main.c)
```

This example adds the "led_driver_main.c" source file located in the "src" directory to the component.

Applying compile options:

```cmake
spl_add_source(src/led_driver_control.c COMPILE_OPTIONS "-w")
```

This example adds the "led_driver_control.c" source file and applies the compile options "-w" to it.

Adding a header file to the component:

```cmake
spl_add_source(src/led_driver.c)
spl_add_source(src/led_driver.h)
```

A header file (`.h`, `.hh`, `.hpp`, `.hxx`) is not compiled. It is added so that the reports get a source docs page for it, like for a `.c` file, and the detailed design can trace to its declarations. The page shows only the doc comments that the variant compiles as trace items: a header is read with the compile options common to the component's compiled sources. A component whose only sources are headers stays an INTERFACE library. When the build compiles none of the component's sources (only headers, or a component without unit tests in the `test` build kit, where the source docs are made), its headers are read with the options common to all compiled sources of the variant.

## spl_add_compile_options

Add compile options to a set of source files matching a specified pattern.

```cmake
spl_add_compile_options(<pattern> COMPILE_OPTIONS "<option 1>" "<option 2> ...")
```

This macro is intended to be used in a CMakeLists.txt file to add compile options to a set of source files that match a specified pattern within the current directory and its subdirectories.

The arguments are:

`<pattern>`
: A relative path to the files you want to apply compile options to. This pattern can include wildcards such as `*` and `?` to match multiple files.

`COMPILE_OPTIONS`
: Define additional compiler options to be added to the default compiler options defined by the toolchain file.

Example:

Adding compile options to all source files matching a pattern:

```cmake
spl_add_compile_options(src/*.c COMPILE_OPTIONS "-w")
```

This example applies the compile options `-w` to all the C source files in the "src" directory and its subdirectories.

Adding compile options to specific files:

```cmake
spl_add_compile_options(src/led_driver_main.c COMPILE_OPTIONS "-opt")
```

This example applies the compile option `-opt` specifically to the "led_driver_main.c" file in the "src" directory.

(spl_add_test_source)=

## spl_add_test_source

Add a test source file to the list of test source files for the component.

```cmake
spl_add_test_source(<file_name>)
```

This macro is intended to be used in a component's CMakeLists.txt (or included .cmake file)
to add a test source file to the list of test source files for the component.

The arguments are:

`<file_name>`
: The relative path to the component's test source file.

Example:

Adding a test source file to the component:

```cmake
spl_add_test_source(test/test_led_driver.cc)
```

This example adds the "test_led_driver.cc" source file located in the "test" directory to the component.

(spl_create_component)=

## spl_create_component

This macro is intended to be used in a component's CMakeLists.txt (or included .cmake file)
to create a component as a library in the build system.
It must be called after adding all source and test source files to the component.

```cmake
spl_create_component([LONG_NAME <name>] [LIBRARY_TYPE <type>] [NO_FOREIGN_SOURCE_DOCS])
```

The arguments are:

`LONG_NAME`
: (Optional) A human-readable name for the component. This name is used in the documentation,
  providing a clearer identifier than the default component path.

`LIBRARY_TYPE`
: (Optional) Specifies the type of library to be created.
  Acceptable values are "OBJECT" or "STATIC". If not specified,
  the default value is "OBJECT". This allows the user to choose
  between creating an object library (which is not archived) or
  a static library.

`NO_FOREIGN_SOURCE_DOCS`
: (Optional) Generates the source documentation of the component only for the
  source files inside the component directory. Use it for a component that compiles
  source files of other components, for example an integration test. Without it,
  the source documentation of those files is generated a second time, and their
  sphinx-needs items (e.g. `impl` needs) appear twice in the report or appear in a
  variant that does not contain the component they belong to.

Example:

Creating a component using the `spl_create_component` macro:

```cmake
spl_add_source(src/led_driver_main.c)
spl_add_test_source(test/test_led_driver.cc)
spl_create_component(LONG_NAME "LED Driver" LIBRARY_TYPE STATIC)
```

Creating an integration test component that compiles the sources of other components,
but documents only its own test source:

```cmake
spl_add_source(${PROJECT_SOURCE_DIR}/components/led_driver/src/led_driver_main.c)
spl_add_source(${PROJECT_SOURCE_DIR}/components/button/src/button.c)
spl_add_test_source(test_integration.cc)
spl_create_component(LONG_NAME "Integration Tests" NO_FOREIGN_SOURCE_DOCS)
```

Please note that this macro performs various tasks related to the component's setup, including documentation and testing, depending on the build configuration (buildKit).

(spl_add_provided_interface)=

## spl_add_provided_interface

This macro is intended to define include directories that are required when compiling the component or other components that depend on it.

```cmake
spl_add_provided_interface(<directory>)
```

The arguments are:

`<directory>`
: A directory relative to the components path.

Example:

```cmake
spl_add_provided_interface(include/driver)
```

This example registers the "include/driver" directory as a provided interface for the current component, which means that any component depending on this one will have access to the headers in this directory during compilation.

```{note}
The component's directory and `src` directory are automatically added as provided interfaces,
so you do not need to register them explicitly.
```

(spl_add_required_interface)=

## spl_add_required_interface

This macro is intended to register required components in order to ensure that the current component has access to the necessary interfaces provided by other components.

```cmake
spl_add_required_interface(<component>>)
```

The arguments are:

`<component>`
: A component name or path required by the current component.

Example:

```cmake
spl_add_required_interface(src/driver)
```

This example registers the "src/driver" component as a required interface for the current component, ensuring that the current component can access the headers provided by the "src/driver" component during compilation.
