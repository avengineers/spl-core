import json
import re
import shutil
import subprocess
from pathlib import Path
from typing import Any

import pytest
from bs4 import BeautifulSoup
from junitparser import Error, Failure, JUnitXml, TestCase

from tests.utils import PAGE_TITLES, SplProjectIntegrationTestBase, assert_index_toctrees, assert_overall_coverage_page_links_report, assert_view_pages_are_orphans, page_title

VARIANT = "IntegrationVariant"
NO_INTEGRATION_VARIANT = "NoIntegrationVariant"
SPELLING_VARIANT = "SpellingVariant"
NO_TEST_SOURCE_VARIANT = "NoTestSourceVariant"
NAME_CLASH_VARIANT = "NameClashVariant"
OUTSIDE_VARIANT = "OutsideVariant"
INTEGRATION_AB = "test/integration_ab"
INTEGRATION_B = "test/integration_b"
INTEGRATIONS = [INTEGRATION_AB, INTEGRATION_B]
VIEW_PAGES = ["components_test_results", "components_coverage", "integrations_test_results", "integrations_coverage"]
def _name(path: str) -> str:
    return path.replace("/", "_")


@pytest.mark.integration
class TestIntegrations(SplProjectIntegrationTestBase):
    def _build(self, variant: str, target: str, build_kit: str = "test") -> Path:
        result = self.spl_project.build(variant, target, build_kit)
        assert result is not None and result.returncode == 0, f"Building {target} of {variant} in the {build_kit} kit shall not fail."
        return self.spl_project.artifacts.get_build_dir(variant, build_kit)

    def _reports_html_dir(self, build_dir: Path) -> Path:
        return build_dir / "reports/html" / build_dir.relative_to(self.spl_project.artifacts.project_root_dir)

    @staticmethod
    def _config(build_dir: Path) -> dict[str, Any]:
        return json.loads((build_dir / "reports/config.json").read_text(encoding="utf-8"))

    @staticmethod
    def _test_cases(junit_xml: Path) -> list[TestCase]:
        assert junit_xml.exists(), f"{junit_xml} not found"
        root = JUnitXml.fromfile(str(junit_xml))
        suites = list(root) if isinstance(root, JUnitXml) else [root]
        return [case for suite in suites for case in suite]

    @classmethod
    def _assert_tests_passed(cls, junit_xml: Path) -> list[TestCase]:
        test_cases = cls._test_cases(junit_xml)
        assert test_cases, f"{junit_xml} has no tests"
        failed = [case.name for case in test_cases if any(isinstance(result, (Failure, Error)) for result in case.result)]
        assert not failed, f"Tests failed in {junit_xml}: {failed}"
        return test_cases

    @staticmethod
    def _coverage_files(coverage_json: Path) -> set[str]:
        """The files of a gcovr JSON or JSON summary file."""
        assert coverage_json.exists(), f"{coverage_json} not found"
        # The two formats may spell the same path differently, so keep the part from the component folder on.
        paths = [(entry.get("file") or entry["filename"]).replace("\\", "/") for entry in json.loads(coverage_json.read_text(encoding="utf-8"))["files"]]
        return {match.group(1) if (match := re.search(r"((?:src|test)/(?:int_|integration_)[^/]*/.*)$", path)) else path for path in paths}

    @classmethod
    def _assert_lists_file(cls, coverage_json: Path, suffix: str, listed: bool) -> None:
        files = cls._coverage_files(coverage_json)
        assert any(file.endswith(suffix) for file in files) == listed, f"{suffix} {'shall' if listed else 'shall not'} be in {coverage_json}: {sorted(files)}"

    @staticmethod
    def _assert_declares(mockup_header: Path, functions: list[str], declared: bool) -> None:
        assert mockup_header.exists(), f"{mockup_header} not found"
        content = mockup_header.read_text(encoding="utf-8")
        for function in functions:
            assert bool(re.search(rf"\b{function}\b", content)) == declared, f"{function} {'shall' if declared else 'shall not'} be in {mockup_header}"

    @staticmethod
    def _uncovered_lines(coverage_json: Path, suffix: str) -> list[int]:
        for entry in json.loads(coverage_json.read_text(encoding="utf-8"))["files"]:
            if entry["file"].endswith(suffix):
                return [line["line_number"] for line in entry["lines"] if line["count"] == 0 and not line.get("gcovr/noncode")]
        raise AssertionError(f"{suffix} not in {coverage_json}")

    @staticmethod
    def _ninja_targets(build_dir: Path, env: dict[str, str], variant: str) -> set[str]:
        """The build targets without the variant name and without CMake's own files (they appear only after a repeated configure)."""
        ninja = shutil.which("ninja", path=env["PATH"])
        assert ninja, "ninja not found"
        output = subprocess.run([ninja, "-t", "targets", "all"], cwd=build_dir, env=env, capture_output=True, text=True, check=True).stdout
        targets = (line.split(": ")[0].replace("\\", "/") for line in output.splitlines())
        return {target.replace(variant, "<variant>") for target in targets if "/Modules/" not in target}

    def _own_junit_files(self, build_dir: Path, info_key: str) -> list[Path]:
        paths = [info["path"] for info in self._config(build_dir)[info_key]]
        return [build_dir / path / "junit.xml" for path in paths if (build_dir / path / "junit.xml").exists()]

    def _build_after_cleanup(self, variant: str, target: str) -> Path:
        """Build a target after the result files of earlier builds are gone, so only what the target needs is written again."""
        build_dir = self.spl_project.artifacts.get_build_dir(variant, "test")
        if build_dir.exists():
            for pattern in ["junit.xml", "coverage.json", "*-junit.xml", "*-coverage.json", "reports/coverage/index.html"]:
                for file in build_dir.rglob(pattern):
                    file.unlink()
        return self._build(variant, target)

    @staticmethod
    def _assert_exist(build_dir: Path, relative_paths: list[str], exist: bool) -> None:
        wrong = [path for path in relative_paths if (build_dir / path).exists() != exist]
        assert not wrong, f"{'Missing' if exist else 'Unexpected'} in {build_dir}: {wrong}"

    def test_integration_calls_between_source_components_reach_real_code(self) -> None:
        build_dir = self._build(VARIANT, f"{_name(INTEGRATION_AB)}_tests")

        names = [str(case.name) for case in self._assert_tests_passed(build_dir / INTEGRATION_AB / "junit.xml")]
        assert all(name.startswith(f"{INTEGRATION_AB.split('/')[-1]}.") for name in names), f"junit.xml of the integration shall hold only its own tests: {names}"
        header = build_dir / INTEGRATION_AB / f"mockup_{_name(INTEGRATION_AB)}.h"
        self._assert_declares(header, ["int_c_value"], declared=True)
        self._assert_declares(header, ["int_a_calc", "int_a_unit_only", "int_a_integration_only", "int_b_value"], declared=False)

    def test_mockup_component_and_mockup_source_are_linked_not_mocked_not_covered(self) -> None:
        build_dir = self._build(VARIANT, f"{_name(INTEGRATION_AB)}_tests")
        build_dir = self._build(VARIANT, "src_int_m_unittests")

        self._assert_declares(build_dir / INTEGRATION_AB / f"mockup_{_name(INTEGRATION_AB)}.h", ["int_m_value", "int_gen_value"], declared=False)
        self._assert_lists_file(build_dir / INTEGRATION_AB / "coverage.json", "int_a.c", listed=True)
        self._assert_lists_file(build_dir / INTEGRATION_AB / "coverage.json", "int_m.c", listed=False)
        self._assert_lists_file(build_dir / INTEGRATION_AB / "coverage.json", "int_gen.c", listed=False)
        self._assert_lists_file(build_dir / "src/int_m/coverage.json", "int_m.c", listed=True)

    def test_mockup_source_in_component_unit_test(self) -> None:
        build_dir = self._build(NO_INTEGRATION_VARIANT, "src_int_s_unittests")

        self._assert_tests_passed(build_dir / "src/int_s/junit.xml")
        header = build_dir / "src/int_s/mockup_src_int_s.h"
        self._assert_declares(header, ["int_c_value"], declared=True)
        self._assert_declares(header, ["int_ext_value"], declared=False)
        self._assert_lists_file(build_dir / "src/int_s/coverage.json", "int_s.c", listed=True)
        self._assert_lists_file(build_dir / "src/int_s/coverage.json", "int_ext.c", listed=False)

    def test_unselected_source_component_is_in_test_kit_only(self) -> None:
        build_dir = self._build(VARIANT, "src_int_u_unittests")
        self._assert_tests_passed(build_dir / "src/int_u/junit.xml")
        assert "src_int_u" in [info["name"] for info in self._config(build_dir)["components_info"]]

        prod_build_dir = self._build(VARIANT, "src_int_s", "prod")
        build_json = (prod_build_dir / "build.json").read_text(encoding="utf-8")
        assert "src/int_u" not in build_json.replace("\\", "/") and "src_int_u" not in build_json
        assert not [target for target in self._ninja_targets(prod_build_dir, self.spl_project.env, VARIANT) if "src_int_u" in target or "src/int_u" in target.replace("\\", "/")]

    def test_prod_kit_ignores_integrations(self) -> None:
        with_integrations = self._build(VARIANT, "src_int_s", "prod")
        without_integrations = self._build(NO_INTEGRATION_VARIANT, "src_int_s", "prod")

        targets = self._ninja_targets(with_integrations, self.spl_project.env, VARIANT)
        assert targets == self._ninja_targets(without_integrations, self.spl_project.env, NO_INTEGRATION_VARIANT)
        assert not [target for target in targets if "integration" in target]

    def test_integration_compile_option_applies_only_to_integration(self) -> None:
        build_dir = self._build(VARIANT, f"{_name(INTEGRATION_AB)}_tests")
        self._build(VARIANT, "src_int_a_unittests")

        entries = [entry for entry in json.loads((build_dir / "compile_commands.json").read_text(encoding="utf-8")) if entry["file"].replace("\\", "/").endswith("src/int_a/src/int_a.c")]
        with_forced_include = [entry for entry in entries if "int_forced.h" in (entry.get("command") or " ".join(entry["arguments"]))]
        without_forced_include = [entry for entry in entries if entry not in with_forced_include]
        assert [_name(INTEGRATION_AB) in entry["output"] for entry in with_forced_include] == [True], "Only the build of A in the integration shall have the forced include."
        assert [entry for entry in without_forced_include if "src_int_a" in entry["output"]], "The build of A in its own target shall have no forced include."

    def test_integration_writes_own_results_and_integrations_info(self) -> None:
        build_dir = self._build(VARIANT, "integration_tests")

        for integration in INTEGRATIONS:
            assert (build_dir / integration / "junit.xml").exists()
            assert (build_dir / integration / "coverage.json").exists()
        config = self._config(build_dir)
        assert sorted(info["path"] for info in config["integrations_info"]) == INTEGRATIONS
        assert not [info for info in config["components_info"] if info["path"] in INTEGRATIONS]

    def test_variant_report_has_integration_pages(self) -> None:
        build_dir = self._build(VARIANT, "reports")

        reports_html_dir = self._reports_html_dir(build_dir)
        for integration in INTEGRATIONS:
            assert (reports_html_dir / f"reports/{_name(integration)}_index.html").exists(), f"Wrapper page of {integration} not found"
            pages = reports_html_dir / integration / "reports"
            for page, title, old_title in [("unit_test_spec", "Test Specification", "Integration Test Specification"), ("unit_test_results", "Test Results", "Integration Test Results")]:
                assert (pages / f"{page}.html").exists(), f"{page}.html of {integration} not found"
                assert page_title(pages / f"{page}.html") == title, f"Title of {page}.html of {integration}"
                assert old_title not in BeautifulSoup((pages / f"{page}.html").read_text(encoding="utf-8"), "html.parser").get_text(), f"{page}.html of {integration} shall not contain {old_title!r}"
            assert (pages / "coverage.html").exists() and (pages / "coverage/index.html").exists(), f"Coverage page of {integration} not found"

    def test_variant_report_has_component_and_integration_views(self) -> None:
        build_dir = self._build(VARIANT, "reports")

        reports_html_dir = self._reports_html_dir(build_dir)
        for page in VIEW_PAGES:
            assert (reports_html_dir / f"reports/{page}.html").exists(), f"View page {page} not found"
        assert (reports_html_dir / "reports/components_coverage/index.html").exists()
        assert (reports_html_dir / "reports/integrations_coverage/index.html").exists()
        for page, title in PAGE_TITLES.items():
            assert page_title(reports_html_dir / f"reports/{page}.html") == title, f"Title of {page}.html"
            if page == "overall_coverage":
                assert_overall_coverage_page_links_report(reports_html_dir / f"reports/{page}.html")

        for view, info_key in [("components", "components_info"), ("integrations", "integrations_info")]:
            inputs = self._own_junit_files(build_dir, info_key)
            assert inputs, f"No junit.xml of the {view}"
            assert len(self._test_cases(build_dir / f"{view}-junit.xml")) == sum(len(self._test_cases(junit)) for junit in inputs)
            soup = BeautifulSoup((reports_html_dir / f"reports/{view}_test_results.html").read_text(encoding="utf-8"), "html.parser")
            shown = [row for row in soup.select("table tr") if row.find("td")]
            assert len(shown) == sum(len(self._test_cases(junit)) for junit in inputs), f"{view}_test_results.html shall show one row per input test case"
            input_files = set().union(*(self._coverage_files(junit.with_name("coverage.json")) for junit in inputs))
            assert self._coverage_files(build_dir / f"{view}-coverage.json") == input_files
        assert_view_pages_are_orphans(build_dir / "reports")

    def test_overall_coverage_unites_unit_and_integration_lines(self) -> None:
        build_dir = self._build(VARIANT, "reports")

        overall = [entry for entry in json.loads((build_dir / "variant-coverage.json").read_text(encoding="utf-8"))["files"] if entry["filename"].endswith("src/int_a/src/int_a.c")]
        assert len(overall) == 1 and overall[0]["line_covered"] == overall[0]["line_total"], "A shall be fully covered in the overall coverage."
        assert self._uncovered_lines(build_dir / "src/int_a/coverage.json", "src/int_a/src/int_a.c"), "The unit test alone shall not cover all of A."
        assert self._uncovered_lines(build_dir / INTEGRATION_AB / "coverage.json", "src/int_a/src/int_a.c"), "The integration test alone shall not cover all of A."

    def test_variant_data_of_a_variant_with_integrations_has_only_variant_and_target(self) -> None:
        build_dir = self._build(VARIANT, "reports")
        self._build(VARIANT, "docs")

        for run in ["reports", "docs"]:
            build_config = json.loads((build_dir / run / "variant_data.json").read_text(encoding="utf-8"))["build_config"]
            assert build_config == {"variant": VARIANT, "target": run}, f"build_config of the {run} run shall have only variant and target: {build_config}"

    def test_component_tests_runs_only_component_tests(self) -> None:
        build_dir = self._build_after_cleanup(VARIANT, "component_tests")

        self._assert_exist(build_dir, ["src/int_a/junit.xml", "src/int_a/reports/coverage/index.html", "src/int_u/junit.xml", "components-junit.xml", "components-coverage.json"], exist=True)
        self._assert_exist(
            build_dir,
            [f"{integration}/junit.xml" for integration in INTEGRATIONS]
            + ["integrations-junit.xml", "integrations-coverage.json", "variant-junit.xml", "variant-coverage.json", "reports/coverage/index.html"],
            exist=False,
        )

    def test_unittests_runs_every_test_and_writes_the_variant_files(self) -> None:
        build_dir = self._build_after_cleanup(VARIANT, "unittests")

        junit_files = [f"{integration}/junit.xml" for integration in INTEGRATIONS] + ["src/int_a/junit.xml", "src/int_u/junit.xml"]
        self._assert_exist(build_dir, [*junit_files, "variant-junit.xml", "variant-coverage.json", "reports/coverage/index.html"], exist=True)
        self._assert_exist(build_dir, [f"{view}-{kind}" for view in ["components", "integrations"] for kind in ["junit.xml", "coverage.json"]], exist=False)

    def test_tests_target_of_a_component_and_an_integration_writes_its_results(self) -> None:
        build_dir = self._build_after_cleanup(VARIANT, "src_int_a_tests")
        self._build(VARIANT, f"{_name(INTEGRATION_AB)}_tests")

        self._assert_exist(build_dir, [f"{path}/{file}" for path in ["src/int_a", INTEGRATION_AB] for file in ["junit.xml", "coverage.json", "reports/coverage/index.html"]], exist=True)
        result = self.spl_project.build(VARIANT, f"{_name(INTEGRATION_AB)}_unittests", "test")
        assert result is not None and result.returncode != 0, "An integration shall have no _unittests target."

    def test_integration_tests_runs_only_integration_tests(self) -> None:
        build_dir = self._build_after_cleanup(VARIANT, "integration_tests")

        self._assert_exist(
            build_dir,
            [f"{integration}/{file}" for integration in INTEGRATIONS for file in ["junit.xml", "coverage.json", "reports/coverage/index.html"]] + ["integrations-junit.xml", "integrations-coverage.json"],
            exist=True,
        )
        for integration in INTEGRATIONS:
            self._assert_tests_passed(build_dir / integration / "junit.xml")
        self._assert_exist(
            build_dir,
            ["src/int_a/junit.xml", "src/int_u/junit.xml", "components-junit.xml", "components-coverage.json", "variant-junit.xml", "variant-coverage.json", "reports/coverage/index.html"],
            exist=False,
        )

    def test_reports_runs_all_tests_and_writes_the_overall_files(self) -> None:
        build_dir = self._build_after_cleanup(VARIANT, "reports")

        junit_files = [f"{integration}/junit.xml" for integration in INTEGRATIONS] + ["src/int_a/junit.xml", "src/int_u/junit.xml"]
        overall_files = ["variant-junit.xml", "variant-coverage.json", "reports/coverage/index.html"]
        view_files = [f"{view}-{kind}" for view in ["components", "integrations"] for kind in ["junit.xml", "coverage.json"]]
        self._assert_exist(build_dir, junit_files + overall_files + view_files, exist=True)

    def test_variant_without_integrations_has_no_integration_tests(self) -> None:
        build_dir = self._build_after_cleanup(NO_INTEGRATION_VARIANT, "integration_tests")
        assert not list(build_dir.rglob("junit.xml")), f"integration_tests of a variant without integrations shall run no test: {list(build_dir.rglob('junit.xml'))}"

        self._build(NO_INTEGRATION_VARIANT, "unittests")
        self._assert_exist(build_dir, ["variant-junit.xml", "variant-coverage.json", "reports/coverage/index.html"], exist=True)
        self._assert_exist(build_dir, [f"{view}-{kind}" for view in ["components", "integrations"] for kind in ["junit.xml", "coverage.json"]], exist=False)

        self._build(NO_INTEGRATION_VARIANT, "component_tests")
        self._assert_exist(build_dir, ["components-junit.xml", "components-coverage.json"], exist=True)

    def test_variant_report_has_overall_test_results_page(self) -> None:
        build_dir = self._build(VARIANT, "reports")

        page = self._reports_html_dir(build_dir) / "reports/test_results.html"
        assert page.exists(), f"{page} not found"
        soup = BeautifulSoup(page.read_text(encoding="utf-8"), "html.parser")
        assert soup.find("h1").get_text(strip=True).rstrip("\u00b6#") == "Overall"
        shown = [row for row in soup.select("table tr") if row.find("td")]
        assert len(shown) == len(self._test_cases(build_dir / "variant-junit.xml")), "test_results.html shall show one row per test case of variant-junit.xml"

    def test_kickstart_template_shows_integrations_and_views(self) -> None:
        build_dir = self._build(VARIANT, "reports")

        def hrefs(html: Path) -> list[str]:
            assert html.exists(), f"{html} not found"
            return [str(a.get("href", "")) for a in BeautifulSoup(html.read_text(encoding="utf-8"), "html.parser").find_all("a")]

        integrations_index = hrefs(build_dir / "reports/html/doc/integrations/index.html")
        for integration in INTEGRATIONS:
            assert any(f"{_name(integration)}_index.html" in href for href in integrations_index), f"Integrations index does not link {integration}"
        index = hrefs(build_dir / "reports/html/index.html")
        for page in VIEW_PAGES:
            assert any(f"{page}.html" in href for href in index), f"Variant report index does not link {page}"
        assert any(href.replace("\\", "/").split("/")[-1] == "test_results.html" for href in index), f"Variant report index does not link test_results.html: {index}"
        assert_index_toctrees(build_dir / "reports/html/index.html")

    def test_component_first_defined_in_an_integration_keeps_its_own_tests(self) -> None:
        build_dir = self._build(VARIANT, "src_int_u_unittests")

        names = [str(case.name) for case in self._assert_tests_passed(build_dir / "src/int_u/junit.xml")]
        assert names and all(name.startswith("int_u.") for name in names), f"junit.xml of U shall hold only its own tests: {names}"

    def test_component_named_twice_is_defined_once(self) -> None:
        build_dir = self._build(VARIANT, "unittests")

        names = [info["name"] for info in self._config(build_dir)["components_info"]]
        assert names.count("src_int_b") == 1
        assert len(names) == len(set(names))

    def test_component_path_spelled_two_ways_is_one_component(self) -> None:
        build_dir = self._build(SPELLING_VARIANT, f"{_name(INTEGRATION_B)}_tests")

        names = [info["name"] for info in self._config(build_dir)["components_info"]]
        assert names.count("src_int_b") == 1
        entries = [entry for entry in json.loads((build_dir / "compile_commands.json").read_text(encoding="utf-8")) if entry["file"].replace("\\", "/").endswith("src/int_b/src/int_b.c")]
        assert [entry for entry in entries if _name(INTEGRATION_B) in entry["output"]], "The integration shall compile the sources of B."

    def test_per_file_compile_option_reaches_the_integration(self) -> None:
        build_dir = self._build(VARIANT, f"{_name(INTEGRATION_AB)}_tests")
        self._build(VARIANT, "src_int_a_unittests")

        entries = [entry for entry in json.loads((build_dir / "compile_commands.json").read_text(encoding="utf-8")) if entry["file"].replace("\\", "/").endswith("src/int_a/src/int_a.c")]
        with_option = [entry["output"] for entry in entries if "-DINT_FILE_OPTION" in (entry.get("command") or " ".join(entry["arguments"]))]
        assert any("src_int_a" in output for output in with_option), "The component's own compile shall carry the per-file option."
        assert any(_name(INTEGRATION_AB) in output for output in with_option), "The integration's compile shall carry the per-file option."

    def test_per_file_compile_option_reaches_the_mockup_library(self) -> None:
        build_dir = self._build(VARIANT, f"{_name(INTEGRATION_AB)}_tests")

        entries = [entry for entry in json.loads((build_dir / "compile_commands.json").read_text(encoding="utf-8")) if entry["file"].replace("\\", "/").endswith("src/int_m/src/int_m.c")]
        mockup_outputs = [entry["output"] for entry in entries if f"{_name(INTEGRATION_AB)}_mockup" in entry["output"]]
        with_option = [entry["output"] for entry in entries if "-DINT_M_FILE_OPTION" in (entry.get("command") or " ".join(entry["arguments"]))]
        assert mockup_outputs, "The integration shall compile the mockup component's sources into its mockup library."
        assert set(mockup_outputs) <= set(with_option), "The mockup library's compile shall carry the per-file option."

    def test_integration_without_test_sources_stops_with_a_clear_message(self) -> None:
        result = self.spl_project.build(NO_TEST_SOURCE_VARIANT, "unittests", "test")

        assert result is not None and result.returncode != 0, "Configuring an integration without test sources shall fail."
        output = f"{result.stdout}{result.stderr}".replace("\\", "/")
        assert "test/integration_no_test" in output and "test source" in output, output[-2000:]

    def test_two_components_with_the_same_name_stop_the_configure(self) -> None:
        result = self.spl_project.build(NAME_CLASH_VARIANT, "unittests", "test")

        assert result is not None and result.returncode != 0, "Configuring two components with the same name shall fail."
        output = f"{result.stdout}{result.stderr}"
        assert "src_int_d" in output, output[-2000:]

    def test_component_outside_the_project_folder_stops_the_configure(self) -> None:
        result = self.spl_project.build(OUTSIDE_VARIANT, "unittests", "test")

        assert result is not None and result.returncode != 0, "Configuring a component outside the project folder shall fail."
        output = f"{result.stdout}{result.stderr}"
        assert "is outside the project folder" in output, output[-2000:]

    def test_header_of_source_component_is_not_compiled_into_the_integration(self) -> None:
        build_dir = self._build(VARIANT, f"{_name(INTEGRATION_AB)}_tests")

        self._assert_tests_passed(build_dir / INTEGRATION_AB / "junit.xml")
        entries = json.loads((build_dir / "compile_commands.json").read_text(encoding="utf-8"))
        compiled = [entry["file"].replace("\\", "/") for entry in entries if _name(INTEGRATION_AB) in entry["output"]]
        assert any(file.endswith("src/int_a/src/int_a.c") for file in compiled), "The integration shall compile the .c file of A."
        assert not [file for file in compiled if file.endswith(".h")], f"No header file shall be compiled in the integration: {compiled}"

    def test_header_of_mockup_component_is_not_a_hammocking_source_of_the_integration(self) -> None:
        build_dir = self._build(VARIANT, f"{_name(INTEGRATION_AB)}_tests")

        # The Hammocking command in build.ninja is the one place that lists the sources it reads, so it shows what reaches it.
        hammocking = [line for line in (build_dir / "build.ninja").read_text(encoding="utf-8").replace("\\", "/").splitlines() if "hammocking" in line and f"--suffix _{_name(INTEGRATION_AB)}" in line]
        assert hammocking, "The Hammocking command of the integration not found in build.ninja."
        sources = hammocking[0].split("--sources")[1].split(" --")[0].split()
        assert any(source.endswith("src/int_m/src/int_m.c") for source in sources), f"The .c file of M shall be a Hammocking source: {sources}"
        assert not [source for source in sources if source.endswith(".h")], f"No header file shall be a Hammocking source of the integration: {sources}"
        mockup_sources = [entry["file"] for entry in json.loads((build_dir / "compile_commands.json").read_text(encoding="utf-8")) if f"{_name(INTEGRATION_AB)}_mockup" in entry["output"]]
        assert mockup_sources and not [file for file in mockup_sources if file.endswith(".h")], f"No header file shall be in the sources of the mockup library: {mockup_sources}"
