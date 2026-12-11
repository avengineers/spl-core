import json
from pathlib import Path
from typing import Any

import pytest
from bs4 import BeautifulSoup

from tests.utils import (
    PAGE_TITLES,
    SplKickstartProjectIntegrationTestBase,
    assert_coverage_report_has_file_tree,
    assert_index_toctrees,
    assert_overall_coverage_page_links_report,
    assert_view_pages_are_orphans,
    page_title,
)


@pytest.mark.integration
class TestDocumentation(SplKickstartProjectIntegrationTestBase):
    def test_build_reports(self) -> None:
        variant = "EnglishVariant"
        result = self.spl_project.build(variant, "reports")
        assert result is not None and result.returncode == 0, "Execution shall not fail."

        # Expected clanguru-generated RST source docs per component.
        # Doc names mirror the source path relative to the component so that files
        # sharing a basename in different sub-directories do not collide.
        expected_source_docs: dict[str, list[str]] = {
            "src/main": ["src/main.c.rst"],
            "src/greeter": ["src/greeter.c.rst", "test/test_greeter.cc.rst"],
        }

        # Check all generated artifacts
        build_dir = self.spl_project.artifacts.get_build_dir(variant, "test")
        rel_build_dir = build_dir.relative_to(self.spl_project.artifacts.project_root_dir)
        for component_path in self.spl_project.components:
            assert build_dir.joinpath(f"reports/html/{component_path}/doc/index.html").exists(), "Component report expected but not found"

            # Check clanguru RST source docs
            for rst_name in expected_source_docs.get(component_path, []):
                rst_file = build_dir / component_path / "__source_docs" / rst_name
                assert rst_file.exists(), f"Expected RST file {rst_file} not found"
                assert rst_file.stat().st_size > 0, f"RST file {rst_file} is empty"

            # if there are any files in the component test dir
            if len(list(self.spl_project.artifacts.project_root_dir.joinpath(component_path).glob("test/*"))):
                # Existence checks for all expected report artifacts
                for file in [
                    "unit_test_spec.html",
                    "unit_test_results.html",
                    "coverage.html",
                    "coverage/index.html",
                ]:
                    assert build_dir.joinpath(f"reports/html/{rel_build_dir}/{component_path}/reports/{file}").exists(), f"Component test {file} expected but not found"

                reports_dir = build_dir / f"reports/html/{rel_build_dir}/{component_path}/reports"

                # Content checks: every sphinx-needs item must be properly linked
                # - spec needs in the component doc must have an "is implemented by" back-link
                component_doc_index = build_dir / f"reports/html/{component_path}/doc/index.html"
                found_any_spec = self._assert_needs_have_link_option(component_doc_index, need_type_class="needs_type_spec", link_span_class="implements")
                assert found_any_spec, f"No spec needs found in doc/index.html for {component_path} - check the component doc."

                # - unit_test_spec: each test spec must have "Tests" (traceability to design) and "Results" (link to test result) filled
                self._assert_needs_table_columns_have_links(
                    reports_dir / "unit_test_spec.html",
                    columns=["Tests", "Results"],
                )

                # - unit_test_results: all result sections must have "Results From" links (empty sections are skipped)
                for section_id in ["passed-test-cases", "failed-test-cases", "skipped-test-cases"]:
                    self._assert_needs_table_columns_have_links(
                        reports_dir / "unit_test_results.html",
                        columns=["Results From"],
                        section_id=section_id,
                    )

                # PyData theme verification — check Sphinx HTML uses PyData, not RTD
                self._assert_pydata_theme(component_doc_index)

                # Coverage page validation — check it links to the gcovr HTML report
                self._assert_coverage_report_link(reports_dir / "coverage.html", reports_dir)

                # Coverage detail page existence — at least one detail file per component with tests
                self._assert_coverage_detail_pages(reports_dir)
                assert_coverage_report_has_file_tree(reports_dir / "coverage/index.html", f"{Path(component_path).name}.c")

        # The variant coverage report merges all components.
        assert_coverage_report_has_file_tree(build_dir / f"reports/html/{rel_build_dir}/reports/coverage/index.html", "greeter.c")

        # Per-component sidebar hierarchy (issue #332): under the PyData theme a flat
        # heading-based components page collapses into a single "Components" node.
        # common.cmake generates one wrapper page per component with docs so each becomes
        # its own collapsible sidebar node; verify the wrappers exist and nest correctly.
        reports_output_dir = build_dir / "reports"
        components_index_html = build_dir / "reports/html/doc/components/index.html"
        assert components_index_html.exists(), "Variant report components index not found"
        components_index_soup = BeautifulSoup(components_index_html.read_text(encoding="utf-8"), "html.parser")
        components_index_hrefs = [a.get("href", "") for a in components_index_soup.find_all("a")]

        # All fixture components have docs, so the generated wrapper set must match exactly.
        # This also guards the "no wrapper page for components without docs" requirement.
        wrapper_files = sorted(p.name for p in reports_output_dir.glob("*_index.md"))
        expected_wrappers = sorted(f"{component_path.replace('/', '_')}_index.md" for component_path in self.spl_project.components)
        assert wrapper_files == expected_wrappers, f"Generated wrapper pages {wrapper_files} do not match components with docs {expected_wrappers}"

        for component_path in self.spl_project.components:
            component_name = component_path.replace("/", "_")

            # Configure-time wrapper page: level-1 title plus a toctree linking the component doc.
            wrapper_md = (reports_output_dir / f"{component_name}_index.md").read_text(encoding="utf-8")
            assert wrapper_md.lstrip().startswith("# "), f"Wrapper {component_name}_index.md must start with an H1 title"
            assert "toctree" in wrapper_md and f"/{component_path}/doc/index" in wrapper_md, f"Wrapper {component_name}_index.md must link the component doc"

            # The components index links to the wrapper page (a real document = sidebar node),
            # instead of emitting a flat heading.
            assert any(f"{component_name}_index.html" in href for href in components_index_hrefs), f"Components index does not link the wrapper page for {component_path}"

            # The built wrapper page nests the component doc (and report pages when the component has tests).
            wrapper_html = build_dir / f"reports/html/{rel_build_dir}/reports/{component_name}_index.html"
            assert wrapper_html.exists(), f"Wrapper HTML not built for {component_path}"
            wrapper_soup = BeautifulSoup(wrapper_html.read_text(encoding="utf-8"), "html.parser")
            wrapper_hrefs = [a.get("href", "") for a in wrapper_soup.find_all("a")]
            assert any(href.endswith("doc/index.html") for href in wrapper_hrefs), f"Wrapper page for {component_path} does not nest the component doc"

            # clanguru source docs are report content and must be nested under the component
            # (via the generated __source_docs/index), not left as orphaned documents.
            assert any(href.endswith("__source_docs/index.html") for href in wrapper_hrefs), f"Wrapper page for {component_path} does not nest the source docs index"

            has_tests = bool(list(self.spl_project.artifacts.project_root_dir.joinpath(component_path).glob("test/*")))
            if has_tests:
                for report_page in ["unit_test_spec.html", "unit_test_results.html", "coverage.html"]:
                    assert any(href.endswith(report_page) for href in wrapper_hrefs), f"Wrapper page for {component_path} does not nest {report_page}"
                pages = build_dir / f"reports/html/{rel_build_dir}/{component_path}/reports"
                for report_page, title, old_title in [("unit_test_spec.html", "Test Specification", "Unit Test Specification"), ("unit_test_results.html", "Test Results", "Unit Test Results")]:
                    assert page_title(pages / report_page) == title, f"Title of {report_page} of {component_path}"
                    assert old_title not in BeautifulSoup((pages / report_page).read_text(encoding="utf-8"), "html.parser").get_text(), f"{report_page} of {component_path} shall not contain {old_title!r}"

        # Every Sphinx run gets a variant data file next to its config.json.
        for target in ["docs", "reports"]:
            self._assert_variant_data(build_dir, build_dir / target, variant, target)

        # Without opt-in nothing changes: no variants file, no root page, unchanged config.json keys, no new Sphinx variables.
        assert not self.spl_project.artifacts.project_root_dir.joinpath("ubproject.variants.toml").exists(), "ubproject.variants.toml must not be written without opt-in"
        for component_path in self.spl_project.components:
            for root_page in ["root_docs.md", "root_reports.md"]:
                assert not (build_dir / component_path / root_page).exists(), f"Generated root page {component_path}/{root_page} found without opt-in"
        assert set(json.loads((build_dir / "docs/config.json").read_text(encoding="utf-8"))) == {"target", "include_patterns", "components_info"}
        assert set(json.loads((build_dir / "reports/config.json").read_text(encoding="utf-8"))) == {"target", "include_patterns", "components_info", "reports_output_dir"}
        build_ninja = (build_dir / "build.ninja").read_text(encoding="utf-8")
        assert "needs_variant_data_file" not in build_ninja, "needs_variant_data_file must not appear without opt-in"
        assert "root_doc" not in build_ninja, "root_doc must not appear without opt-in"

    def test_build_component_report(self) -> None:
        variant = "EnglishVariant"
        build_dir = self.spl_project.artifacts.get_build_dir(variant, "test")

        # A listing whose source no longer exists must be removed when CMake re-runs (issue #368).
        stale_listing = build_dir / "src/greeter/__source_docs/test/test_removed.cc.rst"
        stale_listing.parent.mkdir(parents=True, exist_ok=True)
        stale_listing.write_text("Stale\n=====\n", encoding="utf-8")
        self.spl_project.artifacts.project_root_dir.joinpath("src/greeter/CMakeLists.txt").touch()

        # No build kit given: build.ps1 selects 'test' for the component report target (issue #371).
        result = self.spl_project.build(variant, "src_greeter_report")
        assert result is not None and result.returncode == 0, "Execution shall not fail."
        assert not stale_listing.exists(), "Stale source listing not removed"

        # The test specifications live in the clanguru source docs, which the component report must include (issue #367).
        rel_build_dir = build_dir.relative_to(self.spl_project.artifacts.project_root_dir)
        unit_test_spec_html = build_dir / f"src/greeter/reports/html/{rel_build_dir}/src/greeter/reports/unit_test_spec.html"
        assert unit_test_spec_html.exists(), f"Component report page {unit_test_spec_html} not found"
        table = BeautifulSoup(unit_test_spec_html.read_text(encoding="utf-8"), "html.parser").find("table", class_="NEEDS_TABLE")
        assert table is not None and table.tbody.find_all("tr", class_="need"), "Component report lists no test specifications"
        self._assert_needs_table_columns_have_links(unit_test_spec_html, columns=["Tests", "Results"])
        assert_coverage_report_has_file_tree(build_dir / f"src/greeter/reports/html/{rel_build_dir}/src/greeter/reports/coverage/index.html", "greeter.c")

        # The component run gets its own variant data file.
        for target in ["docs", "reports"]:
            self._assert_variant_data(build_dir, build_dir / "src/greeter" / target, variant, target)

    def test_build_reports_without_integrations_writes_the_view_pages(self) -> None:
        variant = "EnglishVariant"
        result = self.spl_project.build(variant, "reports")
        assert result is not None and result.returncode == 0, "Execution shall not fail."

        build_dir = self.spl_project.artifacts.get_build_dir(variant, "test")
        reports_html_dir = build_dir / "reports/html" / build_dir.relative_to(self.spl_project.artifacts.project_root_dir)
        for page, title in PAGE_TITLES.items():
            page_file = reports_html_dir / f"reports/{page}.html"
            assert page_file.exists(), f"{page_file} not found"
            assert page_title(page_file) == title, f"Title of {page}.html"
            if page == "overall_coverage":
                assert_overall_coverage_page_links_report(reports_html_dir / f"reports/{page}.html")
            if page.startswith("integrations_"):
                assert "This variant has no integration tests." in BeautifulSoup(page_file.read_text(encoding="utf-8"), "html.parser").get_text(), f"{page}.html shall say that there are no integration tests"
        assert_view_pages_are_orphans(build_dir / "reports")
        assert (build_dir / "components-junit.xml").exists() and (build_dir / "components-coverage.json").exists()
        assert (reports_html_dir / "reports/components_coverage/index.html").exists()
        assert not (build_dir / "integrations-junit.xml").exists() and not (build_dir / "integrations-coverage.json").exists(), "A variant without integrations shall write no integrations file."
        for target in ["docs", "reports"]:
            assert "integrations_info" not in json.loads((build_dir / target / "config.json").read_text(encoding="utf-8"))
        integrations_page = build_dir / "reports/html/doc/integrations/index.html"
        assert integrations_page.exists(), f"{integrations_page} not found"
        assert "This variant has no integrations." in BeautifulSoup(integrations_page.read_text(encoding="utf-8"), "html.parser").get_text()
        index_soup = BeautifulSoup((build_dir / "reports/html/index.html").read_text(encoding="utf-8"), "html.parser")
        index_hrefs = [str(a.get("href", "")).replace("\\", "/") for a in index_soup.find_all("a")]
        assert any(href.endswith("doc/integrations/index.html") for href in index_hrefs), f"Variant report index does not link doc/integrations/index.html: {index_hrefs}"
        assert_index_toctrees(build_dir / "reports/html/index.html")

    @staticmethod
    def _assert_variant_data(build_dir: Path, run_out_dir: Path, variant: str, target: str) -> None:
        """Assert the variant_data.json written next to the config.json of a Sphinx run."""
        variant_data_file = run_out_dir / "variant_data.json"
        assert variant_data_file.exists(), f"{variant_data_file} not found"
        # The features are what the KConfig step wrote for the variant, so a change of the template's KConfig needs no change here.
        features_file = build_dir / "kconfig/features.json"
        assert features_file.exists(), f"{features_file} not found"
        expected_features = json.loads(features_file.read_text(encoding="utf-8"))["features"]
        # The kickstart model declares LANG_DE, off for EnglishVariant: it must be present, not left out.
        assert expected_features["LANG_DE"] is False, f"LANG_DE must be present and false in {features_file}"
        expected: dict[str, Any] = {
            "features": expected_features,
            # Only the fields a document reads (ADR 0005).
            "build_config": {"variant": variant, "target": target},
        }
        assert json.loads(variant_data_file.read_text(encoding="utf-8")) == expected, f"Unexpected content in {variant_data_file}"

    @staticmethod
    def _assert_needs_have_link_option(html_file: Path, need_type_class: str, link_span_class: str) -> bool:
        """Assert that every need of the given type in the HTML file has a non-empty link option.

        Returns True if at least one matching need was found, False otherwise.
        Used to catch regressions where cross-links are silently dropped from generated docs.

        Examples:
            need_type_class='needs_type_impl', link_span_class='implements'
                -> checks that every impl need has an :implements: link to a spec
            need_type_class='needs_type_spec', link_span_class='implements'
                -> checks that every spec need has an 'is implemented by' back-link
        """
        soup = BeautifulSoup(html_file.read_text(encoding="utf-8"), "html.parser")
        needs = soup.find_all("table", class_=need_type_class)
        for need_table in needs:
            need_id = need_table.get("id", "unknown")
            link_span = need_table.find("span", class_=link_span_class)
            assert link_span is not None and link_span.find("a"), f"Need '{need_id}' in {html_file.name}: '{link_span_class}' link is missing or empty. Every '{need_type_class}' need must have this link filled."
        return bool(needs)

    @staticmethod
    def _assert_needs_table_columns_have_links(html_file: Path, columns: list[str], section_id: str | None = None) -> None:
        """Assert that every row in the sphinx-needs table has links in the specified columns.

        Used to catch regressions where cross-links between test specs, test cases, and test
        results are silently dropped (e.g. 'Is Resulted From' or 'Results' columns left empty).
        """
        soup = BeautifulSoup(html_file.read_text(encoding="utf-8"), "html.parser")
        context = soup.find("section", id=section_id) if section_id else soup
        assert context is not None, f"Section '{section_id}' not found in {html_file.name}"

        table = context.find("table", class_="NEEDS_TABLE")
        if table is None:
            # Section exists but has no matching needs (e.g. no failed or skipped test cases) - nothing to check.
            return

        # Map column names to their index via the table header
        headers = [th.get_text(strip=True) for th in table.thead.find_all("th")]
        col_indices = {col: headers.index(col) for col in columns if col in headers}
        missing_headers = [col for col in columns if col not in headers]
        assert not missing_headers, f"Columns {missing_headers} not found in {html_file.name}. Available: {headers}"

        rows = table.tbody.find_all("tr", class_="need")
        for row in rows:
            cells = row.find_all("td")
            need_id = cells[0].get_text(strip=True) if cells else "unknown"
            for col_name, col_idx in col_indices.items():
                cell = cells[col_idx]
                assert cell.find("a"), f"Need '{need_id}' in {html_file.name}: column '{col_name}' has no links. Every sphinx-needs item must be linked."

    @staticmethod
    def _assert_pydata_theme(html_file: Path) -> None:
        """Assert that the Sphinx HTML uses PyData theme with no RTD remnants.

        PyData Sphinx Theme emits CSS/JS assets containing 'pydata' in the filename or
        uses characteristic CSS classes (bd-main, bd-header). RTD theme uses 'sphinx_rtd_theme'
        or 'sphinx-rtd-theme' in its asset paths.
        """
        content = html_file.read_text(encoding="utf-8")
        content_lower = content.lower()

        # PyData theme must be present (CSS/JS references or characteristic classes)
        has_pydata = "pydata" in content_lower or "bd-main" in content
        assert has_pydata, f"PyData theme indicators not found in {html_file.name}"

        # RTD theme must NOT be present
        for rtd_marker in ["sphinx_rtd_theme", "sphinx-rtd-theme"]:
            assert rtd_marker not in content, f"RTD theme remnant '{rtd_marker}' found in {html_file.name}"

    @staticmethod
    def _assert_coverage_report_link(coverage_html: Path, reports_dir: Path) -> None:
        """Assert that the coverage page links to the gcovr HTML coverage report.

        The coverage.rst generated by common.cmake is rendered by Sphinx into this HTML.
        It contains a single link to the gcovr-generated coverage/index.html report
        (rather than an inline coverage table).
        """
        assert coverage_html.exists(), f"Coverage HTML not found: {coverage_html}"
        soup = BeautifulSoup(coverage_html.read_text(encoding="utf-8"), "html.parser")

        # Find the link to the gcovr coverage report
        report_link = None
        for link in soup.find_all("a"):
            href = link.get("href", "")
            if href.startswith("coverage/") and href.endswith("index.html"):
                report_link = href
                break

        assert report_link is not None, f"No link to the gcovr coverage report (coverage/index.html) found in {coverage_html.name}"

        # The linked gcovr report must exist
        detail_path = reports_dir / report_link
        assert detail_path.exists(), f"Linked coverage report not found: {detail_path}"

    @staticmethod
    def _assert_coverage_detail_pages(reports_dir: Path) -> None:
        """Assert that gcovr HTML detail files exist beyond just index.html.

        Each component with test sources should produce per-file coverage detail pages
        in the coverage/ subdirectory.
        """
        coverage_dir = reports_dir / "coverage"
        assert coverage_dir.exists(), f"Coverage directory not found: {coverage_dir}"
        assert coverage_dir.joinpath("index.html").exists(), "coverage/index.html not found"

        detail_files = [f for f in coverage_dir.glob("*.html") if f.name != "index.html"]
        assert detail_files, f"No coverage detail files in {coverage_dir} — expected per-file HTML pages"
