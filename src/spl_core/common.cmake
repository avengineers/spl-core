macro(_spl_slash_to_underscore out in)
    string(REGEX REPLACE "/" "_" ${out} ${in})
endmacro()

macro(_spl_get_absolute_path out in)
    if(IS_ABSOLUTE ${in})
        cmake_path(CONVERT ${in} TO_CMAKE_PATH_LIST ${out} NORMALIZE)
    else()
        cmake_path(CONVERT ${CMAKE_CURRENT_LIST_DIR}/${in} TO_CMAKE_PATH_LIST ${out} NORMALIZE)
    endif()
endmacro()

# The key of a component's record is its normalized path, so a variant and an integration find the component by its path:
# src/a/, ./src/a and src/a are one component. Not its name: src/a_b and src/a/b have the same name and are two components.
# A target executable is joined with //, which a normalized path does not hold: <exe>//src/a is not the folder <exe>/src/a.
macro(_spl_get_component_key out component_path)
    cmake_path(SET _key_path NORMALIZE "${component_path}")
    string(REGEX REPLACE "/$" "" ${out} "${_key_path}")

    if(GLOBAL__SPL_ADD_COMPONENT__TARGET_EXECUTABLE)
        set(${out} ${GLOBAL__SPL_ADD_COMPONENT__TARGET_EXECUTABLE}//${${out}})
    endif()
endmacro()

# Defines a component on its first use only, so a variant and its integrations can name it in any order.
# Sets component_key and GLOBAL__SPL_CREATE_COMPONENT__NEW_COMPONENT_NAME.
# IN_INTEGRATION - (optional) the caller is an integration's folder, see spl_add_integration.
macro(_spl_define_component_once component_path)
    cmake_parse_arguments(DEFINE_COMPONENT "IN_INTEGRATION" "" "" ${ARGN})
    _spl_get_component_key(component_key ${component_path})
    cmake_path(SET _component_path NORMALIZE "${component_path}")
    string(REGEX REPLACE "/$" "" _component_path "${_component_path}")
    get_property(_component_defined GLOBAL PROPERTY SPL_COMPONENT_${component_key}_NAME SET)

    if(_component_defined)
        get_property(GLOBAL__SPL_CREATE_COMPONENT__NEW_COMPONENT_NAME GLOBAL PROPERTY SPL_COMPONENT_${component_key}_NAME)
    else()
        set(_component_binary_dir ${CMAKE_BINARY_DIR}/${_component_path})

        if(GLOBAL__SPL_ADD_COMPONENT__TARGET_EXECUTABLE)
            set(_component_binary_dir ${CMAKE_BINARY_DIR}/${GLOBAL__SPL_ADD_COMPONENT__TARGET_EXECUTABLE}/${_component_path})
        elseif(_component_path MATCHES "^\\.\\.(/|$)")
            # Its binary folder would be outside the kit's build folder. CMake refused this call before the binary folder was explicit.
            message(FATAL_ERROR "${component_path} is outside the project folder: a component must be inside it.")
        endif()

        # add_subdirectory copies the caller's variables into the component's folder.
        # From an integration's folder, the component gets the variant's lists instead of the integration's own.
        if(DEFINE_COMPONENT_IN_INTEGRATION)
            foreach(_list IN LISTS _SPL_VARIANT_LISTS)
                set(_integration_${_list} ${${_list}})
                set(${_list} ${_SPL_VARIANT_${_list}})
            endforeach()
        endif()

        # The binary dir is explicit: from an integration's folder the component's folder is not a subdirectory.
        add_subdirectory(${CMAKE_SOURCE_DIR}/${_component_path} ${_component_binary_dir})

        if(DEFINE_COMPONENT_IN_INTEGRATION)
            foreach(_list IN LISTS _SPL_VARIANT_LISTS)
                set(${_list} ${_integration_${_list}})
            endforeach()
        endif()
    endif()
endmacro()

# SPL_ADD_COMPONENT
#
# Arguments:
#
# component_path - the path to the component's directory
# [target_executable] - (optional) name of the target executable. This is the second argument of the macro.
#
# Needs to know:
#
# component_path - because it must call add_subdirectory to the component's directory
# target_executable
# - required to determine the build directory for the component (one can not call add_subdirectory
# for the same component multiple times with the same build directory)
# - must be set to the "global" scope because it is required in spl_create_component to append it to the component name.
# spl_create_component gets to decide the component name and will make it "global" for this macro to read it back.
#
macro(spl_add_component component_path)
    set(target_executable "${ARGV1}")
    message(DEBUG "spl_add_component: component_path=${component_path}, target_executable=${target_executable}")

    # Set global variables for spl_create_component
    unset(GLOBAL__SPL_ADD_COMPONENT__TARGET_EXECUTABLE)

    if("${target_executable}" STREQUAL "")
        set(target_executable ${LINK_TARGET_NAME})
    else()
        set(GLOBAL__SPL_ADD_COMPONENT__TARGET_EXECUTABLE "${target_executable}")
    endif()

    _spl_define_component_once(${component_path})

    # Add the newly created component to the linked libraries
    if(TARGET ${GLOBAL__SPL_CREATE_COMPONENT__NEW_COMPONENT_NAME})
        if(BUILD_KIT STREQUAL prod)
            target_link_libraries(${target_executable} ${GLOBAL__SPL_CREATE_COMPONENT__NEW_COMPONENT_NAME})
        endif()
    endif()
endmacro()

# SPL_ADD_NAMED_COMPONENT
#
# Arguments:
#
# component_name - the name of the component. (!) This macro expects that a CMake variable with this name holds the component path.
# This means that ${${component_name}} is the component path.
# [target_executable] - (optional) name of the target executable.
#
# Needs to know:
#
# component_path - because it must call add_subdirectory to the component's directory
# target_executable
# - required to determine the build directory for the component (one can not call add_subdirectory
# for the same component multiple times without specifying the build directory)
# - must be set to the "global" scope because it is required in spl_create_component to append it to the component name
#
macro(spl_add_named_component component_name)
    set(target_executable "${ARGV1}")
    set(component_path ${${component_name}})

    if(NOT IS_ABSOLUTE ${component_path})
        set(component_path ${CMAKE_SOURCE_DIR}/${component_path})
    endif()

    message(DEBUG "spl_add_named_component: component_name=${component_name}, component_path=${component_path}, target_executable=${target_executable}")

    # Set global variables for spl_create_component
    unset(GLOBAL__SPL_ADD_COMPONENT__TARGET_EXECUTABLE)

    if("${target_executable}" STREQUAL "")
        set(target_executable ${LINK_TARGET_NAME})
        add_subdirectory(${component_path})
    else()
        set(GLOBAL__SPL_ADD_COMPONENT__TARGET_EXECUTABLE "${target_executable}")
        add_subdirectory(${component_path} "${CMAKE_BINARY_DIR}/${target_executable}/${component_name}")
    endif()

    # Add the newly created component to the linked libraries
    if(TARGET ${GLOBAL__SPL_CREATE_COMPONENT__NEW_COMPONENT_NAME})
        if(BUILD_KIT STREQUAL prod)
            target_link_libraries(${target_executable} ${GLOBAL__SPL_CREATE_COMPONENT__NEW_COMPONENT_NAME})
        endif()
    endif()
endmacro()

# Header files added with spl_add_source are documented, not compiled.
set(_SPL_HEADER_FILE_REGEX "\\.(h|hh|hpp|hxx)$")

# SPL_ADD_INTEGRATION
#
# Arguments:
#
# integration_path - the path to the integration's directory, relative to the project root
#
# Only the test build kit builds integrations. In the prod build kit this macro adds nothing.
#
macro(spl_add_integration integration_path)
    if(BUILD_KIT STREQUAL test)
        # An integration and the components it defines belong to no target executable
        unset(GLOBAL__SPL_ADD_COMPONENT__TARGET_EXECUTABLE)

        # A component first defined in the integration's folder sees these lists as parts.cmake has them here
        set(_SPL_VARIANT_LISTS SOURCES TEST_SOURCES MOCKUP_SOURCES INCLUDES PROVIDED_INTERFACES REQUIRED_INTERFACES)

        foreach(_list IN LISTS _SPL_VARIANT_LISTS)
            set(_SPL_VARIANT_${_list} ${${_list}})
        endforeach()

        add_subdirectory(${CMAKE_SOURCE_DIR}/${integration_path})
    endif()
endmacro()

macro(_spl_require_component_record component_path)
    get_property(_record_exists GLOBAL PROPERTY SPL_COMPONENT_${component_key}_NAME SET)

    if(NOT _record_exists)
        message(FATAL_ERROR "${component_path} is not a component: there is no spl_create_component in it.")
    endif()
endmacro()

# Used in an integration's CMakeLists.txt: a component under test, whose sources the integration compiles again.
macro(spl_add_source_component component_path)
    _spl_define_component_once(${component_path} IN_INTEGRATION)
    _spl_require_component_record(${component_path})
    list(APPEND SOURCE_COMPONENTS ${component_key})
endmacro()

# Used in an integration's CMakeLists.txt: a component the integration links so that its symbols are not mocked.
macro(spl_add_mockup_component component_path)
    _spl_define_component_once(${component_path} IN_INTEGRATION)
    _spl_require_component_record(${component_path})
    list(APPEND MOCKUP_COMPONENTS ${component_key})
endmacro()

# SPL_CREATE_INTEGRATION
#
# Arguments:
#
# LONG_NAME - (optional) a longer name of the integration to be used in reports.
#
# Used at the end of an integration's CMakeLists.txt. The integration is built like a component from the sources
# of its source components and its own sources. The sources of its mockup components join its own mockup sources.
#
macro(spl_create_integration)
    cmake_parse_arguments(CREATE_INTEGRATION "" "LONG_NAME" "" ${ARGN})

    if(NOT TEST_SOURCES)
        file(RELATIVE_PATH _integration_path ${CMAKE_SOURCE_DIR} ${CMAKE_CURRENT_SOURCE_DIR})
        message(FATAL_ERROR "The integration ${_integration_path} needs at least one test source (spl_add_test_source).")
    endif()

    foreach(_component_key IN LISTS SOURCE_COMPONENTS)
        get_property(_component_sources GLOBAL PROPERTY SPL_COMPONENT_${_component_key}_SOURCES)
        list(APPEND SOURCES ${_component_sources})
    endforeach()

    foreach(_component_key IN LISTS MOCKUP_COMPONENTS)
        get_property(_component_sources GLOBAL PROPERTY SPL_COMPONENT_${_component_key}_SOURCES)
        list(APPEND MOCKUP_SOURCES ${_component_sources})
    endforeach()

    # Read by spl_create_component and _spl_add_test_suite
    set(_SPL_INTEGRATION TRUE)
    spl_create_component(LONG_NAME "${CREATE_INTEGRATION_LONG_NAME}" NO_FOREIGN_SOURCE_DOCS)
    unset(_SPL_INTEGRATION)

    # The interfaces are read from the component targets, not linked: an OBJECT library would bring its objects into the test.
    foreach(_component_key IN LISTS SOURCE_COMPONENTS MOCKUP_COMPONENTS)
        get_property(_component_target GLOBAL PROPERTY SPL_COMPONENT_${_component_key}_NAME)
        target_include_directories(${component_name} PUBLIC "$<TARGET_PROPERTY:${_component_target},INTERFACE_INCLUDE_DIRECTORIES>")
        target_compile_definitions(${component_name} PUBLIC "$<TARGET_PROPERTY:${_component_target},INTERFACE_COMPILE_DEFINITIONS>")
    endforeach()

    # Per-file options are source file properties of the component's folder, which the integration's target does not see.
    foreach(_component_key IN LISTS SOURCE_COMPONENTS)
        get_property(_component_target GLOBAL PROPERTY SPL_COMPONENT_${_component_key}_NAME)
        get_property(_component_sources GLOBAL PROPERTY SPL_COMPONENT_${_component_key}_SOURCES)

        foreach(_source IN LISTS _component_sources)
            get_source_file_property(_file_options ${_source} TARGET_DIRECTORY ${_component_target} COMPILE_OPTIONS)

            if(_file_options)
                set_source_files_properties(${_source} TARGET_DIRECTORY ${component_name} PROPERTIES COMPILE_OPTIONS "${_file_options}")
            endif()
        endforeach()
    endforeach()

    # The sources of mockup components are compiled again into the mockup library, so the per-file options go there too.
    foreach(_component_key IN LISTS MOCKUP_COMPONENTS)
        get_property(_component_target GLOBAL PROPERTY SPL_COMPONENT_${_component_key}_NAME)
        get_property(_component_sources GLOBAL PROPERTY SPL_COMPONENT_${_component_key}_SOURCES)

        foreach(_source IN LISTS _component_sources)
            get_source_file_property(_file_options ${_source} TARGET_DIRECTORY ${_component_target} COMPILE_OPTIONS)

            if(_file_options)
                set_source_files_properties(${_source} TARGET_DIRECTORY ${component_name}_mockup PROPERTIES COMPILE_OPTIONS "${_file_options}")
            endif()
        endforeach()
    endforeach()

    # Components first defined in this integration published their lists into this scope, so all of them go up to the root.
    foreach(_list IN ITEMS COMPONENTS_INFO INTEGRATIONS_INFO COMPONENT_NAMES PROD_SOURCES build_info
        COMPONENTS_SPHINX_INCLUDE_PATTERNS COMPONENTS_SOURCE_DOCS_INCLUDE_PATTERNS target_include_directories__INCLUDES
        GLOBAL_COMPONENTS_JUNIT_XML_LIST GLOBAL_COMPONENTS_COVERAGE_JSON_LIST GLOBAL_INTEGRATIONS_JUNIT_XML_LIST GLOBAL_INTEGRATIONS_COVERAGE_JSON_LIST)
        set(${_list} "${${_list}}" PARENT_SCOPE)
    endforeach()

    # The flag is only ever set in the parent scope, so this scope may lack it while the root has it: never pass up an unset flag.
    if(_SPL_COVERAGE_CREATE_OVERALL_REPORT_IS_NECESSARY)
        _spl_set_coverage_create_overall_report_is_necessary()
    endif()
endmacro()

macro(spl_add_source fileName)
    message(DEBUG "spl_add_source: fileName=${fileName}")
    cmake_parse_arguments(ADD_SOURCE_ARGS "" "" "COMPILE_OPTIONS" ${ARGN})
    _spl_get_absolute_path(to_be_appended ${fileName})
    list(APPEND SOURCES ${to_be_appended})

    if(ADD_SOURCE_ARGS_COMPILE_OPTIONS)
        message(DEBUG "spl_add_source: ADD_SOURCE_ARGS_COMPILE_OPTIONS=${ADD_SOURCE_ARGS_COMPILE_OPTIONS}")
        set_source_files_properties(${to_be_appended} PROPERTIES COMPILE_OPTIONS "${ADD_SOURCE_ARGS_COMPILE_OPTIONS}")
    endif()
endmacro()

macro(spl_add_compile_options pattern)
    message(DEBUG "spl_add_compile_options: pattern=${pattern}")
    cmake_parse_arguments(ADD_SOURCE_ARGS "" "" "COMPILE_OPTIONS" ${ARGN})
    message(DEBUG "spl_add_source: ADD_SOURCE_ARGS_COMPILE_OPTIONS=${ADD_SOURCE_ARGS_COMPILE_OPTIONS}")

    file(GLOB_RECURSE files ${CMAKE_CURRENT_LIST_DIR}/${pattern})
    message(DEBUG "spl_add_compile_options: files=${files}")

    if(files)
        foreach(file ${files})
            set_source_files_properties(${file} PROPERTIES COMPILE_OPTIONS "${ADD_SOURCE_ARGS_COMPILE_OPTIONS}")
        endforeach()
    endif()
endmacro()

macro(spl_add_include includeDirectory)
    _spl_get_absolute_path(to_be_appended ${includeDirectory})
    list(APPEND INCLUDES ${to_be_appended})
endmacro()

macro(spl_add_test_source fileName)
    _spl_get_absolute_path(to_be_appended ${fileName})
    list(APPEND TEST_SOURCES ${to_be_appended})
endmacro()

macro(spl_add_mockup_source fileName)
    _spl_get_absolute_path(to_be_appended ${fileName})
    list(APPEND MOCKUP_SOURCES ${to_be_appended})
endmacro()

macro(spl_add_provided_interface directory)
    _spl_get_absolute_path(to_be_appended ${directory})
    list(APPEND PROVIDED_INTERFACES ${to_be_appended})
endmacro()

macro(spl_add_required_interface component)
    _spl_slash_to_underscore(component_name ${component})
    list(APPEND REQUIRED_INTERFACES ${component_name})
endmacro()

macro(_spl_get_google_test)
    # GoogleTest requires at least C++14
    set(CMAKE_CXX_STANDARD 14)

    # Make source of googletest configurable
    if(NOT DEFINED SPL_GTEST_URL)
        set(SPL_GTEST_URL https://github.com/google/googletest.git)
    endif(NOT DEFINED SPL_GTEST_URL)

    if(NOT DEFINED SPL_GTEST_TAG)
        set(SPL_GTEST_TAG v1.16.0)
    endif(NOT DEFINED SPL_GTEST_TAG)

    include(FetchContent)
    FetchContent_Declare(
        googletest
        GIT_REPOSITORY ${SPL_GTEST_URL}
        GIT_TAG ${SPL_GTEST_TAG}
    )

    # Prevent overriding the parent project's compiler/linker settings on Windows
    if(WIN32)
        set(gtest_force_shared_crt ON CACHE BOOL "" FORCE)
    endif()

    # The Python version we want to use is in the PATH, so disable any search for it.
    # Got it from here: https://stackoverflow.com/questions/73514630/make-cmake-not-search-for-python-components-on-reconfigure
    set(CMAKE_DISABLE_FIND_PACKAGE_Python TRUE)

    FetchContent_MakeAvailable(googletest)
    include(GoogleTest)

    enable_testing()
endmacro(_spl_get_google_test)

# SPL_CREATE_COMPONENT
#
# Arguments (they are all optional):
#
# NAME        - Use this as component name instead of define it from the component path.
# LONG_NAME   - A longer name of the component to be used in reports.
# LIBRARY_TYPE - The type of library to create (e.g., STATIC, SHARED, OBJECT)
#
# Needs to know:
# - target_executable - global variable set by the spl_add_component macros to make sure different component
# names are used for different executables
#
# The component name will be made "global" such that the spl_add_compoent macro can add it to the executable
#
macro(spl_create_component)
    cmake_parse_arguments(CREATE_COMPONENT "NO_FOREIGN_SOURCE_DOCS" "NAME;LONG_NAME;LIBRARY_TYPE" "" ${ARGN})

    # Set the default library type to OBJECT if not provided
    if(NOT CREATE_COMPONENT_LIBRARY_TYPE)
        set(CREATE_COMPONENT_LIBRARY_TYPE "OBJECT")
    endif()

    # Determine the unique component name based on the relative path of the component
    file(RELATIVE_PATH component_path ${CMAKE_SOURCE_DIR} ${CMAKE_CURRENT_LIST_DIR})

    unset(GLOBAL__SPL_CREATE_COMPONENT__NEW_COMPONENT_NAME)

    if(NOT CREATE_COMPONENT_NAME)
        # The component relative path to the project root dictates the component name
        _spl_slash_to_underscore(component_name ${component_path})
    else()
        # Explicit name provided - use it as-is
        set(component_name ${CREATE_COMPONENT_NAME})
    endif()

    # If there is a custom target executable, prefix the component name
    if(GLOBAL__SPL_ADD_COMPONENT__TARGET_EXECUTABLE)
        set(component_name ${GLOBAL__SPL_ADD_COMPONENT__TARGET_EXECUTABLE}_${component_name})
    endif()

    # Make the component name public
    set(GLOBAL__SPL_CREATE_COMPONENT__NEW_COMPONENT_NAME ${component_name} PARENT_SCOPE)

    set(_component_compiled_sources ${SOURCES})
    list(FILTER _component_compiled_sources EXCLUDE REGEX "${_SPL_HEADER_FILE_REGEX}")

    # Record what an integration needs: the compiled sources only. Include folders and compile definitions are read from the target.
    # The key is the folder that add_subdirectory entered, also when this call is in an included file of a subfolder.
    # A component in the project root folder has no path to be named by. An integration is not a component.
    file(RELATIVE_PATH _record_path ${CMAKE_SOURCE_DIR} ${CMAKE_CURRENT_SOURCE_DIR})

    if(NOT "${_record_path}" STREQUAL "" AND NOT _SPL_INTEGRATION)
        _spl_get_component_key(_component_key ${_record_path})
        set_property(GLOBAL PROPERTY SPL_COMPONENT_${_component_key}_NAME ${component_name})
        set_property(GLOBAL PROPERTY SPL_COMPONENT_${_component_key}_SOURCES ${_component_compiled_sources})
    endif()

    message(DEBUG "spl_create_component: component_name=${component_name}")

    if(NOT _SPL_INTEGRATION)
        # Collect all productive sources for later usage (e.g., in an extension)
        list(APPEND PROD_SOURCES ${SOURCES})
        set(PROD_SOURCES ${PROD_SOURCES} PARENT_SCOPE)
        message(DEBUG "Productive sources: ${PROD_SOURCES}")

        # Collect all component names for later usage (e.g., in an extension)
        list(APPEND COMPONENT_NAMES ${component_name})
        set(COMPONENT_NAMES ${COMPONENT_NAMES} PARENT_SCOPE)
    endif()

    # collect sources for each component in JSON format
    if(SOURCES)
        # Whitespaces are needed for beautified JSON output
        list(JOIN SOURCES "\",\n                \"" formatted_json_sources)
        set(formatted_json_sources "[\n                \"${formatted_json_sources}\"\n            ]")
    else()
        set(formatted_json_sources "[]")
    endif()

    # collect test sources for each component in JSON format
    if(TEST_SOURCES)
        # Whitespaces are needed for beautified JSON output
        list(JOIN TEST_SOURCES "\",\n                \"" formatted_json_test_sources)
        set(formatted_json_test_sources "[\n                \"${formatted_json_test_sources}\"\n            ]")
    else()
        set(formatted_json_test_sources "[]")
    endif()

    # Collect all component information for build.json
    set(_build_info "    {
            \"name\": \"${component_name}\",
            \"long_name\": \"${CREATE_COMPONENT_LONG_NAME}\",
            \"path\": \"${CMAKE_SOURCE_DIR}/${component_path}\",
            \"sources\": ${formatted_json_sources},
            \"test_sources\": ${formatted_json_test_sources}
        }")

    # Append the component information to the global build_info list
    if(NOT _SPL_INTEGRATION)
        list(APPEND build_info ${_build_info})
        set(build_info ${build_info} PARENT_SCOPE)
    endif()

    # Collect all component information for sphinx documentation
    # - We need to keep track of all components and their information to be able to generate the variant reports.
    # For the variants reports, one need to loop over all components and generate component variant specific targets.
    # - We use json strings because the content will be written in a config.json file during configure.
    # Also, CMake supports manipulating JSON strings. See the string(JSON ...) documentation.
    set(_component_info "{
\"name\": \"${component_name}\",
\"long_name\": \"${CREATE_COMPONENT_LONG_NAME}\",
\"path\": \"${component_path}\",
\"has_docs\": \"\",
\"docs_output_dir\": \"\",
\"has_reports\": \"\",
\"reports_output_dir\": \"\",
\"source_docs_dir\": \"\"
}")
    set(_component_is_header_only FALSE)

    # If prod and sources or test and test_sources define library. Else make it an interface and set the flag
    if((BUILD_KIT STREQUAL prod AND _component_compiled_sources) OR
        (BUILD_KIT STREQUAL test AND TEST_SOURCES))
        add_library(${component_name} ${CREATE_COMPONENT_LIBRARY_TYPE} ${_component_compiled_sources})
    else()
        # Add header only component
        set(_component_is_header_only TRUE)
        add_library(${component_name} INTERFACE)
    endif()

    if(BUILD_KIT STREQUAL prod)
        if(_component_compiled_sources)
            # Define list of productive specific compile options for component's sources
            target_compile_definitions(${component_name} PRIVATE
                SPLE_TESTABLE_STATIC=static
                SPLE_TESTABLE_INLINE=inline
                static_scope_file=static
            )
        endif()
    elseif(BUILD_KIT STREQUAL test)
        # Create component unittests target
        if(TEST_SOURCES)
            _spl_add_test_suite(${component_name} "${_component_compiled_sources}" "${TEST_SOURCES}" "${MOCKUP_SOURCES}")
        endif()

        set(_component_dir ${CMAKE_CURRENT_LIST_DIR})
        set(_component_doc_dir ${_component_dir}/doc)
        set(_component_test_junit_xml ${CMAKE_CURRENT_BINARY_DIR}/junit.xml)
        set(_component_coverage_json ${CMAKE_CURRENT_BINARY_DIR}/coverage.json)
        set(_component_docs_out_dir ${CMAKE_CURRENT_BINARY_DIR}/docs)
        set(_component_reports_out_dir ${CMAKE_CURRENT_BINARY_DIR}/reports)

        # The Sphinx source directory is ALWAYS the project root
        set(_sphinx_source_dir ${PROJECT_SOURCE_DIR})

        # Create component docs target if there is an index.rst file in the component's doc directory
        if(EXISTS ${_component_doc_dir}/index.rst OR EXISTS ${_component_doc_dir}/index.md)
            file(RELATIVE_PATH _rel_component_docs_out_dir ${_sphinx_source_dir} ${_component_docs_out_dir})
            string(JSON _component_info SET "${_component_info}" docs_output_dir "\"${_rel_component_docs_out_dir}\"")
            string(JSON _component_info SET "${_component_info}" has_docs "\"True\"")
            set(_component_docs_html_out_dir ${_component_docs_out_dir}/html)

            # create the config.json file. This is exported as SPHINX_BUILD_CONFIGURATION_FILE env variable
            set(_docs_config_json ${_component_docs_out_dir}/config.json)
            file(RELATIVE_PATH _rel_component_doc_dir ${_sphinx_source_dir} ${_component_doc_dir})
            set(_docs_include_patterns "\"${_rel_component_doc_dir}/**\",\"${_rel_component_docs_out_dir}/**\"")
            set(_component_docs_root_html ${_component_docs_html_out_dir}/index.html)

            # A component run opted in to ubCode is rooted in a generated page, not in the project's index (ADR 0005).
            # The root pages sit in the component's binary dir, outside the run output dirs that the variant runs read.
            file(RELATIVE_PATH _rel_component_binary_dir ${_sphinx_source_dir} ${CMAKE_CURRENT_BINARY_DIR})
            if(SPL_UBCODE_SELECTION_FILE)
                _spl_write_component_root_page(docs "${_component_info}")
                string(APPEND _docs_include_patterns ",\"${_rel_component_binary_dir}/root_docs.md\"")
                set(_component_docs_root_html ${_component_docs_html_out_dir}/${_rel_component_binary_dir}/root_docs.html)
            else()
                # Root pages of an earlier configure with the opt-in
                file(REMOVE ${CMAKE_CURRENT_BINARY_DIR}/root_docs.md ${CMAKE_CURRENT_BINARY_DIR}/root_reports.md)
            endif()

            file(WRITE ${_docs_config_json} "{
                \"component_info\": ${_component_info},
                \"include_patterns\": [${_docs_include_patterns}]
            }")

            # add the generated files as dependency to cmake configure step
            set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${_docs_config_json})

            # We do not know all dependencies for generating the docs (apart from the rst files).
            # This might cause incremental builds to not update parts of the documentation.
            # To avoid this the command passes -E to make sphinx-build write all files new.
            _spl_sphinx_build_command(_spl_sphinx_build SHAPE docs CONFIG ${_docs_config_json} OUTPUT_DIR ${_component_docs_html_out_dir} COMPONENT ${component_path}
                VARIANT_DATA ${_component_docs_out_dir}/variant_data.json ROOT_DOC ${_rel_component_binary_dir}/root_docs)
            add_custom_target(
                ${component_name}_docs
                COMMAND ${CMAKE_COMMAND} -E make_directory ${_component_docs_out_dir}
                COMMAND ${_spl_sphinx_build}
                BYPRODUCTS ${_component_docs_root_html}
            )

            # Generate source documentation using clanguru
            set(_COMPONENT_SOURCE_DOCS_INCLUDE_PATTERN "")
            set(_clanguru_all_sources ${SOURCES} ${TEST_SOURCES})
            if(CREATE_COMPONENT_NO_FOREIGN_SOURCE_DOCS)
                # The component compiles sources of other components (e.g. an integration
                # test). Documenting them here would duplicate the needs of their owners.
                _spl_filter_own_sources(_clanguru_all_sources "${CMAKE_CURRENT_SOURCE_DIR}" "${_clanguru_all_sources}")
            endif()
            # A header has no compile database entry: clanguru reads it with the options of the
            # component's compiled sources, or of all entries when the component is not compiled.
            set(_clanguru_header_sources "")
            if(NOT _component_is_header_only)
                set(_clanguru_header_sources ${_component_compiled_sources})
                # Only C/C++ sources are sure to have an entry; clanguru stops on a named source without one.
                list(FILTER _clanguru_header_sources INCLUDE REGEX "\\.(c|cc|cpp|cxx)$")
            endif()
            if(_clanguru_all_sources)
                _spl_generate_clanguru_source_docs(${component_name} "${_clanguru_all_sources}" "${_clanguru_header_sources}")
            endif()

            # Store the source docs directory so the report pages can nest it under the
            # component. Done before the component report config.json is written.
            if(_COMPONENT_SOURCE_DOCS_INCLUDE_PATTERN)
                string(JSON _component_info SET "${_component_info}" source_docs_dir "\"${_rel_clanguru_docs_out_dir}\"")
            endif()

            if(TEST_SOURCES)
                file(RELATIVE_PATH _rel_component_reports_out_dir ${_sphinx_source_dir} ${_component_reports_out_dir})
                string(JSON _component_info SET "${_component_info}" reports_output_dir "\"${_rel_component_reports_out_dir}\"")
                string(JSON _component_info SET "${_component_info}" has_reports "\"True\"")
                set(_component_reports_html_out_dir ${_component_reports_out_dir}/html)

                # create the config.json file. This is exported as SPHINX_BUILD_CONFIGURATION_FILE env variable
                set(_reports_config_json ${_component_reports_out_dir}/config.json)

                # create the test specification rst file
                set(_unit_test_spec_rst ${_component_reports_out_dir}/unit_test_spec.rst)
                file(WRITE ${_unit_test_spec_rst} "
Test Specification
==================

.. needtable::
   :filter: type == 'test' and '${component_path}/' in docname
   :columns: id, title, tests, results
   :style: table

")

                # create the test results rst file
                set(_unit_test_results_rst ${_component_reports_out_dir}/unit_test_results.rst)
                file(WRITE ${_unit_test_results_rst} "
Test Results
============

.. test-report:: Test Results
    :id: TEST_RESULT_${component_name}
    :file: ${_component_test_junit_xml}

")

                # create coverage rst file to be able to automatically link to the coverage/index.html
                set(_coverage_rst ${_component_reports_out_dir}/coverage.rst)
                file(WRITE ${_coverage_rst} "
Code Coverage
=============

`Report <coverage/index.html>`_

")

                # The test specifications live in the source docs, so the component report needs them.
                set(_reports_include_patterns "\"${_rel_component_doc_dir}/**\",\"${_rel_component_reports_out_dir}/**\"")
                if(_COMPONENT_SOURCE_DOCS_INCLUDE_PATTERN)
                    string(APPEND _reports_include_patterns ",\"${_COMPONENT_SOURCE_DOCS_INCLUDE_PATTERN}\"")
                endif()
                set(_component_reports_root_html ${_component_reports_html_out_dir}/index.html)
                if(SPL_UBCODE_SELECTION_FILE)
                    _spl_write_component_root_page(reports "${_component_info}")
                    string(APPEND _reports_include_patterns ",\"${_rel_component_binary_dir}/root_reports.md\"")
                    set(_component_reports_root_html ${_component_reports_html_out_dir}/${_rel_component_binary_dir}/root_reports.html)
                endif()
                file(WRITE ${_reports_config_json} "{
    \"component_info\": ${_component_info},
    \"include_patterns\": [${_reports_include_patterns}]
}")

                # add the generated files as dependency to cmake configure step
                set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${_reports_config_json} ${_unit_test_spec_rst} ${_unit_test_results_rst})

                set(_cov_out_html reports/html/${_rel_component_reports_out_dir}/coverage/index.html)
                file(RELATIVE_PATH _cov_out_json ${CMAKE_CURRENT_BINARY_DIR} ${_component_coverage_json})

                # For the component report, one needs to generate the coverage/index.html inside the component report sphinx output directory.
                # This will avoid the need to copy the coverage/** directory inside the component report sphinx output directory.
                add_custom_command(
                    OUTPUT ${_cov_out_html}
                    COMMAND ${GCOVR_EXE} --root ${PROJECT_SOURCE_DIR} --add-tracefile ${_cov_out_json} --html-nested --html-theme boost.blue --output ${_cov_out_html} ${GCOVR_ADDITIONAL_OPTIONS}
                    DEPENDS ${_cov_out_json}
                    COMMENT "Generating component coverage html report ${_cov_out_html} ..."
                )

                # No OUTPUT is defined to force execution of this target every time
                # TODO: list of dependencies is not complete
                _spl_sphinx_build_command(_spl_sphinx_build SHAPE reports CONFIG ${_reports_config_json} OUTPUT_DIR ${_component_reports_html_out_dir} COMPONENT ${component_path}
                    VARIANT_DATA ${_component_reports_out_dir}/variant_data.json ROOT_DOC ${_rel_component_binary_dir}/root_reports)
                add_custom_target(
                    ${component_name}_report
                    COMMAND ${CMAKE_COMMAND} -E make_directory ${_component_reports_out_dir}
                    COMMAND ${_spl_sphinx_build}
                    BYPRODUCTS ${_component_reports_root_html}
                    DEPENDS ${TEST_OUT_JUNIT} ${_cov_out_html}
                )
                if(_COMPONENT_SOURCE_DOCS_INCLUDE_PATTERN)
                    add_dependencies(${component_name}_report ${component_name}_source_docs)
                endif()
            endif(TEST_SOURCES)

            # Collect all component sphinx include pattern to be used in the variant targets (docs, reports)
            list(APPEND COMPONENTS_SPHINX_INCLUDE_PATTERNS "${_rel_component_doc_dir}/**" "${_rel_component_docs_out_dir}/**" "${_rel_component_reports_out_dir}/**")
            set(COMPONENTS_SPHINX_INCLUDE_PATTERNS ${COMPONENTS_SPHINX_INCLUDE_PATTERNS} PARENT_SCOPE)

            # Source docs (clanguru detailed design generated from source files) are report
            # content only. Keep them in a separate list so they are added to the variant
            # reports build but not to the variant docs build, where they would otherwise
            # appear as documents that are not part of any toctree.
            if(_COMPONENT_SOURCE_DOCS_INCLUDE_PATTERN)
                list(APPEND COMPONENTS_SOURCE_DOCS_INCLUDE_PATTERNS "${_COMPONENT_SOURCE_DOCS_INCLUDE_PATTERN}")
                set(COMPONENTS_SOURCE_DOCS_INCLUDE_PATTERNS ${COMPONENTS_SOURCE_DOCS_INCLUDE_PATTERNS} PARENT_SCOPE)
            endif()
        endif(EXISTS ${_component_doc_dir}/index.rst OR EXISTS ${_component_doc_dir}/index.md)
    endif(BUILD_KIT STREQUAL prod)

    # Implicitly add default include directories to provided interfaces
    list(APPEND PROVIDED_INTERFACES ${CMAKE_CURRENT_LIST_DIR}/src)
    list(APPEND PROVIDED_INTERFACES ${CMAKE_CURRENT_BINARY_DIR})

    # Get rid of duplicates, in case the default directories where explicitly defined
    list(REMOVE_DUPLICATES PROVIDED_INTERFACES)

    # Make sure the component provided interfaces are added to the global include directories. Required for backward compatibility.
    foreach(interfaceDir IN LISTS PROVIDED_INTERFACES)
        spl_add_include(${interfaceDir})
    endforeach()

    if(NOT _SPL_INTEGRATION)
        list(APPEND target_include_directories__INCLUDES ${INCLUDES})
        list(REMOVE_DUPLICATES target_include_directories__INCLUDES)
        set(target_include_directories__INCLUDES ${target_include_directories__INCLUDES} PARENT_SCOPE)
    endif()

    # Define the target public interfaces to be used instead of the global include directories.
    if(TARGET ${component_name})
        foreach(interfaceDir IN LISTS PROVIDED_INTERFACES)
            if(_component_is_header_only)
                target_include_directories(${component_name} INTERFACE ${interfaceDir})
            else()
                target_include_directories(${component_name} PUBLIC ${interfaceDir})
            endif()
        endforeach()

        foreach(component IN LISTS REQUIRED_INTERFACES)
            if(_component_is_header_only)
                target_link_libraries(${component_name} INTERFACE ${component})
            else()
                target_link_libraries(${component_name} PUBLIC ${component})
            endif()
        endforeach()
    endif()

    # Collect all component info for later usage (e.g., in an extension)
    if(_SPL_INTEGRATION)
        list(APPEND INTEGRATIONS_INFO ${_component_info})
    else()
        list(APPEND COMPONENTS_INFO ${_component_info})
        set(COMPONENTS_INFO ${COMPONENTS_INFO} PARENT_SCOPE)
    endif()
endmacro()

macro(_spl_create_docs_target)
    set(_docs_out_dir ${CMAKE_CURRENT_BINARY_DIR}/docs)
    set(_docs_html_out_dir ${_docs_out_dir}/html)
    set(_docs_config_json ${_docs_out_dir}/config.json)

    # create the config.json file. This is exported as SPHINX_BUILD_CONFIGURATION_FILE env variable
    list(JOIN COMPONENTS_INFO "," _components_info_json)
    set(_components_info_json "[${_components_info_json}]")
    # Only a variant with integrations gets the key, so a variant without them keeps its config.json
    set(_integrations_info_key "")
    if(INTEGRATIONS_INFO)
        list(JOIN INTEGRATIONS_INFO "," _integrations_info_json)
        set(_integrations_info_key ",\n    \"integrations_info\": [${_integrations_info_json}]")
    endif()
    # The SPL's own documents (SPL_PROJECT_DOCS_INCLUDE_PATTERNS) come first
    set(_docs_include_patterns ${SPL_PROJECT_DOCS_INCLUDE_PATTERNS} ${COMPONENTS_SPHINX_INCLUDE_PATTERNS})
    list(JOIN _docs_include_patterns "\",\"" _components_sphinx_include_patterns_json)
    set(_components_sphinx_include_patterns_json "[\"${_components_sphinx_include_patterns_json}\"]")
    file(WRITE ${_docs_config_json} "{
    \"target\": \"docs\",
    \"include_patterns\": ${_components_sphinx_include_patterns_json},
    \"components_info\": ${_components_info_json}${_integrations_info_key}
}")

    # add the generated files as dependency to cmake configure step
    set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${_docs_config_json})
    _spl_write_variant_data(${_docs_out_dir}/variant_data.json docs)

    # The component and integration runs get their files here, once every component is known
    foreach(_variant_data_component_info ${COMPONENTS_INFO} ${INTEGRATIONS_INFO})
        string(JSON _variant_data_docs_output_dir GET ${_variant_data_component_info} docs_output_dir)
        if(_variant_data_docs_output_dir)
            _spl_write_variant_data(${PROJECT_SOURCE_DIR}/${_variant_data_docs_output_dir}/variant_data.json docs)
        endif()
    endforeach()

    _spl_sphinx_build_command(_spl_sphinx_build SHAPE docs CONFIG ${_docs_config_json} OUTPUT_DIR ${_docs_html_out_dir} VARIANT_DATA ${_docs_out_dir}/variant_data.json)
    add_custom_target(
        docs
        COMMAND ${CMAKE_COMMAND} -E make_directory ${_docs_out_dir}
        COMMAND ${_spl_sphinx_build}
        BYPRODUCTS ${_docs_html_out_dir}/index.html
    )
endmacro()

# The command that runs one Sphinx build, for the variant targets and the
# per-component targets alike.
#
# SHAPE is `docs` or `reports`. COMPONENT is the component's path for the per-component builds and empty for the
# variant builds. A project adds options of its own with SPL_SPHINX_OPTIONS (variant
# builds) and SPL_SPHINX_COMPONENT_OPTIONS (per-component builds); `@SHAPE@` in
# them becomes the shape and `@COMPONENT_PATH@` the component's path, so each run
# can name a file or directory of its own, e.g. `-d;<dir>/doctrees/@COMPONENT_PATH@/@SHAPE@`.
#
# VARIANT_DATA is the run's variant data file and ROOT_DOC the docname of a component
# run's generated root page. Both reach Sphinx only when the SPL sets
# SPL_UBCODE_SELECTION_FILE (ADR 0005); without it the command is unchanged.
#
# Sphinx runs through SPL_PYTHON, like hammocking and gcov_maid, so a build uses the
# Sphinx of the environment it was configured with, whatever comes first in PATH.
function(_spl_sphinx_build_command out_var)
    cmake_parse_arguments(ARG "" "SHAPE;CONFIG;OUTPUT_DIR;COMPONENT;VARIANT_DATA;ROOT_DOC" "" ${ARGN})
    if(NOT ARG_SHAPE MATCHES "^(docs|reports)$")
        message(FATAL_ERROR "_spl_sphinx_build_command: SHAPE must be 'docs' or 'reports', not '${ARG_SHAPE}'.")
    endif()

    set(_options -E -b html)
    if(ARG_COMPONENT)
        set(_extra_options ${SPL_SPHINX_COMPONENT_OPTIONS})
    else()
        set(_extra_options ${SPL_SPHINX_OPTIONS})
    endif()
    foreach(_option IN LISTS _extra_options)
        string(REPLACE "@SHAPE@" "${ARG_SHAPE}" _option "${_option}")
        string(REPLACE "@COMPONENT_PATH@" "${ARG_COMPONENT}" _option "${_option}")
        list(APPEND _options "${_option}")
    endforeach()
    if(SPL_UBCODE_SELECTION_FILE)
        if(ARG_VARIANT_DATA)
            list(APPEND _options -D needs_variant_data_file=${ARG_VARIANT_DATA})
        endif()
        if(ARG_ROOT_DOC)
            list(APPEND _options -D root_doc=${ARG_ROOT_DOC})
        endif()
    endif()

    set(${out_var}
        ${CMAKE_COMMAND} -E env
        SPHINX_BUILD_CONFIGURATION_FILE=${ARG_CONFIG}
        AUTOCONF_JSON_FILE=${AUTOCONF_JSON}
        VARIANT=${VARIANT}
        -- ${SPL_PYTHON} -m sphinx ${_options} ${PROJECT_SOURCE_DIR} ${ARG_OUTPUT_DIR}
        PARENT_SCOPE
    )
endfunction()

# Writes the variant data file of one Sphinx run: the features of the KConfig model
# ({} without one) and build_config with the variant and the run's target (`docs` or
# `reports`), which documents read as var.build_config.* in {if} conditions.
# build_config is added to the parsed features document with string(JSON ... SET)
# instead of being concatenated as text, so a value with quotes or backslashes keeps
# the file valid JSON.
function(_spl_write_variant_data out_file target)
    if(SPL_FEATURES_JSON AND EXISTS ${SPL_FEATURES_JSON})
        file(READ ${SPL_FEATURES_JSON} _variant_data)
    else()
        set(_variant_data "{\"features\": {}}")
    endif()

    set(_build_config "{}")
    string(JSON _build_config SET "${_build_config}" variant "\"${VARIANT}\"")
    string(JSON _build_config SET "${_build_config}" target "\"${target}\"")
    string(JSON _variant_data SET "${_variant_data}" build_config "${_build_config}")

    file(WRITE ${out_file} "${_variant_data}")
    set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${out_file})
endfunction()

# The content of a component's page: its title and a toctree of its documents. The
# variant report's wrapper pages and the root pages of the component's own runs use it.
# SHAPE `docs` lists only the component's doc index; SHAPE `reports` adds the report
# pages and the source docs index the component has.
function(_spl_component_page_content out_var component_info shape)
    string(JSON _name GET ${component_info} name)
    string(JSON _long_name GET ${component_info} long_name)
    string(JSON _path GET ${component_info} path)
    string(JSON _has_reports GET ${component_info} has_reports)
    string(JSON _reports_output_dir GET ${component_info} reports_output_dir)
    string(JSON _source_docs_dir GET ${component_info} source_docs_dir)

    if(NOT _long_name STREQUAL "")
        set(_title "${_long_name}")
    else()
        set(_title "${_name}")
    endif()

    set(_content "# ${_title}

```{toctree}
:maxdepth: 2

/${_path}/doc/index
")
    if(shape STREQUAL reports)
        if(_has_reports)
            string(APPEND _content "/${_reports_output_dir}/unit_test_spec
/${_reports_output_dir}/unit_test_results
/${_reports_output_dir}/coverage
")
        endif()
        if(_source_docs_dir)
            string(APPEND _content "/${_source_docs_dir}/index
")
        endif()
    endif()
    string(APPEND _content "```
")
    set(${out_var} "${_content}" PARENT_SCOPE)
endfunction()

# Writes the root page of a component's own run (ADR 0005) into the component's binary
# dir: root_docs.md for the docs run, root_reports.md for the reports run. It lies outside
# the run output dirs, so the variant runs do not read it.
function(_spl_write_component_root_page shape component_info)
    _spl_component_page_content(_content "${component_info}" ${shape})
    set(_root_page ${CMAKE_CURRENT_BINARY_DIR}/root_${shape}.md)
    file(WRITE ${_root_page} "${_content}")
    set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${_root_page})
endfunction()

# A TOML basic string, with backslashes and double quotes escaped.
function(_spl_toml_string out_var value)
    string(REPLACE "\\" "\\\\" value "${value}")
    string(REPLACE "\"" "\\\"" value "${value}")
    set(${out_var} "\"${value}\"" PARENT_SCOPE)
endfunction()

# A TOML array of basic strings, one per line.
function(_spl_toml_string_array out_var)
    set(_array "[")
    foreach(_value IN LISTS ARGN)
        _spl_toml_string(_value "${_value}")
        string(APPEND _array "\n    ${_value},")
    endforeach()
    string(APPEND _array "\n]")
    set(${out_var} "${_array}" PARENT_SCOPE)
endfunction()

# Writes the ubCode selection of the configured build (ADR 0005) to
# ${PROJECT_SOURCE_DIR}/${SPL_UBCODE_SELECTION_FILE}, when the SPL sets the variable.
# It reads _SPL_VARIANT_REPORTS_INCLUDE_PATTERNS and _SPL_VARIANT_REPORTS_VARIANT_DATA_FILE,
# which the macro _spl_create_reports_target sets in the caller's scope, so it is called
# after that macro in the same scope (_spl_hook_end_of_configure). The document patterns are split by parser: a pattern
# that names a directory (`<p>/**`) reaches the md parser as `<p>/**/*.md` and the rst
# parser as `<p>/**/*.rst`; any other pattern reaches the parser its suffix names.
# The md parser gets the MyST extensions Sphinx gets (SplSphinx myst_enable_extensions), so
# that ubCode reads :::{if} blocks; html_admonition is left out, ubCode does not implement it.
# It appends spl-core's report_generation/ubproject.toml: its [source] table, which lets
# ubCode read the gitignored build/ dir, and spl-core's needs model.
function(_spl_write_ubcode_selection)
    if(NOT SPL_UBCODE_SELECTION_FILE)
        return()
    endif()

    set(_md_include "")
    set(_rst_include "")
    foreach(_pattern IN LISTS _SPL_VARIANT_REPORTS_INCLUDE_PATTERNS)
        # ubCode matches a pattern without a slash in every directory; anchor it at the project root.
        if(NOT _pattern MATCHES "/")
            set(_pattern "./${_pattern}")
        endif()
        if(_pattern MATCHES "/\\*\\*$")
            list(APPEND _md_include "${_pattern}/*.md")
            list(APPEND _rst_include "${_pattern}/*.rst")
        elseif(_pattern MATCHES "\\.md$")
            list(APPEND _md_include "${_pattern}")
        elseif(_pattern MATCHES "\\.rst$")
            list(APPEND _rst_include "${_pattern}")
        else()
            message(WARNING "The include pattern '${_pattern}' names neither a directory (`/**`) nor a .md or .rst file; ubCode does not read it.")
        endif()
    endforeach()
    _spl_toml_string_array(_md_include_toml ${_md_include})
    _spl_toml_string_array(_rst_include_toml ${_rst_include})

    file(RELATIVE_PATH _variant_data_file ${PROJECT_SOURCE_DIR} ${_SPL_VARIANT_REPORTS_VARIANT_DATA_FILE})
    _spl_toml_string(_variant_data_file_toml "${_variant_data_file}")

    file(READ ${SPL_CORE_PYTHON_DIRECTORY}/report_generation/ubproject.toml _spl_core_ubproject)

    file(WRITE ${PROJECT_SOURCE_DIR}/${SPL_UBCODE_SELECTION_FILE} "# Generated by spl-core at CMake configure. Do not edit it; keep it out of git.
# It selects the documents and the variant data of the configured build for ubCode.

[variants]
data_file = ${_variant_data_file_toml}

[parse.parsers.md]
flavour = \"myst\"
extensions = [\"colon_fence\", \"deflist\", \"html_image\", \"dollarmath\"]
include = ${_md_include_toml}

[parse.parsers.rst]
include = ${_rst_include_toml}

# Copied from spl-core's report_generation/ubproject.toml: [source], which lets ubCode read
# the gitignored build/ dir, and spl-core's needs model.
${_spl_core_ubproject}")
endfunction()

macro(_spl_create_reports_target)
    set(_reports_output_dir ${CMAKE_CURRENT_BINARY_DIR}/reports)
    file(RELATIVE_PATH _rel_reports_output_dir ${PROJECT_SOURCE_DIR} ${_reports_output_dir})
    set(_reports_html_output_dir ${_reports_output_dir}/html)

    # create the config.json file. This is exported as SPHINX_BUILD_CONFIGURATION_FILE env variable
    set(_reports_config_json ${_reports_output_dir}/config.json)
    list(JOIN COMPONENTS_INFO "," _components_info_json)
    set(_components_info_json "[${_components_info_json}]")
    # Only a variant with integrations gets the key, so a variant without them keeps its config.json
    set(_integrations_info_key "")
    if(INTEGRATIONS_INFO)
        list(JOIN INTEGRATIONS_INFO "," _integrations_info_json)
        set(_integrations_info_key ",\n    \"integrations_info\": [${_integrations_info_json}]")
    endif()

    # Add the variant specific rst files (e.g, coverage.rst) and the component source
    # docs (report content only) to the include patterns. The SPL's own documents
    # (SPL_PROJECT_DOCS_INCLUDE_PATTERNS) come first. _spl_write_ubcode_selection reads the same list.
    list(APPEND COMPONENTS_SPHINX_INCLUDE_PATTERNS "${_rel_reports_output_dir}/**" ${COMPONENTS_SOURCE_DOCS_INCLUDE_PATTERNS})
    set(_SPL_VARIANT_REPORTS_INCLUDE_PATTERNS ${SPL_PROJECT_DOCS_INCLUDE_PATTERNS} ${COMPONENTS_SPHINX_INCLUDE_PATTERNS})
    set(_SPL_VARIANT_REPORTS_VARIANT_DATA_FILE ${_reports_output_dir}/variant_data.json)
    list(JOIN _SPL_VARIANT_REPORTS_INCLUDE_PATTERNS "\",\"" _components_sphinx_include_patterns_json)
    set(_components_sphinx_include_patterns_json "[\"${_components_sphinx_include_patterns_json}\"]")
    file(WRITE ${_reports_config_json} "{
    \"target\": \"reports\",
    \"include_patterns\": ${_components_sphinx_include_patterns_json},
    \"reports_output_dir\": \"${_rel_reports_output_dir}\",
    \"components_info\": ${_components_info_json}${_integrations_info_key}
}")

    # Generate one wrapper page per component and integration with documentation. The PyData Sphinx
    # Theme only renders actual documents (toctree targets) as sidebar nodes, not
    # Markdown headings. A wrapper document (title + toctree) therefore makes each
    # component appear as its own collapsible node in the variant report sidebar.
    # See docs/internals/decisions/0001-report-navigation-is-jinja-driven.md.
    #
    # Remove wrapper pages from previous configurations first, so a renamed or
    # removed component does not leave an orphaned page behind that Sphinx would
    # flag as not being part of any toctree on incremental reconfigures.
    file(GLOB _stale_wrapper_pages "${_reports_output_dir}/*_index.md")
    if(_stale_wrapper_pages)
        file(REMOVE ${_stale_wrapper_pages})
    endif()

    foreach(component_info ${COMPONENTS_INFO} ${INTEGRATIONS_INFO})
        string(JSON _wrapper_has_docs GET ${component_info} has_docs)
        if(NOT _wrapper_has_docs)
            continue()
        endif()

        string(JSON _wrapper_name GET ${component_info} name)
        _spl_component_page_content(_wrapper_content "${component_info}" reports)

        set(_wrapper_file ${_reports_output_dir}/${_wrapper_name}_index.md)
        file(WRITE ${_wrapper_file} "${_wrapper_content}")
        set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${_wrapper_file})
    endforeach()

    # Every variant has the pages of the views all components, all integrations and overall, and the coverage page of earlier versions.
    # They are orphans, so an SPL whose templates do not link them gets no "not included in any toctree" warning.
    set(_coverage_rst ${_reports_output_dir}/coverage.rst)
    file(WRITE ${_coverage_rst} ":orphan:

Code Coverage
=============

`Report <coverage/index.html>`_

")
    set(_overall_coverage_rst ${_reports_output_dir}/overall_coverage.rst)
    file(WRITE ${_overall_coverage_rst} ":orphan:

Overall
=======

`Report <coverage/index.html>`_

")
    set(_overall_test_results_rst ${_reports_output_dir}/test_results.rst)
    file(WRITE ${_overall_test_results_rst} ":orphan:

Overall
=======

.. test-results:: ${CMAKE_CURRENT_BINARY_DIR}/variant-junit.xml

")
    set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${_overall_test_results_rst} ${_overall_coverage_rst})

    _spl_get_views()
    foreach(_view_title IN ITEMS Components Integrations)
        string(TOLOWER ${_view_title} _view)
        set(_view_test_results_rst ${_reports_output_dir}/${_view}_test_results.rst)
        set(_view_coverage_rst ${_reports_output_dir}/${_view}_coverage.rst)

        # test-results, not test-report: a test spec links every test case need named like it, so a need per merged
        # case would list each result twice (the same holds for the overall page above). A view without tests keeps its pages, so that links to them stay valid.
        if(_spl_${_view}_junit_xml_list)
            set(_view_test_results ".. test-results:: ${CMAKE_CURRENT_BINARY_DIR}/${_view}-junit.xml")
            set(_view_coverage "`Report <${_view}_coverage/index.html>`_")
        else()
            string(REGEX REPLACE "s$" "" _view_singular ${_view})
            set(_view_test_results "This variant has no ${_view_singular} tests.")
            set(_view_coverage "${_view_test_results}")
        endif()

        # The same title for both pages: they read well under the headings "Test Results" and "Code Coverage"
        set(_title "All ${_view_title}")
        string(REGEX REPLACE "." "=" _title_underline "${_title}")
        file(WRITE ${_view_test_results_rst} ":orphan:

${_title}
${_title_underline}

${_view_test_results}

")

        file(WRITE ${_view_coverage_rst} ":orphan:

${_title}
${_title_underline}

${_view_coverage}

")
        set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${_view_test_results_rst} ${_view_coverage_rst})
    endforeach()

    # For every component and integration we need to create specific coverage targets to make sure
    # the output files are generated in the overall variant sphinx output directory.
    foreach(component_info ${COMPONENTS_INFO} ${INTEGRATIONS_INFO})
        string(JSON component_name GET ${component_info} name)
        string(JSON component_path GET ${component_info} path)
        string(JSON component_reports_output_dir GET ${component_info} reports_output_dir)

        if(component_reports_output_dir)
            _spl_write_variant_data(${PROJECT_SOURCE_DIR}/${component_reports_output_dir}/variant_data.json reports)
            set(_variant_component_reports_out_dir reports/html/${component_reports_output_dir})
            set(_cov_out_html ${_variant_component_reports_out_dir}/coverage/index.html)
            set(_cov_out_json ${component_path}/coverage.json)
            add_custom_command(
                OUTPUT ${_cov_out_html}
                COMMAND ${GCOVR_EXE} --root ${PROJECT_SOURCE_DIR} --add-tracefile ${_cov_out_json} --html-nested --html-theme boost.blue --output ${_cov_out_html} ${GCOVR_ADDITIONAL_OPTIONS}
                DEPENDS ${_cov_out_json}
                COMMENT "Generating variant component coverage html report ${_cov_out_html} ..."
            )
            list(APPEND _components_coverage_html ${_cov_out_html})
        endif()
    endforeach()

    # The coverage report of each view. The overall one keeps its folder.
    foreach(_view IN LISTS _spl_views)
        set(_cov_out_view_html reports/html/${_rel_reports_output_dir}/${_view}_coverage/index.html)
        set(_cov_report_name ${_view})
        if(_view STREQUAL variant)
            set(_cov_out_view_html reports/html/${_rel_reports_output_dir}/coverage/index.html)
            set(_cov_report_name overall)
        endif()
        _spl_coverage_tracefile_args(_tracefile_args ${_spl_${_view}_coverage_json_list})
        add_custom_command(
            OUTPUT ${_cov_out_view_html}
            COMMAND ${GCOVR_EXE} --root ${CMAKE_SOURCE_DIR} ${_tracefile_args} --html-nested --html-theme boost.blue --output ${_cov_out_view_html}
            DEPENDS ${_spl_${_view}_coverage_json_list}
            COMMENT "Generating ${_cov_report_name} code coverage report ${_cov_out_view_html} ..."
        )
        list(APPEND _components_coverage_html ${_cov_out_view_html})

        # These files are generated by custom commands in _spl_coverage_create_overall_report()
        list(APPEND _merged_files ${_view}-junit.xml ${_view}-coverage.json)
    endforeach()

    add_custom_target(
        _components_variant_coverage_html_target
        DEPENDS ${_components_coverage_html}
    )

    # add the generated files as dependency to cmake configure step
    set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${_reports_config_json})
    _spl_write_variant_data(${_reports_output_dir}/variant_data.json reports)

    # The command passes -E to sphinx-build to make sure all files are regenerated.
    _spl_sphinx_build_command(_spl_sphinx_build SHAPE reports CONFIG ${_reports_config_json} OUTPUT_DIR ${_reports_html_output_dir} VARIANT_DATA ${_reports_output_dir}/variant_data.json)
    add_custom_target(
        reports
        ALL
        COMMAND ${CMAKE_COMMAND} -E make_directory ${_reports_output_dir}
        COMMAND ${_spl_sphinx_build}
        BYPRODUCTS ${_reports_html_output_dir}/index.html
        DEPENDS ${_merged_files} _components_variant_coverage_html_target source_docs
    )

    # reports writes every file of the other test targets. Only a variant with tests has the overall report.
    if(TARGET coverage_overall_report)
        add_dependencies(reports coverage_overall_report)
    endif()
endmacro()

macro(_spl_set_coverage_create_overall_report_is_necessary)
    set(_SPL_COVERAGE_CREATE_OVERALL_REPORT_IS_NECESSARY TRUE PARENT_SCOPE)
endmacro(_spl_set_coverage_create_overall_report_is_necessary)

set(COV_OUT_JSON coverage.json)

# Turn coverage.json files of the current build into gcovr arguments:
# --add-tracefile;<file>;--add-tracefile;<file>... A glob over the build folder would also
# read files that an earlier build left behind. Call it only when the component list is
# complete, that is at the end of the configure phase.
function(_spl_coverage_tracefile_args out_var)
    set(_args "")
    foreach(_json IN LISTS ARGN)
        list(APPEND _args --add-tracefile "${_json}")
    endforeach()
    set(${out_var} "${_args}" PARENT_SCOPE)
endfunction()

# The views of the merged test results and coverage, in _spl_views, and the files each view merges, in
# _spl_<view>_junit_xml_list and _spl_<view>_coverage_json_list. The overall view `variant` merges every test suite,
# `components` every test suite but the integrations', and `integrations` the integrations'.
# A view without tests has nothing to merge and is not listed; the overall view is always listed.
macro(_spl_get_views)
    set(_spl_views variant)
    set(_spl_variant_junit_xml_list ${GLOBAL_COMPONENTS_JUNIT_XML_LIST})
    set(_spl_variant_coverage_json_list ${GLOBAL_COMPONENTS_COVERAGE_JSON_LIST})
    set(_spl_components_junit_xml_list ${GLOBAL_COMPONENTS_JUNIT_XML_LIST})
    set(_spl_components_coverage_json_list ${GLOBAL_COMPONENTS_COVERAGE_JSON_LIST})
    set(_spl_integrations_junit_xml_list ${GLOBAL_INTEGRATIONS_JUNIT_XML_LIST})
    set(_spl_integrations_coverage_json_list ${GLOBAL_INTEGRATIONS_COVERAGE_JSON_LIST})

    if(INTEGRATIONS_INFO)
        list(REMOVE_ITEM _spl_components_junit_xml_list ${GLOBAL_INTEGRATIONS_JUNIT_XML_LIST})
        list(REMOVE_ITEM _spl_components_coverage_json_list ${GLOBAL_INTEGRATIONS_COVERAGE_JSON_LIST})
    endif()
    foreach(_spl_view IN ITEMS components integrations)
        if(_spl_${_spl_view}_junit_xml_list)
            list(APPEND _spl_views ${_spl_view})
        endif()
    endforeach()
endmacro()

function(_spl_coverage_create_overall_report)
    if(_SPL_COVERAGE_CREATE_OVERALL_REPORT_IS_NECESSARY)
        set(COV_OUT_VARIANT_HTML reports/coverage/index.html)

        # Sanitize variant name for use in test suite names (replace / with _)
        _spl_slash_to_underscore(VARIANT_SANITIZED ${VARIANT})

        _spl_coverage_tracefile_args(_tracefile_args ${GLOBAL_COMPONENTS_COVERAGE_JSON_LIST})

        # One merged coverage JSON and JUnit XML per view: variant-coverage.json and variant-junit.xml for the overall view
        _spl_get_views()
        foreach(_view IN LISTS _spl_views)
            _spl_coverage_tracefile_args(_view_tracefile_args ${_spl_${_view}_coverage_json_list})

            # Keep the text of the overall view as before integrations: variant-level
            set(_view_comment_name "${_view}-level")

            # Generate the merged coverage JSON of the view
            add_custom_command(
                OUTPUT ${_view}-coverage.json
                COMMAND ${GCOVR_EXE} --root ${CMAKE_SOURCE_DIR} ${_view_tracefile_args} --json-summary-pretty --output ${_view}-coverage.json
                DEPENDS ${_spl_${_view}_coverage_json_list}
                COMMENT "Generating ${_view_comment_name} merged coverage JSON ${_view}-coverage.json ..."
            )

            # Generate the merged JUnit XML of the view
            add_custom_command(
                OUTPUT ${_view}-junit.xml
                COMMAND junit_merger --output ${_view}-junit.xml --variant ${VARIANT_SANITIZED} --inputs ${_spl_${_view}_junit_xml_list}
                DEPENDS ${_spl_${_view}_junit_xml_list}
                COMMENT "Generating ${_view_comment_name} merged JUnit XML ${_view}-junit.xml ..."
            )
        endforeach()

        # Generate variant-level HTML coverage report
        add_custom_command(
            OUTPUT ${COV_OUT_VARIANT_HTML}
            COMMAND ${GCOVR_EXE} --root ${CMAKE_SOURCE_DIR} ${_tracefile_args} --html-nested --html-theme boost.blue --output ${COV_OUT_VARIANT_HTML}
            DEPENDS ${GLOBAL_COMPONENTS_COVERAGE_JSON_LIST}
            COMMENT "Generating overall code coverage report ${COV_OUT_VARIANT_HTML} ..."
        )

        # unittests keeps what it did before integrations: every test suite and the overall files.
        # component_tests and integration_tests write the merged files of their own view.
        set(_component_tests_depends coverage)
        if("components" IN_LIST _spl_views)
            list(APPEND _component_tests_depends components-junit.xml components-coverage.json)
        endif()
        if("integrations" IN_LIST _spl_views)
            set(_integration_tests_depends integrations-junit.xml integrations-coverage.json)
            foreach(_integration_info ${INTEGRATIONS_INFO})
                string(JSON _integration_name GET ${_integration_info} name)
                list(APPEND _integration_tests_depends ${_integration_name}_coverage)
            endforeach()
        endif()
        add_custom_target(
            unittests
            DEPENDS coverage ${COV_OUT_VARIANT_HTML} variant-coverage.json variant-junit.xml
        )
        add_custom_target(
            coverage_overall_report
            DEPENDS ${COV_OUT_VARIANT_HTML}
        )
    else(_SPL_COVERAGE_CREATE_OVERALL_REPORT_IS_NECESSARY)
        add_custom_target(unittests)
    endif(_SPL_COVERAGE_CREATE_OVERALL_REPORT_IS_NECESSARY)
    add_custom_target(component_tests DEPENDS ${_component_tests_depends})
    add_custom_target(integration_tests DEPENDS ${_integration_tests_depends})
endfunction(_spl_coverage_create_overall_report)

macro(_spl_set_test_compile_and_link_options compilerId compilerVersion)
    if(NOT ${compilerId} STREQUAL "GNU")
        message(FATAL_ERROR "Unsupported compiler: ${compilerId} ${compilerVersion}")
    endif()

    # Define list of test specific compile options for all sources
    # -ggdb: Produce debugging information to be able to set breakpoints.
    # -save-temps: save temporary files like preprocessed ones for debugging purposes
    set(TEST_COMPILE_OPTIONS -ggdb -save-temps)

    # Coverage data is only generated for the component's sources
    set(COMPONENT_TEST_COMPILE_OPTIONS --coverage ${TEST_COMPILE_OPTIONS})

    # Define list of test specific compile options for all sources
    # SPLE_UNIT_TESTING: add possibility to configure the code for unit testing
    # SPLE_TESTABLE_STATIC=: add possibility to make static functions testable and mockable
    # SPLE_TESTABLE_INLINE=: add possibility to make inline functions testable and mockable
    # static_scope_file=: add possibility to remove static from the signature (obsolete, use SPLE_TESTABLE_STATIC instead)
    set(TEST_COMPILE_DEFINITIONS
        SPLE_UNIT_TESTING
        SPLE_TESTABLE_STATIC=
        SPLE_TESTABLE_INLINE=
        static_scope_file=
    )

    set(TEST_LINK_OPTIONS -ggdb --coverage)

    if(${compilerVersion} VERSION_GREATER_EQUAL 14.2)
        # -fcondition-coverage: generate coverage data for conditionals
        list(APPEND COMPONENT_TEST_COMPILE_OPTIONS -fcondition-coverage)
        list(APPEND TEST_LINK_OPTIONS -fcondition-coverage)
        message(STATUS "Condition coverage is enabled.")
    else()
        message(STATUS "Condition coverage is not supported by this compiler version.")
    endif()
endmacro(_spl_set_test_compile_and_link_options)

macro(_spl_add_test_suite COMPONENT_NAME PROD_SRC TEST_SOURCES MOCKUP_SRC)
    _spl_set_coverage_create_overall_report_is_necessary()

    set(exe_name ${COMPONENT_NAME}_test)
    set(PROD_PARTIAL_LINK prod_partial_${COMPONENT_NAME}.obj)
    set(MOCK_SRC mockup_${COMPONENT_NAME}.cc)

    _spl_set_test_compile_and_link_options(${CMAKE_CXX_COMPILER_ID} ${CMAKE_CXX_COMPILER_VERSION})

    # Mockup sources are real code the unit test needs. They join the partial link before Hammocking runs, so their symbols are not mocked.
    # They are an object library of their own, so they get no coverage options.
    # Of the definitions they get only the interface ones (for an integration, its components'); private ones are for the target's own sources.
    set(_mockup_objects "")
    if(NOT "${MOCKUP_SRC}" STREQUAL "")
        add_library(${COMPONENT_NAME}_mockup OBJECT ${MOCKUP_SRC})
        target_compile_options(${COMPONENT_NAME}_mockup PRIVATE ${TEST_COMPILE_OPTIONS})
        target_compile_definitions(${COMPONENT_NAME}_mockup PRIVATE ${TEST_COMPILE_DEFINITIONS} "$<TARGET_PROPERTY:${COMPONENT_NAME},INTERFACE_COMPILE_DEFINITIONS>")
        target_include_directories(${COMPONENT_NAME}_mockup PRIVATE "$<TARGET_PROPERTY:${COMPONENT_NAME},INCLUDE_DIRECTORIES>")
        set(_mockup_objects "$<TARGET_OBJECTS:${COMPONENT_NAME}_mockup>")
    endif()

    add_executable(${exe_name}
        ${TEST_SOURCES}
        ${MOCK_SRC}
    )

    target_compile_options(${exe_name} PRIVATE ${TEST_COMPILE_OPTIONS})
    target_compile_definitions(${exe_name} PRIVATE ${TEST_COMPILE_DEFINITIONS})
    target_link_options(${exe_name} PRIVATE ${TEST_LINK_OPTIONS})

    target_compile_options(${COMPONENT_NAME} PRIVATE ${COMPONENT_TEST_COMPILE_OPTIONS})

    target_compile_definitions(${COMPONENT_NAME} PRIVATE ${TEST_COMPILE_DEFINITIONS})

    add_custom_command(
        OUTPUT ${PROD_PARTIAL_LINK}
        COMMAND ${CMAKE_CXX_COMPILER} -r -nostdlib -o ${PROD_PARTIAL_LINK} $<TARGET_OBJECTS:${COMPONENT_NAME}> ${_mockup_objects}
        COMMAND_EXPAND_LISTS
        VERBATIM
        DEPENDS $<TARGET_OBJECTS:${COMPONENT_NAME}> ${_mockup_objects}
    )

    set(component_inc_dirs "$<TARGET_PROPERTY:${COMPONENT_NAME},INCLUDE_DIRECTORIES>")
    set(component_comp_defs "$<TARGET_PROPERTY:${COMPONENT_NAME},COMPILE_DEFINITIONS>")
    set(_hammocking_config_arg "")
    if(DEFINED HAMMOCKING_CONFIG_FILE AND NOT "${HAMMOCKING_CONFIG_FILE}" STREQUAL "")
        set(_hammocking_config_arg "--config;${HAMMOCKING_CONFIG_FILE}")
    endif()
    add_custom_command(
        OUTPUT ${MOCK_SRC}
        BYPRODUCTS mockup_${component_name}.h
        WORKING_DIRECTORY ${CMAKE_CURRENT_LIST_DIR}
        COMMAND ${SPL_PYTHON} -m hammocking --suffix _${COMPONENT_NAME} --sources ${PROD_SRC} ${MOCKUP_SRC} --plink ${CMAKE_CURRENT_BINARY_DIR}/${PROD_PARTIAL_LINK} --outdir ${CMAKE_CURRENT_BINARY_DIR} --project-root-dir ${CMAKE_SOURCE_DIR} ${_hammocking_config_arg} "$<$<BOOL:${component_inc_dirs}>:-I$<JOIN:${component_inc_dirs},;-I>>" "$<$<BOOL:${component_comp_defs}>:-D$<JOIN:${component_comp_defs},;-D>>" ${COMPILER_SPECIFIC_INCLUDES} -x c
        COMMAND_EXPAND_LISTS
        VERBATIM
        DEPENDS
        ${PROD_PARTIAL_LINK}
    )

    # Components first defined in an integration's folder are CTest subdirectories of it.
    # Only the integration's own tests carry the label, so its results hold none of their tests.
    set(_ctest_label_args "")
    set(_test_label_properties "")
    if(_SPL_INTEGRATION)
        set(_ctest_label_args -L integration)
        set(_test_label_properties LABELS integration)
    endif()

    # Create unit test results (junit.xml)
    set(TEST_OUT_JUNIT junit.xml)
    add_custom_command(
        OUTPUT ${TEST_OUT_JUNIT}

        # Wipe all gcda files before the test executable recreates them
        COMMAND ${SPL_PYTHON} ${SPL_CORE_PYTHON_DIRECTORY}/gcov_maid/gcov_maid.py --working-dir . --wipe-all-gcda

        # Run the test executable, generate JUnit report and return 0 independent of the test result
        COMMAND ${CMAKE_CTEST_COMMAND} ${CMAKE_CTEST_ARGUMENTS} ${_ctest_label_args} --output-junit ${TEST_OUT_JUNIT} || ${CMAKE_COMMAND} -E true
        DEPENDS ${exe_name}
    )

    # Collect the generated junit.xml files for the overall report generation
    list(APPEND GLOBAL_COMPONENTS_JUNIT_XML_LIST "${CMAKE_CURRENT_BINARY_DIR}/${TEST_OUT_JUNIT}")
    set(GLOBAL_COMPONENTS_JUNIT_XML_LIST "${GLOBAL_COMPONENTS_JUNIT_XML_LIST}" PARENT_SCOPE)

    # Collect the generated coverage.json files for the overall report generation
    list(APPEND GLOBAL_COMPONENTS_COVERAGE_JSON_LIST "${CMAKE_CURRENT_BINARY_DIR}/${COV_OUT_JSON}")
    set(GLOBAL_COMPONENTS_COVERAGE_JSON_LIST "${GLOBAL_COMPONENTS_COVERAGE_JSON_LIST}" PARENT_SCOPE)

    # The results of an integration also go to the integration lists. spl_create_integration passes them to the root.
    if(_SPL_INTEGRATION)
        list(APPEND GLOBAL_INTEGRATIONS_JUNIT_XML_LIST "${CMAKE_CURRENT_BINARY_DIR}/${TEST_OUT_JUNIT}")
        list(APPEND GLOBAL_INTEGRATIONS_COVERAGE_JSON_LIST "${CMAKE_CURRENT_BINARY_DIR}/${COV_OUT_JSON}")
    endif()

    # Resolve gcovr once per test suite. CMake caches the result, so this is cheap.
    # Adding GCOVR_EXE to DEPENDS ensures coverage.json is rebuilt when gcovr is updated,
    # preventing format version mismatches in incremental builds (e.g., got 0.11 expected 0.14).
    find_program(GCOVR_EXE gcovr REQUIRED)

    # Create coverage results (coverage.json)
    add_custom_command(
        OUTPUT ${COV_OUT_JSON}

        # Wipe orphaned gcno files before gcovr searches for them
        COMMAND ${SPL_PYTHON} ${SPL_CORE_PYTHON_DIRECTORY}/gcov_maid/gcov_maid.py --working-dir . --wipe-orphaned-gcno

        # Run gcovr to generate coverage json for the component
        COMMAND ${GCOVR_EXE} --root ${CMAKE_SOURCE_DIR} --json --output ${COV_OUT_JSON} ${GCOVR_ADDITIONAL_OPTIONS} ${CMAKE_CURRENT_BINARY_DIR}
        DEPENDS ${TEST_OUT_JUNIT} ${GCOVR_EXE}
        COMMENT "Generating component ${COMPONENT_NAME} code coverage json report ${COV_OUT_JSON} ..."
    )

    # Create coverage html report
    set(COV_OUT_HTML reports/coverage/index.html)
    add_custom_command(
        OUTPUT ${COV_OUT_HTML}
        COMMAND ${GCOVR_EXE} --root ${CMAKE_SOURCE_DIR} --add-tracefile ${COV_OUT_JSON} --html-nested --html-theme boost.blue --output ${COV_OUT_HTML} ${GCOVR_ADDITIONAL_OPTIONS}
        DEPENDS ${COV_OUT_JSON}
        COMMENT "Generating component ${COMPONENT_NAME} code coverage html report ${COV_OUT_HTML} ..."
    )

    add_custom_target(
        ${COMPONENT_NAME}_coverage
        DEPENDS ${COV_OUT_HTML}
    )
    add_custom_target(
        ${COMPONENT_NAME}_tests
        DEPENDS ${COMPONENT_NAME}_coverage
    )
    # <component>_unittests stays for backward compatibility; an integration has only <name>_tests
    if(NOT _SPL_INTEGRATION)
        add_custom_target(
            ${COMPONENT_NAME}_unittests
            DEPENDS ${COMPONENT_NAME}_coverage
        )
        add_dependencies(coverage ${COMPONENT_NAME}_coverage)
    endif()

    target_link_libraries(${exe_name}
        ${COMPONENT_NAME}
        GTest::gtest_main
        GTest::gmock_main
        pthread
    )
    if(NOT "${MOCKUP_SRC}" STREQUAL "")
        target_link_libraries(${exe_name} ${COMPONENT_NAME}_mockup)
    endif()

    gtest_discover_tests(
        ${exe_name}
        PROPERTIES
        ${_test_label_properties}
        DISCOVERY_TIMEOUT 60
    )
endmacro(_spl_add_test_suite)

function(_spl_source_doc_name out_var src_file base_dir)
    # Derive a document name for a source file's generated docs from its path
    # relative to the component, so files that share a basename in different
    # sub-directories (e.g. src/foo.c and test/foo.c) do not collide.
    file(RELATIVE_PATH _rel "${base_dir}" "${src_file}")
    if(_rel MATCHES "^\\.\\.")
        # Source outside the component directory: fall back to the basename.
        get_filename_component(_rel "${src_file}" NAME)
    endif()
    set(${out_var} "${_rel}" PARENT_SCOPE)
endfunction()

function(_spl_filter_own_sources out_var base_dir sources)
    # Keep only the sources inside the component directory. IS_PREFIX compares whole
    # path segments, so a sibling like component_b is not inside component, and a
    # source on another drive is not inside it either.
    set(_own_sources "")
    foreach(_src_file IN LISTS sources)
        cmake_path(IS_PREFIX base_dir "${_src_file}" NORMALIZE _is_own)
        if(_is_own)
            list(APPEND _own_sources "${_src_file}")
        endif()
    endforeach()
    set(${out_var} "${_own_sources}" PARENT_SCOPE)
endfunction()

# clanguru can wrap each code listing it generates in Jinja `{% raw %}` and
# `{% endraw %}` lines, so that a project rendering its documents through a Jinja
# `source-read` hook, as the kickstart template's conf.py does, does not trip over
# braces in the C code. A project without such a hook turns this off; otherwise
# the two markers appear as text on every listing page.
option(SPL_SOURCE_DOCS_JINJA_RAW_TAGS "Wrap the code listings clanguru generates in Jinja raw tags" ON)

# The formatting options passed to `clanguru docs`, as this project configures them.
function(_spl_clanguru_docs_options out_var)
    set(_options --format rst)
    if(SPL_SOURCE_DOCS_JINJA_RAW_TAGS)
        list(APPEND _options --jinja-raw-tags)
    endif()
    set(${out_var} ${_options} PARENT_SCOPE)
endfunction()

macro(_spl_generate_clanguru_source_docs COMPONENT_NAME SRC_FILES HEADER_SOURCES)
    if(NOT CLANGURU_EXECUTABLE)
        find_program(CLANGURU_EXECUTABLE clanguru)
    endif()
    if(NOT CLANGURU_EXECUTABLE)
        message(FATAL_ERROR "clanguru not found. Please install clanguru to enable source documentation generation.")
        return()
    endif()

    set(_clanguru_docs_out_dir ${CMAKE_CURRENT_BINARY_DIR}/__source_docs)
    set(_clanguru_doc_outputs "")
    set(_clanguru_doc_names "")
    _spl_clanguru_docs_options(_clanguru_docs_options)
    set(_clanguru_header_source_options "")
    foreach(_header_source ${HEADER_SOURCES})
        list(APPEND _clanguru_header_source_options --header-source ${_header_source})
    endforeach()
    # Which doc comments are active depends on the variant configuration and the compile options.
    set(_clanguru_docs_depends ${CMAKE_BINARY_DIR}/compile_commands.json)
    if(EXISTS ${AUTOCONF_H})
        list(APPEND _clanguru_docs_depends ${AUTOCONF_H})
    endif()
    foreach(_src_file ${SRC_FILES})
        set(_clanguru_file_options ${_clanguru_docs_options})
        if(_src_file MATCHES "${_SPL_HEADER_FILE_REGEX}")
            list(APPEND _clanguru_file_options ${_clanguru_header_source_options})
        endif()
        _spl_source_doc_name(_src_doc_name "${_src_file}" "${CMAKE_CURRENT_SOURCE_DIR}")
        set(_doc_output ${_clanguru_docs_out_dir}/${_src_doc_name}.rst)
        get_filename_component(_doc_output_dir ${_doc_output} DIRECTORY)
        add_custom_command(
            OUTPUT ${_doc_output}
            COMMAND ${CMAKE_COMMAND} -E make_directory ${_doc_output_dir}
            COMMAND ${CLANGURU_EXECUTABLE} docs
                --source-file ${_src_file}
                --output-file ${_doc_output}
                --compilation-database ${CMAKE_BINARY_DIR}/compile_commands.json
                ${_clanguru_file_options}
            DEPENDS ${_src_file} ${_clanguru_docs_depends}
            COMMENT "Generating RST docs for ${_src_doc_name} (${COMPONENT_NAME})"
        )
        list(APPEND _clanguru_doc_outputs ${_doc_output})
        list(APPEND _clanguru_doc_names ${_src_doc_name})
    endforeach()

    if(_clanguru_doc_outputs)
        add_custom_target(
            ${COMPONENT_NAME}_source_docs
            DEPENDS ${_clanguru_doc_outputs}
        )
        add_dependencies(source_docs ${COMPONENT_NAME}_source_docs)

        # Generate an index.rst so the per-file source docs are reachable via a toctree
        # (otherwise Sphinx reports them as documents not included in any toctree). The
        # index is linked from the component's variant report wrapper page.
        set(_source_docs_index_content "Source Files
============

.. toctree::
   :maxdepth: 1

")
        foreach(_src_doc_name ${_clanguru_doc_names})
            string(APPEND _source_docs_index_content "   ${_src_doc_name}
")
        endforeach()
        file(WRITE ${_clanguru_docs_out_dir}/index.rst "${_source_docs_index_content}")

        # A renamed or removed source leaves its listing behind, and Sphinx would still read it.
        # Same configure-time cleanup as the wrapper pages in _spl_create_reports_target, but the
        # listings are build outputs, so only the stale ones are removed to avoid rerunning clanguru.
        file(GLOB_RECURSE _stale_source_docs ${_clanguru_docs_out_dir}/*.rst)
        list(REMOVE_ITEM _stale_source_docs ${_clanguru_doc_outputs} ${_clanguru_docs_out_dir}/index.rst)
        if(_stale_source_docs)
            file(REMOVE ${_stale_source_docs})
        endif()

        # Expose source_docs directory for Sphinx include patterns
        file(RELATIVE_PATH _rel_clanguru_docs_out_dir ${PROJECT_SOURCE_DIR} ${_clanguru_docs_out_dir})
        set(_COMPONENT_SOURCE_DOCS_INCLUDE_PATTERN "${_rel_clanguru_docs_out_dir}/**")
    endif()
endmacro(_spl_generate_clanguru_source_docs)

macro(spl_add_conan_requires requirement)
    list(APPEND CONAN__REQUIRES ${requirement})
endmacro(spl_add_conan_requires)

macro(spl_add_conan_build_requires requirement)
    list(APPEND CONAN__BUILD_REQUIRES ${requirement})
endmacro(spl_add_conan_build_requires)

macro(spl_add_conan_install_settings settings)
    list(APPEND CONAN_INSTALL_SETTINGS ${settings})
endmacro(spl_add_conan_install_settings)

macro(spl_run_conan)
    if(CONAN__BUILD_REQUIRES OR CONAN__REQUIRES)
        # This is the wrapper-code
        include(${SPL_CORE_CMAKE_DIRECTORY}/conan.cmake)

        # This replaces file conanfile.txt
        conan_cmake_configure(
            BUILD_REQUIRES
            ${CONAN__BUILD_REQUIRES}
            REQUIRES
            ${CONAN__REQUIRES}
            GENERATORS
            cmake_paths
            virtualrunenv
        )

        # This clones a special conan config when required
        if(DEFINED SPL_CONAN_CONFIG_URL)
            if(DEFINED SPL_CONAN_CONFIG_VERIFY_SSL)
                conan_config_install(
                    ITEM ${SPL_CONAN_CONFIG_URL}
                    VERIFY_SSL ${SPL_CONAN_CONFIG_VERIFY_SSL}
                )
            else()
                conan_config_install(
                    ITEM ${SPL_CONAN_CONFIG_URL}
                )
            endif()
        endif()

        # This replaces the call of command "conan install" on the command line
        conan_cmake_install(
            PATH_OR_REFERENCE .
            SETTINGS
            ${CONAN_INSTALL_SETTINGS}
        )
        include(${CMAKE_BINARY_DIR}/conan_paths.cmake)

        # This is the ninja hack to get paths of conan packages
        _spl_set_ninja_wrapper_as_cmake_make()
    endif()
endmacro(spl_run_conan)

macro(_spl_set_ninja_wrapper_as_cmake_make)
    set(NINJA_WRAPPER ${CMAKE_CURRENT_BINARY_DIR}/ninja_wrapper.bat)
    file(WRITE ${NINJA_WRAPPER}
        "@echo off
@call %~dp0%/activate_run.bat
@ninja %*
@call %~dp0%/deactivate_run.bat")
    set(CMAKE_MAKE_PROGRAM ${NINJA_WRAPPER} CACHE FILEPATH "Custom ninja wrapper to activate the Conan virtual environment" FORCE)
endmacro()

# deprecated
macro(add_include)
    spl_add_include(${ARGN})
endmacro()

# deprecated
macro(add_source)
    spl_add_source(${ARGN})
endmacro()

# deprecated
macro(create_component)
    spl_create_component(${ARGN})
endmacro()

macro(_spl_create_build_info_file)
    # create empty build.json file
    set(build_info_file ${CMAKE_CURRENT_BINARY_DIR}/build.json)

    # create preformatted JSON strings for each component
    # Whitespaces are needed for beautified JSON output
    list(JOIN build_info ",\n    " formatted_json_build_info)

    # add the components to the build.json file
    file(WRITE ${build_info_file} "{
    \"components\":[
    ${formatted_json_build_info}
    ]
}")
endmacro()
