# CHANGELOG


## v10.3.0 (2026-12-21)

### Features

- Declare integrations and show them in the variant report
  ([`6b97b7f`](https://github.com/avengineers/spl-core/commit/6b97b7ffe4c97976dfa24fc77fde933d4676d95b))


## v10.2.0 (2026-12-15)

### Features

- Accept header files in spl_add_source and document them with the compile options of their
  component
  ([`1ed25c8`](https://github.com/avengineers/spl-core/commit/1ed25c8add71bb2ecd500bc44437e01079efeb19))


## v10.1.2 (2026-12-09)

### Documentation

- Record that the theme layout CSS is validated against pydata-sphinx-theme 0.24
  ([`3bfa498`](https://github.com/avengineers/spl-core/commit/3bfa498e03c11072749d181d48ceff8b8eebe104))

The bound goes from <0.20 to <0.25 in this PR. The layout rules still match: the theme keeps the
  .bd-page-width, .bd-article-container and

.bd-sidebar-primary classes and the --pst-* properties, and spl_custom.css still loads after the
  theme CSS.

Checked against SPLed in its devcontainer (gate_release selftests) with theme 0.19 and 0.24: tests
  and warnings are the same, the text of all 282 report pages is the same, and the desktop layout
  measures the same. On narrow screens the navigation drawer is now 75% of the screen wide instead
  of 20rem.


## v10.1.1 (2026-12-04)

### Bug Fixes

- **deps**: Require hammocking 1.0.4 for posix header paths in mockups
  ([`efe3a65`](https://github.com/avengineers/spl-core/commit/efe3a654a14c6e685fe256716eecdfde1afb215b))

hammocking 1.0.4 writes every #include in the generated mockups with forward slashes. Before, on
  Windows, libclang joined the include folder and the header name with a backslash (SPLE-1391,
  avengineers/hammocking#99).

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>


## v10.1.0 (2026-12-02)

### Bug Fixes

- Decode quoted paths and remove a stale pr_changes.json outside a PR
  ([`4960d0b`](https://github.com/avengineers/spl-core/commit/4960d0bd3c9661e4f989e403ed4a7f2651217cd9))

Git quotes non-ASCII paths ("src/\303\274.c"), so consumers could not match them with real file
  names. CollectPRChanges now decodes them into plain UTF-8 strings. core.quotePath=false is not
  used, because the subprocess output is decoded with the locale encoding (cp1252 on Windows) and
  garbles raw UTF-8.

A build that is not a pull request now removes an existing pr_changes.json, so a shared CI workspace
  does not keep an earlier pull request's file.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>

- Run CollectPRChanges on every build
  ([`ba144cb`](https://github.com/avengineers/spl-core/commit/ba144cbb540ce51a0bfb016655249f2839b6c72a))

The executor skipped the step when only the target branch changed, so a PR build reused the
  pr_changes.json of an earlier PR with another target.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>

### Documentation

- Record that CollectPRChanges always runs and reports renames
  ([`04fa14f`](https://github.com/avengineers/spl-core/commit/04fa14f37367cfacfbc136649ed67d6e6193af40))

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>

- **adr**: Accept ADR 0005, configure writes the selected variant for ubCode
  ([`5c4551f`](https://github.com/avengineers/spl-core/commit/5c4551fa637fda888df7c4f71ea685ac9021a360))

Alexandru approved the implementation in PR #383 on 2026-11-11, which the ADR named as the condition
  for acceptance.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>

### Features

- Report renamed files in pr_changes.json
  ([`abf0bbb`](https://github.com/avengineers/spl-core/commit/abf0bbb8dfb5555bf0b23dcab3ba1d57fe4f4a59))

pr_changes.json gets renamed_files (new path -> old path), so a consumer can look up the baseline of
  a moved file under its old path. The diff now uses --name-status -M; changed_files keeps its
  content. Lines without a tab, such as git warnings merged into the output, are skipped.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>


## v10.0.1 (2026-11-24)

### Bug Fixes

- **coverage**: Read only the current build's coverage.json files in the variant reports (SPLE-2855)
  ([`69a54f8`](https://github.com/avengineers/spl-core/commit/69a54f8a705578077debc4b947f3a8ea60e517ef))

The glob read every coverage.json below the build folder, including files of moved or removed
  component folders written by an older gcovr. An incremental build after a gcovr update then failed
  with a format version error. The variant reports now take the files of the components in the
  current build.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>


## v10.0.0 (2026-11-20)

### Documentation

- Name parameterized test results by a printed description (SPLE-2814)
  ([`bb9f5b7`](https://github.com/avengineers/spl-core/commit/bb9f5b7694dbc4254e8be27ba9860010f9a314f3))

The docs promised index names (Suite/Test/0), but CTest appends the printed parameter value. A
  struct without a printer prints as raw bytes that hold memory addresses, so its test names change
  on every run. Recommend an operator<< that prints a unique description, as in the SPLED
  flight_controller example, and fix the example, which did not compile.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>

### Features

- **coverage**: Show HTML coverage reports as a browsable file tree
  ([`45a202c`](https://github.com/avengineers/spl-core/commit/45a202c331ea9daf494c5514119c8cfb4c21b1a4))

gcovr writes every HTML coverage report with --html-nested and the boost.blue theme, so the sidebar
  of each report shows the files as a folder tree. The boost theme came with gcovr 8.7, so the gcovr
  floor moves from 8.6 to 8.7.

The integration tests check the file tree in all five HTML coverage reports: per component, per
  variant, in the component report and in the variant report.

BREAKING CHANGE: gcovr 8.7 or later is required. GCOVR_ADDITIONAL_OPTIONS must not contain
  --html-details, --html-single-page or --html-static-report: gcovr rejects them together with
  --html-nested and the boost theme, and the coverage report build fails. Co-Authored-By: Claude
  Opus 5.5 <noreply@anthropic.com>

### BREAKING CHANGES

- **coverage**: Gcovr 8.7 or later is required. GCOVR_ADDITIONAL_OPTIONS must not contain
  --html-details, --html-single-page or --html-static-report: gcovr rejects them together with
  --html-nested and the boost theme, and the coverage report build fails. Co-Authored-By: Claude
  Opus 5.5 <noreply@anthropic.com>


## v9.3.0 (2026-11-12)

### Documentation

- Describe the ubCode selection in ADR 0005 and the architecture document
  ([`a880c58`](https://github.com/avengineers/spl-core/commit/a880c58cb84773e6bfc8ce10be491e70d14b4c48))

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>

- Record ADR 0005, configure writes the selected variant for ubCode
  ([`6c88c6a`](https://github.com/avengineers/spl-core/commit/6c88c6a5cba19efffde3ce933e3249674fc3ee50))

ubCode and ubc read an SPL's documentation without running Sphinx, so they see neither the variant's
  document set nor its feature values. The ADR decides that CMake configure writes both: a variant
  data file for every Sphinx run, and, when the SPL asks for it, one generated ubCode configuration
  at the project root that selects the last configured test-kit build. It amends ADR 0001 for an SPL
  that drops Jinja.

Status: proposed.

Refs: SPLE-2781

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>

### Features

- Configure writes a variant data file for every Sphinx run
  ([`c3cceca`](https://github.com/avengineers/spl-core/commit/c3ccecafae500b3e8879e5afa56f42f4b0306713))

- Configure writes the ubCode selection for the configured build
  ([`89060b1`](https://github.com/avengineers/spl-core/commit/89060b15a0c9bb72abfec68ffeebe2cc41819f3a))

- Kconfig writes the complete feature list for the variant data
  ([`71ccd60`](https://github.com/avengineers/spl-core/commit/71ccd60c5b676bc7779fc452c563404eb0cba5cf))


## v9.2.1 (2026-11-10)

### Bug Fixes

- Keep system-out of failed tests in the merged variant junit xml
  ([`051ded9`](https://github.com/avengineers/spl-core/commit/051ded9759be5dfc33f92f1141aacc450735fc77))

CTest writes the test output only to system-out, so a failed test showed nothing.


## v9.2.0 (2026-11-10)

### Bug Fixes

- Accept any sequence of artifacts in archiver register
  ([`0ecfe5d`](https://github.com/avengineers/spl-core/commit/0ecfe5d20733c243b6355e77c92e8584c24e7b3e))

- Reject archive path overrides that leave the archive, add warnings for overridden files
  ([`c37be2c`](https://github.com/avengineers/spl-core/commit/c37be2ccaffd007c94db61cbc1124fa0e9ce14eb))

### Features

- Rename file and directories in artifacts archiver
  ([`18a9611`](https://github.com/avengineers/spl-core/commit/18a961144a17ab1c1814db67333fd54b5ef13643))

### Refactoring

- Rename archive_name to archive_path_override in archiver
  ([`ca7da1d`](https://github.com/avengineers/spl-core/commit/ca7da1de980a5e7e8efd7c8893752388bba61c03))

- Use Path for archive path override in archiver
  ([`ec6d9b5`](https://github.com/avengineers/spl-core/commit/ec6d9b54c86236c697c511ebdee7171ea312d2de))

### Testing

- Add archiver test for renaming a folder via tuple override
  ([`726647a`](https://github.com/avengineers/spl-core/commit/726647a321e17f0f18db9afeff6c7f8c74604eb5))


## v9.1.2 (2026-11-05)

### Bug Fixes

- **report**: Link results by default only from test specs
  ([`5637a6a`](https://github.com/avengineers/spl-core/commit/5637a6ae07a25cc0e1f8653d241b3961b9ad8c44))

The default for `results` in ubproject.toml applied to every need, test cases included.
  links_from_match splits names on commas, so a test case whose name has a comma linked the other
  cases that share a part of it: SPLED's parametrized auto_off and flight_controller cases linked
  their siblings. A predicate now limits the default to `test` needs.

Refs SPLE-2781.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>


## v9.1.1 (2026-11-04)

### Bug Fixes

- **docs**: Run Sphinx through SPL_PYTHON, not the first sphinx-build in PATH
  ([`aab301f`](https://github.com/avengineers/spl-core/commit/aab301f938f05c1587fce1751ba9598dd9fe93cb))

The documentation targets called a bare `sphinx-build`, found in PATH at build time, while kconfig,
  hammocking and gcov_maid run through SPL_PYTHON, found at configure time. When the build
  environment puts another virtualenv first in PATH, the two disagree. In SPLED's dev container a
  worktree on spl-core 9.1 built its reports with the main checkout's sphinx-needs 8.5, which knows
  no `links_from_filter`, so every pattern spec lost its results links.

Refs: SPLE-2781

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>


## v9.1.0 (2026-11-04)

### Features

- Build reports with sphinx-needs 9 and sphinx-test-reports 3
  ([`2d7ec7b`](https://github.com/avengineers/spl-core/commit/2d7ec7b77c2c102833d2c0593c5f9646f6bf181b))

ubCode 0.37 and 0.38 read the test-report directives, needextend and needimport themselves and
  expect the configuration sphinx-needs 9 reads: variants in [variants] and the built-in dynamic
  functions such as links_from_match (9.1). spl-core capped sphinx-needs below 9 and
  sphinx-test-reports below 2, so no SPL could use either.

- sphinx-needs >=9.1,<10 and sphinx-test-reports >=3.0.1,<4. Both need Python 3.11, so spl-core
  drops Python 3.10, which reached its end of life in October 2026. - SplSphinx loads the extension
  as `sphinx_test_reports`; the old name `sphinxcontrib.test_reports` warns and stops working in
  4.0. - The shared ubproject.toml declares its link types under [needs.links] and `integrity` under
  [needs.fields], which sphinx-needs 9 and ubCode read without a deprecation warning. A build writes
  the same needs as with the old keys. - sphinx-test-reports 2.0 spells a failed result `failed`
  instead of `failure`, so the kickstart report template listed no failed cases and counted none. It
  filters on `failed` now.

A new unit test builds a report with the kickstart project's report configuration and checks the
  results links (exact and pattern titles) and the failed-cases table.

BREAKING CHANGE: spl-core needs Python >=3.11, sphinx-needs >=9.1 and sphinx-test-reports >=3.0.1.
  An SPL that copied the kickstart report template filters on 'failure' and must filter on 'failed';
  an SPL that removes "sphinxcontrib.test_reports" from SplSphinx.default_extensions must remove
  "sphinx_test_reports" instead.

Refs SPLE-2781.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>

- Link test results in ubproject.toml so that ubCode links them too
  ([`a36ab1a`](https://github.com/avengineers/spl-core/commit/a36ab1a202872a5820bc93226608938b1792b22b))

A test spec got its results links from the needs function sple_tr_link, which conf.py registers as
  the default of `results`. ubCode runs no project Python, so it showed no results at all, and
  sphinx-needs 9 warns about needs_global_options.

The shared ubproject.toml now gives `results` the default [[links_from_match('case', 'title')]], a
  sphinx-needs built-in that ubCode evaluates too: a spec links the test cases named like its title.
  A spec for several cases, such as a parametrized test, writes its own results with
  links_from_filter and a pattern; the component guide shows how.

- The kickstart conf.py no longer sets needs_functions and needs_global_options. -
  SplSphinx.default_needs_global_options is empty, so a conf.py that still assigns it builds without
  warnings and gets the new default. sple_tr_link stays, for specs that call it themselves (Sphinx
  only). - The test data's specs drop their explicit sple_tr_link calls.

BREAKING CHANGE: a test spec whose title is a pattern ending in `*` no longer links its test cases
  by default. Write `:results: [[links_from_filter("type == 'testcase' and search('^<pattern>',
  case)")]]` on it, or call sple_tr_link on it and register SplSphinx.default_needs_functions
  (Sphinx only).

Refs SPLE-2781.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>

- **docs**: Let each Sphinx run take options of its own
  ([`1af454e`](https://github.com/avengineers/spl-core/commit/1af454ef5a812daadc48359a05cf9fcf2104ffde))

SPL_SPHINX_OPTIONS adds options to the variant docs and reports builds and
  SPL_SPHINX_COMPONENT_OPTIONS to the per-component ones; @SHAPE@ and @COMPONENT_PATH@ in them are
  filled in per run, so every run can name a file of its own, such as a selection file that names
  its build directory. Two builds' reports can then be built side by side.

The four Sphinx invocations now share one function, so the variant and per-component targets cannot
  drift apart. With neither variable set the command is unchanged; the CMake unit test compares it
  element by element.

Taken from avengineers/spl-core#364 (SPLE-2781).

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>

- **docs**: Make clanguru's Jinja raw tags optional
  ([`c06a36e`](https://github.com/avengineers/spl-core/commit/c06a36e808b5d5a352992e41f044a719f1f53d30))

The source listings clanguru generates wrap their code in Jinja `{% raw %}` / `{% endraw %}` lines,
  because the kickstart template renders every document through a Jinja `source-read` hook and would
  otherwise trip over braces in C code. A project without that hook had no way to turn the markers
  off, so they rendered as text on every listing page and had to be stripped again in its conf.py.
  ubCode and ubc render no Jinja, so every project they read is such a project.

SPL_SOURCE_DOCS_JINJA_RAW_TAGS controls the flag. It defaults to ON, so existing projects build
  exactly as before.

Taken from avengineers/spl-core#364 (SPLE-2781).

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>

- **kconfig**: List every boolean symbol the feature model declares
  ([`1cb240a`](https://github.com/avengineers/spl-core/commit/1cb240a0c964366fd6442dae5cb2b9e57ea63328))

KConfig.config only holds the symbols KConfig would write out, so a boolean without a prompt that
  evaluates to n is absent from it and from every file generated from it. A consumer that needs the
  complete feature vector, for example a documentation build whose conditions name such a symbol,
  had to reach into the private kconfiglib instance to find it.

declared_boolean_symbols() returns the sorted names of every boolean the model defines, so that
  consumer can default each of them to false before applying the configured values.

Taken from avengineers/spl-core#364 (SPLE-2781).

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>

### BREAKING CHANGES

- A test spec whose title is a pattern ending in `*` no longer links its test cases by default.
  Write `:results: [[links_from_filter("type == 'testcase' and search('^<pattern>', case)")]]` on
  it, or call sple_tr_link on it and register SplSphinx.default_needs_functions (Sphinx only).


## v8.10.2 (2026-10-14)

### Bug Fixes

- **kickstart**: Pick the test build kit for all test-only targets
  ([#371](https://github.com/avengineers/spl-core/pull/371),
  [`3902962`](https://github.com/avengineers/spl-core/commit/39029620744d7d53cef9f3d4ac650507b644afd2))

build.ps1 guessed the test build kit only for targets that contain unittests, reports or
  source_docs. The component report, the docs and the coverage targets also exist only in the test
  build kit, so building them without -buildKit test failed with "ninja: error: unknown target".

Get-BuildKit now also selects test for report, docs and coverage, as a whole name or as
  <component>_<name>. A given -buildKit wins over the guess, so a production component whose name
  ends in one of these words can still be built in prod. Assert-BuildTarget asks ninja for the
  target after the configure step. When the target does not exist, the build stops with a message,
  and in prod the message suggests -buildKit test.

Fixes #371

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>


## v8.10.1 (2026-10-14)

### Bug Fixes

- **report**: Component report does not include the test and implementation traces
  ([`27d8ca7`](https://github.com/avengineers/spl-core/commit/27d8ca7088b66ac68240b565ef64218d52afb220))

Fixes #367

- **report**: Component report includes obsolete old component files
  ([`8583264`](https://github.com/avengineers/spl-core/commit/8583264a883eff581fe2605ac02c82e602d7417a))

Fixes #368


## v8.10.0 (2026-10-01)

### Features

- Add NO_FOREIGN_SOURCE_DOCS to spl_create_component
  ([`d4e96df`](https://github.com/avengineers/spl-core/commit/d4e96df87e64864051fa816e91494d6e644491f5))

A component generates its clanguru source docs from all of its sources. A component that compiles
  sources of other components, for example an integration test, therefore documents those files a
  second time. The report then contains their sphinx-needs items twice ("A need with ID ... already
  exists"), or contains them in a variant that does not have the component they belong to, where
  their links claim requirements the variant does not fulfill.

With NO_FOREIGN_SOURCE_DOCS, the component generates source docs only for the sources inside its own
  directory. The option is off by default, so existing projects are not affected: a component may
  compile its own code from outside its directory, e.g. an exported module or generated code per
  variant, and keeps documenting it.

_spl_filter_own_sources compares whole path segments with cmake_path IS_PREFIX, so a sibling
  directory that shares the component name as a prefix, or a file on another drive, is not treated
  as inside the component.

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>


## v8.9.0 (2026-09-22)

### Features

- Configure the console logger for pytest sessions
  ([#358](https://github.com/avengineers/spl-core/pull/358),
  [`a3ec490`](https://github.com/avengineers/spl-core/commit/a3ec49073e296ec904746f44d0aced505b7c007c))

Nobody configured loguru in a pytest process, so its built-in default format applied and every line
  a build streams carried the module, function and line number of the logging call. A CMake build
  writes thousands of them.

A pytest11 entry point loads the plugin because spl-core is installed, so consumers need no edit of
  their own. It defines no format: it calls setup_logger() from py_app_dev, the same function the
  please CLI uses.

Two ini options steer it from the consumer's existing pytest.ini. spl_log_code_location = true puts
  the prefix back for debugging and keeps the configured sink, so the output stays on stdout.
  spl_setup_logger = false steps aside entirely, for a project that configures loguru itself.

The guard test pins the rule this records -- an application configures logging, a library only logs
  -- across src/spl_core and the repository's own pypeline steps, which pypeline already configures.

Co-Authored-By: Claude Opus 5 (1M context) <noreply@anthropic.com>


## v8.8.0 (2026-08-21)

### Features

- **report_generation**: Enable `dollarmath` MyST extension
  ([`9f93eed`](https://github.com/avengineers/spl-core/commit/9f93eedffc9d3767cb574bb8c1f4f416229dc82f))

Add the `dollarmath` extension to enable `$...$` and `$$...$$` LaTeX math delimiter recognition in
  Markdown documents processed by Sphinx with MyST parser.


## v8.7.0 (2026-07-28)

### Features

- Add build properties to artifacts-archiver and extract tag_name from release branches/tags
  ([`16caa73`](https://github.com/avengineers/spl-core/commit/16caa73681464f5349f58f1f72525c63a03593ac))

Adds branch, tag_name, and further metadata to the generated rt_upload.json properties. For release
  branches/tags using the variant#tag syntax, the tag is extracted into tag_name while the original
  branch/tag name (including the literal '#') is preserved unchanged for the deploy path and branch
  property.

Includes a fix for the tag name extraction in build properties.


## v8.6.0 (2026-07-16)

### Bug Fixes

- **gcov_maid**: Recognize Unix .o objects when pruning orphaned gcno
  ([`7dde58d`](https://github.com/avengineers/spl-core/commit/7dde58d4a44f8f43624d1aac99120058ae5cd833))

wipe_gcno_files only checked for a sibling .obj object file. CMake names compiled objects .obj on
  Windows but .o on Unix/Linux, so on Linux every .gcno was treated as orphaned and deleted before
  gcovr ran, causing 'cannot open notes file' and 'could not infer a working directory' coverage
  failures. Now accept both .obj and .o.

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>

### Documentation

- **test_utils**: Clarify additional_args is raw passthrough to inner build tool
  ([`5a5bbc5`](https://github.com/avengineers/spl-core/commit/5a5bbc5ac480c18b6ffbad8d4e45aa87a1a1405b))

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>

### Features

- **docs**: Add release integration testing process with SPLED and update decision records
  ([`bbc7ed1`](https://github.com/avengineers/spl-core/commit/bbc7ed150bc4d5ab40fa08897f30ff437497db30))

- **test_utils**: Make SplBuild.execute platform-aware
  ([`b601357`](https://github.com/avengineers/spl-core/commit/b60135742f140dd9bf465d483fe049635f272560))

SplBuild now drives build.bat on Windows and build.sh on Linux/macOS, so consumer variant test
  suites run unchanged on every platform instead of being hard-wired to the Windows batch wrapper.

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>

### Testing

- **ci**: Add Codecov coverage upload and hard merge gate
  ([`4521ed7`](https://github.com/avengineers/spl-core/commit/4521ed7686c5668cffa4951b384450ec566ace69))

Generate coverage.xml during pytest (--cov=spl_core) and upload it plus the JUnit report to Codecov
  from the Windows test job, mirroring the sple-skills setup. Add codecov.yml enforcing coverage as
  a hard gate (informational: false): patch requires 100% coverage of changed lines, project forbids
  the overall coverage from dropping below the base commit. Map src/spl_core to the venv
  site-packages copy so Codecov attributes coverage to the source tree.

Code covered only by the subprocess-based integration tests is not measured and must be unit-tested
  or marked pragma: no cover.


## v8.5.1 (2026-07-15)

### Bug Fixes

- Resolve archive path to absolute location
  ([`91397e0`](https://github.com/avengineers/spl-core/commit/91397e02e3a3313b85f316efe773cbb458c07fec))


## v8.5.0 (2026-07-14)

### Documentation

- Explain CMake-generated report wrapper pages
  ([#332](https://github.com/avengineers/spl-core/pull/332),
  [`50f063d`](https://github.com/avengineers/spl-core/commit/50f063d093bfb2a81530f42e1bf26f9841a37acb))

Reverse ADR 0001 to Option C (per-component wrapper pages generated in common.cmake) and explain why
  they are required under the PyData Sphinx Theme. Recreate report_generation.md and wire the
  internals sub-pages into a toctree.

- Fix nested code fence; revert poetry.lock churn
  ([#332](https://github.com/avengineers/spl-core/pull/332),
  [`463d33e`](https://github.com/avengineers/spl-core/commit/463d33e88a9c2a290dc0b4199405960e40d0d8af))

Use a 4-backtick outer fence around the wrapper-page example in report_generation.md so the inner
  ```{toctree}``` block no longer terminates it early and the example renders correctly.

Revert the unrelated poetry.lock change (dropped lxml win_arm64 wheels) back to develop to keep
  platform wheel coverage intact.

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>

### Features

- Restore per-component sidebar hierarchy in variant reports
  ([#332](https://github.com/avengineers/spl-core/pull/332),
  [`5654e4a`](https://github.com/avengineers/spl-core/commit/5654e4afebbc58adbb1adb8eeb1c18b2f2de1f69))

The PyData Sphinx Theme only renders actual documents (toctree targets) as sidebar nodes, not
  Markdown headings, so the flat components page collapsed into a single "Components" node.

Generate one wrapper page per component with documentation at CMake configure time (title + toctree)
  and link them from doc/components/index.md, so each component becomes its own collapsible sidebar
  node. Nest the clanguru source docs under the component via a generated __source_docs/index and
  keep them in a reports-only include list so they are no longer documents outside any toctree.

Source doc names are derived from the component-relative path so files sharing a basename in
  different sub-directories do not collide. Stale wrapper pages from previous configurations are
  removed before regeneration, and the wrapper title falls back to the component name only when
  long_name is empty.

### Testing

- Verify report sidebar hierarchy and source doc naming
  ([#332](https://github.com/avengineers/spl-core/pull/332),
  [`a920acb`](https://github.com/avengineers/spl-core/commit/a920acb24dd0a4865f7b89eb196178b940cd5b47))

Assert wrapper pages are generated only for components with docs and that each wrapper nests the
  component doc, report pages and the source docs index. Add a CMake unit test for
  _spl_source_doc_name covering the same-basename collision case.


## v8.4.0 (2026-07-14)

### Features

- Replace py7zr with native 7z for artifact archiving and update tests
  ([`261e571`](https://github.com/avengineers/spl-core/commit/261e571ca1e169063453cb62803b34374dba6812))


## v8.3.0 (2026-07-02)

### Bug Fixes

- Use venv Python across CMake build steps and scope component traces (298)
  ([`2cf4881`](https://github.com/avengineers/spl-core/commit/2cf4881246ab6e5e1d1189737b640cf1d7cd1959))

- Route KConfig, coverage, gcov_maid and hammocking through SPL_PYTHON - Scope component needtable
  to the component via docname filter - Harden kickstart build.ps1 bootstrap loading

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>

### Documentation

- Add internals architecture docs and finalize review changes (298)
  ([`df892ab`](https://github.com/avengineers/spl-core/commit/df892ab38502a5d69b69c6c638a3750d964b364a))

- add internal architecture/decisions docs (ADRs, empty architecture/requirements folders) -
  simplify wait-for-key CI detection in build.ps1 template - update locked dependencies
  (poetry.lock)

### Features

- Upgrade to PyData Sphinx Theme 0.18 and centralize Sphinx settings (298)
  ([`6940387`](https://github.com/avengineers/spl-core/commit/6940387f0cd72926f4f5e82bfe7042773292946e))

- Add pydata-sphinx-theme 0.18; bump Sphinx, sphinx-needs, pypeline-semantic-release - Centralize
  theme, extensions, MyST and url_schemes in spl_html_settings - Add spl_theme_extension for
  CSS/logo injection and sphinx-needs dark-mode CSS - Align spl-core's own docs and kickstart
  templates with the shared theme

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>

### Testing

- Add tests for theme migration and report generation (298)
  ([`069cfe2`](https://github.com/avengineers/spl-core/commit/069cfe201323044e10edf3bd231311f7c2c6a68f))

- Unit tests for spl_html_settings, spl_sphinx, kickstart templates and theme extension CSS helpers
  - Integration checks for the PyData report build (coverage link, needs traceability)

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>


## v8.2.1 (2026-06-30)

### Bug Fixes

- Generate and load env_setup during install so tools are on PATH
  ([`8ce92d0`](https://github.com/avengineers/spl-core/commit/8ce92d0feb8d98a036ae612c4008718fcecacaa9))

- Use release bot app token for protected branch push
  ([`a25f45a`](https://github.com/avengineers/spl-core/commit/a25f45a0bc481ce2264d814b0716a6877e7f687b))


## v8.2.0 (2026-05-19)

### Features

- Replace doxysphinx/doxygen with clanguru
  ([`1cf7e3f`](https://github.com/avengineers/spl-core/commit/1cf7e3fde0440470f25419049b5e5392d0b79fcd))


## v8.1.3 (2026-04-29)

### Bug Fixes

- **deps**: Bump hammocking from 1.0.1 to 1.0.2
  ([`f1719fa`](https://github.com/avengineers/spl-core/commit/f1719fa3523c07b57f6b4c2a615e700d9b45ea51))

Co-Authored-By: Claude Sonnet 4.6 <noreply@anthropic.com>


## v8.1.2 (2026-04-15)

### Bug Fixes

- Rebuild coverage.json when gcovr is updated
  ([`80c9a9f`](https://github.com/avengineers/spl-core/commit/80c9a9f42c96b0a65b4fda1ccfcfe2c73e0af408))

Use find_program to resolve gcovr once per test suite and add the gcovr executable as a DEPENDS
  entry to the coverage.json custom command. This ensures CMake invalidates stale coverage.json
  files after a gcovr upgrade, preventing 'Wrong format version' errors in incremental builds.

All gcovr COMMAND invocations now use the resolved ${GCOVR_EXE} path for consistency.

Adds a regression test that touches the gcovr binary and verifies coverage.json is regenerated on
  the next incremental build.

Also improves documentation: - Add Code Coverage section to features/index.md - Add coverage and
  <component>_coverage targets to reference/targets.md - Document GCOVR_ADDITIONAL_OPTIONS in
  reference/variables.md - Fix typo 'Sphnix' and extend build target diagram in internals/index.md

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>


## v8.1.1 (2026-04-09)

### Bug Fixes

- Update semantic release
  ([`a39d24d`](https://github.com/avengineers/spl-core/commit/a39d24d71f618ff2aec173227a56e921ddb267e7))


## v8.1.0 (2026-04-07)

### Features

- Add HAMMOCKING_CONFIG_FILE and --project-root-dir support
  ([`11328cd`](https://github.com/avengineers/spl-core/commit/11328cd11ec17789ea11d83028620ed473c42c95))

- Update hammocking dependency to >=0.11 which introduces --config and --project-root-dir CLI
  options - Always pass --project-root-dir to hammocking so that ignore_symbols_outside_project
  (default true in >=0.11) filters symbols correctly relative to the SPL project root - Add
  HAMMOCKING_CONFIG_FILE CMake variable to optionally forward an ini config file via --config for
  per-project mock configuration - Add integration tests for both new hammocking arguments -
  Document new CMake variables in getting_started guide

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>


## v8.0.0 (2026-03-16)

### Bug Fixes

- Add changes according to review
  ([`bfd6e2d`](https://github.com/avengineers/spl-core/commit/bfd6e2d966a5181c09a4aa74ed3c258070135676))

### Features

- Refactor report generation
  ([`4b9343d`](https://github.com/avengineers/spl-core/commit/4b9343df5895c4359c4bc2244f5971f06cdcee6a))

- Update sphinx-needs
  ([`c34c2eb`](https://github.com/avengineers/spl-core/commit/c34c2eb8f1d96e875213f5798a7e097aeef37d89))


## v7.17.1 (2026-03-09)

### Bug Fixes

- Update poetry lock
  ([`93ceffb`](https://github.com/avengineers/spl-core/commit/93ceffba6ff3ba6ac0c3dd4e09dec2d277f72a5b))


## v7.17.0 (2026-03-04)

### Features

- Add extra arguments for doxysphinx build
  ([`bd409c1`](https://github.com/avengineers/spl-core/commit/bd409c179e6cb582636f6871abf0bd854bd10063))


## v7.16.0 (2026-02-10)

### Features

- Implement variant-level merged test results generation
  ([`64df00b`](https://github.com/avengineers/spl-core/commit/64df00b5020845cec842f5b73584b75e74729807))


## v7.15.0 (2026-02-06)

### Features

- Update VSCode extensions recommendations
  ([`c8e06c0`](https://github.com/avengineers/spl-core/commit/c8e06c07e5eaee8d441e3c439fb5e92d4f859bce))


## v7.14.0 (2026-01-26)

### Features

- Add artifacts.json metadata support to ArtifactsArchiver
  ([`4b1c3a9`](https://github.com/avengineers/spl-core/commit/4b1c3a9de229c8f45813a6ea4b49c3275f7508dc))


## v7.13.0 (2025-11-13)

### Features

- Add retention period property
  ([`13f7699`](https://github.com/avengineers/spl-core/commit/13f7699047071da6fc7948feca67a94c1b258ad8))


## v7.12.1 (2025-11-11)

### Bug Fixes

- Bugfix in collect_pr_changes
  ([`f453b50`](https://github.com/avengineers/spl-core/commit/f453b50887569341d5d58883c87739416e5f1d9b))


## v7.12.0 (2025-11-07)

### Features

- Add reports paths in docs
  ([`5eaff6b`](https://github.com/avengineers/spl-core/commit/5eaff6b2a965b2eb9d1e0a025cfa1881e5f28b63))


## v7.11.2 (2025-11-03)

### Bug Fixes

- Increase GTest discovery timeout
  ([`f05bbca`](https://github.com/avengineers/spl-core/commit/f05bbca1d21c6b2b4bb00a29e628533dcf3cd722))


## v7.11.1 (2025-10-07)

### Bug Fixes

- Cmake variant configuration
  ([`7720476`](https://github.com/avengineers/spl-core/commit/772047627d3e0eae9fa4074d8885f01c484925a8))


## v7.11.0 (2025-09-03)

### Features

- Support archiving in quality checks
  ([`e84c4a7`](https://github.com/avengineers/spl-core/commit/e84c4a734bfa7c77cdc6ca171c28931475bc3d50))


## v7.10.0 (2025-08-27)

### Features

- Add component to multiple executables
  ([`fbaeae1`](https://github.com/avengineers/spl-core/commit/fbaeae156fdc883fc1d5145e2150d66f4258cebb))


## v7.9.0 (2025-08-27)

### Features

- Add support for compiler specific includes for hammocking
  ([`4db6356`](https://github.com/avengineers/spl-core/commit/4db63567a251531b9b1b9aa069b14830d9c3ba69))


## v7.8.0 (2025-08-25)

### Features

- Add a step to collect changes from a pr
  ([`dc5767c`](https://github.com/avengineers/spl-core/commit/dc5767c963d129f3dba1452cb9af0daea481fecd))


## v7.7.0 (2025-08-12)

### Features

- Replace CommandLineExecutor usage with py-app-dev's SubprocessExecutor
  ([`cfd4754`](https://github.com/avengineers/spl-core/commit/cfd47545095d90ce13f9b4fed72a97fe2dd13fd2))


## v7.6.1 (2025-08-08)

### Bug Fixes

- Handle invalid characters in command line output
  ([`354eb2f`](https://github.com/avengineers/spl-core/commit/354eb2fee2945f643d27ff04b9ebdd7ae7c9f3c0))


## v7.6.0 (2025-08-05)

### Features

- Add archive artifacts collection
  ([`3654068`](https://github.com/avengineers/spl-core/commit/365406811732eca6a5b4a2865aa710e37dec421e))


## v7.5.1 (2025-08-01)

### Bug Fixes

- Release job
  ([`9792b6f`](https://github.com/avengineers/spl-core/commit/9792b6fe3feabb82b80e415b549b88c8c951bb0d))


## v7.5.0 (2025-08-01)

### Features

- Splbuild provides interfaces for build artifacts
  ([`cc2dcdf`](https://github.com/avengineers/spl-core/commit/cc2dcdfdd815bfce5d7319aea674466131c6d1d0))

### Refactoring

- Enhance SplBuild class to support clean quality gate checks
  ([`47a696e`](https://github.com/avengineers/spl-core/commit/47a696ec2c566153e62919a79fe1f4c12e87caee))


## v7.4.0 (2025-06-24)

### Bug Fixes

- Bootstrap fails due to pip-system-certs incompatible version
  ([`296160f`](https://github.com/avengineers/spl-core/commit/296160fe7d1beeb2e29cc6de9e4026cd2dcc804d))

- Checkout target branch in pull request instead of pr branch
  ([`22c757c`](https://github.com/avengineers/spl-core/commit/22c757c59c7d1edbd866f450a20daef038d35c6f))

- Components without tests are automatically build
  ([`c538e8f`](https://github.com/avengineers/spl-core/commit/c538e8f7b911bd5986a8d593bff5b556a2177547))

### Features

- Add support for header only components
  ([`79a75bb`](https://github.com/avengineers/spl-core/commit/79a75bb0cd17979be5f60f4b113fcd683d07fc64))

- Support docs for components with index.md
  ([`7e2f35f`](https://github.com/avengineers/spl-core/commit/7e2f35f9ebc19135536c60ed383fa8f5a258376a))


## v7.3.2 (2025-06-17)

### Bug Fixes

- Update to latest hammocking 0.8.0
  ([`46ec4f8`](https://github.com/avengineers/spl-core/commit/46ec4f8cb6f7b1d9ad445e4e4ef37253326d013f))


## v7.3.1 (2025-06-03)

### Bug Fixes

- Provided directories are missing for build kit test
  ([`8240698`](https://github.com/avengineers/spl-core/commit/82406981ff91e340bacd74331499d5b5c82091de))


## v7.3.0 (2025-06-03)

### Features

- Add support for component provided and required interfaces
  ([`3396f08`](https://github.com/avengineers/spl-core/commit/3396f0831ff852005ad22a374695bc84b24a3374))


## v7.2.6 (2025-05-26)

### Bug Fixes

- Change path to spl.cmake
  ([`03ab693`](https://github.com/avengineers/spl-core/commit/03ab69356553eea87f931bb699f6100684b17947))


## v7.2.5 (2025-05-14)

### Bug Fixes

- Update to latest hammocking 6.0
  ([`2ba4f40`](https://github.com/avengineers/spl-core/commit/2ba4f40a1582e338f679a95ff4d3ecd421855d1f))


## v7.2.4 (2025-04-25)

### Bug Fixes

- Update googletest version to 1.16.0
  ([`2fc62f0`](https://github.com/avengineers/spl-core/commit/2fc62f084ba1030796c3c47bd19bc915ea5315c0))


## v7.2.3 (2025-04-25)

### Bug Fixes

- Use bootstrap 1.17.0 to fix pipenv trouble on Windows 2022 runner image
  ([#188](https://github.com/avengineers/spl-core/pull/188),
  [`45c30b1`](https://github.com/avengineers/spl-core/commit/45c30b1106db7f0866ddab619b9958599ecb1748))


## v7.2.2 (2025-04-11)

### Bug Fixes

- Change CMAKE_BUILD_TYPE to BUILD_TYPE
  ([`88e0668`](https://github.com/avengineers/spl-core/commit/88e0668fde3527b3b89d36ca380fefd042d1c318))

Automatically generated by python-semantic-release


## v7.2.1 (2025-04-10)

### Bug Fixes

- Dependabot security finding
  ([`ad2e7e7`](https://github.com/avengineers/spl-core/commit/ad2e7e72450b737f431d83d30fb84aab7f90861e))

remove black dependency and reformat with ruff


## v7.2.0 (2025-04-09)

### Bug Fixes

- Add condition coverage options only when supported by CXX compiler
  ([#177](https://github.com/avengineers/spl-core/pull/177),
  [`631cfb1`](https://github.com/avengineers/spl-core/commit/631cfb14a695e46b0860cff2fdb75a3514793cf0))

### Features

- Update dependencies ([#177](https://github.com/avengineers/spl-core/pull/177),
  [`9823a8f`](https://github.com/avengineers/spl-core/commit/9823a8fe18e399bd5965fa7461cd3724dd8d6bd6))


## v7.1.0 (2025-03-31)

### Features

- Support build types
  ([`b5e702b`](https://github.com/avengineers/spl-core/commit/b5e702bbee6cd0d2de61eb1e2efa548aae2e9811))


## v7.0.0 (2025-03-24)

### Features

- Use gcc14 condition coverage feature
  ([`fe33477`](https://github.com/avengineers/spl-core/commit/fe3347797dba1ee6ee96e1eb575334f4054001ba))


## v6.5.0 (2025-03-14)

### Features

- Move KConfig to src/spl_core/config
  ([`1a514ae`](https://github.com/avengineers/spl-core/commit/1a514ae30bcbe6b5c11fdd3bce2937d89e07adb3))


## v6.4.1 (2025-03-11)

### Bug Fixes

- Hammocking does not fail when nm fails
  ([`6d4cf70`](https://github.com/avengineers/spl-core/commit/6d4cf7094f7ea6190437ed82331f4c57c1ea2e42))


## v6.4.0 (2025-03-07)

### Documentation

- Update variant documentation
  ([`980bee1`](https://github.com/avengineers/spl-core/commit/980bee1315ac6789e41e1c286cc190b56a361efa))

### Features

- Move cmake files into src/spl_core
  ([`9f89f09`](https://github.com/avengineers/spl-core/commit/9f89f0971bddd1ef75174d7fc6b66fc7d4d005dc))


## v6.3.1 (2025-01-15)

### Bug Fixes

- Test suite creation ignores additional test sources
  ([`ec98319`](https://github.com/avengineers/spl-core/commit/ec98319eb69a1680edc6c558da7a0dc555111bd1))


## v6.3.0 (2025-01-15)

### Bug Fixes

- Semantic release sets the release flag even when noop option is used
  ([`0d22bf3`](https://github.com/avengineers/spl-core/commit/0d22bf3c8cc1addea34986b74fddb7e24395111a))

### Features

- Checkout target branch when given
  ([`94ee842`](https://github.com/avengineers/spl-core/commit/94ee842d0dda7c62c1254dd7eb52958a0d620d97))


## v6.2.0 (2024-12-20)

### Features

- Add marker to base test runner
  ([`0b69db3`](https://github.com/avengineers/spl-core/commit/0b69db37069ba11cf9520942b8c0d4859714953f))


## v6.1.1 (2024-12-03)

### Bug Fixes

- Make disabling of inline and static functions configurable
  ([`ccfeeec`](https://github.com/avengineers/spl-core/commit/ccfeeeca495d867848368e8ee583f0f966048eba))


## v6.1.0 (2024-11-28)

### Features

- Add support for absolute paths to spl_add_named_component()
  ([`d4e3578`](https://github.com/avengineers/spl-core/commit/d4e35782f2149ce948d242975e2b013bb0aa126c))


## v6.0.0 (2024-10-30)

### Features

- Add spl_add_external_component()
  ([`b71e4f7`](https://github.com/avengineers/spl-core/commit/b71e4f75cbfa9f7897d8aadcadc2d5941949f496))

- Add spl_add_named_component()
  ([`7614a2e`](https://github.com/avengineers/spl-core/commit/7614a2edf829e17999c4632fceb1cbdbcb3c31d5))

- Support components without sources
  ([`a81f5e8`](https://github.com/avengineers/spl-core/commit/a81f5e88f81f97218dd39ed28a764714211f76f8))


## v5.0.0 (2024-09-23)

### Features

- Disable inlining and keep inline function in build kit "test"
  ([#156](https://github.com/avengineers/spl-core/pull/156),
  [`5ec41e2`](https://github.com/avengineers/spl-core/commit/5ec41e2370a366217e880a43c8ef4f843836ac30))


## v4.6.1 (2024-08-14)

### Bug Fixes

- Create build info by default
  ([`aa275c4`](https://github.com/avengineers/spl-core/commit/aa275c4468cb5081956f38301de7be3ecac57b78))


## v4.6.0 (2024-08-13)

### Features

- Create build.json with component info
  ([`0e35f94`](https://github.com/avengineers/spl-core/commit/0e35f94a347e8b08acd9ceb2228d3a233eaf2d46))


## v4.5.0 (2024-08-01)

### Documentation

- Include readme + changelog
  ([`11764cd`](https://github.com/avengineers/spl-core/commit/11764cdd903cafb2aa6b23b6cc1a4cd9175a5762))

### Features

- Update deps, hammocking 0.3.0
  ([`55fbe74`](https://github.com/avengineers/spl-core/commit/55fbe74f2a1b5045c76fba512a9578c1e1f5d287))


## v4.4.1 (2024-05-13)

### Bug Fixes

- Solve exception with CommandLineExecutor
  ([`3a1f6d0`](https://github.com/avengineers/spl-core/commit/3a1f6d0bf0096f3296a19f567c6acefe152d712e))


## v4.4.0 (2024-04-30)

### Documentation

- Update readme and example project generation
  ([`c19e220`](https://github.com/avengineers/spl-core/commit/c19e22052e9f8ecd9a15b0af16a8c4bb6d0f6f92))

### Features

- Add linker config to model file
  ([`eb06294`](https://github.com/avengineers/spl-core/commit/eb06294a3e28c2981a2165d352f505051ec61493))


## v4.3.0 (2024-04-30)

### Features

- Create please script
  ([`46f57fa`](https://github.com/avengineers/spl-core/commit/46f57faa01a7525aa8cc7775b3152ccfa25ddb8b))


## v4.2.0 (2024-04-29)

### Documentation

- Generate project using the init command
  ([`e75c02e`](https://github.com/avengineers/spl-core/commit/e75c02e383cf534358387ac8e8960b948b70cb13))

### Features

- Add command to kickstart new project
  ([`375fb05`](https://github.com/avengineers/spl-core/commit/375fb050c3c993eb5f0a1ec6f8888d77e57b5c83))


## v4.1.2 (2024-04-18)

### Bug Fixes

- Add creation of artifacts to spl_build
  ([`e4f3d17`](https://github.com/avengineers/spl-core/commit/e4f3d17d363a5219250bed4d3ff073cb2da89b5c))


## v4.1.1 (2024-04-17)

### Bug Fixes

- Adapt artifacts pathes
  ([`9a5d9fe`](https://github.com/avengineers/spl-core/commit/9a5d9fec04c08c82a55200dce2b818a229724fa9))

### Documentation

- Update SPLE glossary with latest workshop outcome
  ([`c1e51db`](https://github.com/avengineers/spl-core/commit/c1e51db995b393faa353eabf050d27c0310ea6b9))


## v4.1.0 (2024-04-15)

### Bug Fixes

- Add spl_core as dep of created projects
  ([`0ad3bd3`](https://github.com/avengineers/spl-core/commit/0ad3bd37b6b2f8504895e9254fe46f3523bb7b23))

### Features

- Add testrunner classes
  ([`e6f1142`](https://github.com/avengineers/spl-core/commit/e6f114236f5e19576cb65f18d0277a5139310f5a))


## v4.0.0 (2024-04-02)

### Features

- Convert to python package
  ([`2b7f0d8`](https://github.com/avengineers/spl-core/commit/2b7f0d87f37e6832c32734e68aad529318d25821))


## v3.16.0 (2024-02-02)

### Features

- Component library type is configurable
  ([`c3bd911`](https://github.com/avengineers/spl-core/commit/c3bd911b227600489ca0df6a8d4037a0f361021d))


## v3.15.0 (2024-01-09)

### Documentation

- Describe spl features and cmake targets
  ([`83c2956`](https://github.com/avengineers/spl-core/commit/83c2956f17a151b61cf0e3fdf1c3e91786bd2235))

### Features

- Add coverage and doxygen to variant report
  ([`f5806d4`](https://github.com/avengineers/spl-core/commit/f5806d4d9445741e182bc695e49da151fba63300))

- Add creation of variant docs
  ([`3e9415e`](https://github.com/avengineers/spl-core/commit/3e9415e804949d1099d2b45036310d8df98593bb))

backup

- Add variant reports target
  ([`91ce7c7`](https://github.com/avengineers/spl-core/commit/91ce7c7c3c45520a7446397b2df1bb8fa483d7fc))

- We need generated rst files for every component
  ([`b00d65f`](https://github.com/avengineers/spl-core/commit/b00d65f7ed12c0c99e0836dbbc714193c54995f3))


## v3.14.0 (2024-01-02)

### Documentation

- Add changelog to documentation
  ([`13431d5`](https://github.com/avengineers/spl-core/commit/13431d569965c02ca8354c44c1cff79a79b7d314))

### Features

- Provide list of productive sources ([#112](https://github.com/avengineers/spl-core/pull/112),
  [`ef4c6eb`](https://github.com/avengineers/spl-core/commit/ef4c6ebd654c23bc174bfb75cc064144ee115949))

Co-authored-by: Kobagapu, Akshit (RDS-RM) <Akshit.Kobagapu@marquardt.com>


## v3.13.1 (2023-12-04)

### Bug Fixes

- Wrong overall coverage report dependencies
  ([`399f166`](https://github.com/avengineers/spl-core/commit/399f166df83cd3d08df88d885e88ac3845b902d7))


## v3.13.0 (2023-12-01)

### Features

- Add explicit target for the coverage report
  ([`f917706`](https://github.com/avengineers/spl-core/commit/f9177061d518ad53b087af29111c8fcfa3d77643))


## v3.12.0 (2023-11-30)

### Documentation

- How to create a new component
  ([`616c802`](https://github.com/avengineers/spl-core/commit/616c8026c25bcd8b9ad9e9d500a139b31f563aee))

### Features

- From legacy to configurable component
  ([`478d4b3`](https://github.com/avengineers/spl-core/commit/478d4b32e6ae6a045717c440950e3c476e8e613c))


## v3.11.3 (2023-11-22)

### Bug Fixes

- Gcovr needs binary dir as last parameter
  ([`7166438`](https://github.com/avengineers/spl-core/commit/71664388bafcf1c16b4976b6cf7ac03fafd8bf5e))


## v3.11.2 (2023-11-22)

### Bug Fixes

- Handling of obsolete coverage data and notes files
  ([`8b3f510`](https://github.com/avengineers/spl-core/commit/8b3f510a19ca02418991a56a1b3f732a1e1b25c0))


## v3.11.1 (2023-11-16)

### Bug Fixes

- Coverage report is empty
  ([`fb44eae`](https://github.com/avengineers/spl-core/commit/fb44eae1d8427259c455ac3fbd86f01c1cb1b856))


## v3.11.0 (2023-11-08)

### Features

- Add release workflow step and semver config
  ([`4c35494`](https://github.com/avengineers/spl-core/commit/4c3549458edb997f34463da8b7f72c7b6c801b31))


## v3.10.1 (2023-10-27)

### Bug Fixes

- All components are compiled for buildkit test
  ([`de81e79`](https://github.com/avengineers/spl-core/commit/de81e79dd8154a40f17cab055dff51ed8a980ff2))

### Documentation

- Add copy button to code blocks
  ([`7c8ecc1`](https://github.com/avengineers/spl-core/commit/7c8ecc19fe6a041bdf50c016b64ecb689b26671b))

- Add generate example project tutorial
  ([`dfc2fe6`](https://github.com/avengineers/spl-core/commit/dfc2fe63eb21f6c52cfe5e7e2f553c81a3aff714))

- Add hello world step by step tutorial
  ([`9d96033`](https://github.com/avengineers/spl-core/commit/9d96033531973d6d1f2bd2a8953a13e4b40d070e))

- Describe python and scoop deps
  ([`ad0d15a`](https://github.com/avengineers/spl-core/commit/ad0d15a37da56e84bd04514c9348d0661e086516))

- Describe the build script
  ([`1aee9fe`](https://github.com/avengineers/spl-core/commit/1aee9fe184111b82a42905911f32e59f4e2bf61b))

- Explain main spl concepts
  ([`ae0dd91`](https://github.com/avengineers/spl-core/commit/ae0dd917ab6b360840a2d2a8a9ee6c2450344a3e))


## v3.10.0 (2023-10-18)


## v3.9.0 (2023-10-16)


## v3.8.0 (2023-10-16)


## v3.7.0 (2023-10-12)

### Features

- Gcovr output is a report, too
  ([`5821b57`](https://github.com/avengineers/spl-core/commit/5821b57829af5bc09d502e9612a991f31ad8585a))


## v3.6.0 (2023-10-12)

### Features

- Robust report creation by removal of html and doxygen output before calling sphinx
  ([`81d3ff1`](https://github.com/avengineers/spl-core/commit/81d3ff1b5d7c63b8177f56c60ddd06596b8eab53))


## v3.5.0 (2023-10-11)


## v3.4.0 (2023-10-11)


## v3.3.0 (2023-10-10)


## v3.2.0 (2023-10-05)


## v3.1.0 (2023-09-28)


## v3.0.0 (2023-09-12)


## v2.9.1 (2023-09-06)


## v2.9.0 (2023-08-15)


## v2.8.0 (2023-08-11)


## v2.7.1 (2023-08-08)


## v2.7.0 (2023-08-03)


## v2.6.2 (2023-08-03)


## v2.6.1 (2023-08-03)


## v2.6.0 (2023-08-03)


## v2.5.0 (2023-08-02)


## v2.4.0 (2023-07-21)


## v2.3.2 (2023-07-19)


## v2.3.1 (2023-07-19)


## v2.3.0 (2023-07-17)


## v2.2.0 (2023-07-10)


## v2.1.0 (2023-07-06)


## v2.0.0 (2023-06-28)


## v1.11.0 (2023-06-22)


## v1.10.0 (2023-06-19)


## v1.9.0 (2023-05-10)


## v1.8.2 (2023-03-28)


## v1.8.1 (2023-03-17)


## v1.8.0 (2023-02-23)


## v1.7.0 (2023-02-16)


## v1.6.3 (2023-01-30)


## v1.6.2 (2023-01-30)


## v1.6.0 (2023-01-09)


## v1.5.0 (2023-01-04)


## v1.4.0 (2022-12-22)


## v1.3.0 (2022-11-24)


## v1.1.9 (2022-11-14)


## v1.1.8 (2022-11-03)


## v1.1.7 (2022-09-29)


## v1.1.6 (2022-09-21)


## v1.1.5 (2022-09-08)


## v1.1.4 (2022-09-07)


## v1.1.1 (2022-09-01)


## v1.1.0 (2022-08-30)


## v1.0.10 (2022-08-25)


## v1.0.9 (2022-08-25)


## v1.0.8 (2022-08-25)


## v1.0.7 (2022-08-25)


## v1.0.6 (2022-08-25)


## v1.0.5 (2022-08-25)


## v1.0.4 (2022-08-25)

### Bug Fixes

- In case the repo url changes it needs to update it too during install. instead of pull always a
  fresh shallow clone
  ([`3cc36ed`](https://github.com/avengineers/spl-core/commit/3cc36ed9e702afc474af62602911e3a00208b8bb))


## v1.0.3 (2022-08-25)


## v1.0.2 (2022-08-25)


## v1.0.1 (2022-08-24)


## v1.0.0 (2022-08-24)


## v0.2.4 (2022-08-24)


## v0.2.3 (2022-08-24)


## v0.2.2 (2022-08-24)

### Bug Fixes

- Use spl-core/ as directory rather than spl/
  ([`8002f00`](https://github.com/avengineers/spl-core/commit/8002f00a177374e7ebaa236aa5ef245cb529ac0b))


## v0.2.1 (2022-08-24)


## v0.2.0 (2022-08-24)


## v0.1.0 (2022-08-23)
