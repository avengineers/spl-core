import json
import re
import textwrap
from pathlib import Path

import pytest

from tests.utils import SplProjectIntegrationTestBase


@pytest.mark.integration
class TestHeaderSources(SplProjectIntegrationTestBase):
    def test_headers_added_as_sources_are_documented_not_compiled(self) -> None:
        variant = "Variant1"
        src_dir = self.spl_project.artifacts.src_dir

        # A component with a .c file and a header; the header holds a trace under a variant feature
        # and under a define that only the component's .c file is compiled with.
        src_dir.joinpath("component/src/component_types.h").write_text(
            textwrap.dedent(
                """\
                #include "autoconf.h"

                #if defined(CONFIG_USE_COMPONENT) && defined(COMPONENT_OWN_DEFINE)
                /*!
                 * @rst
                 *
                 * .. impl:: Component result type
                 *    :id: I_HDR_001
                 *    :implements: S_001
                 *
                 * @endrst
                 */
                typedef int ComponentResult;
                #endif
                """
            )
        )
        src_dir.joinpath("component/CMakeLists.txt").write_text(
            textwrap.dedent(
                """\
                spl_add_source(src/component.c COMPILE_OPTIONS "-DCOMPONENT_OWN_DEFINE")
                spl_add_source(src/component_types.h)
                spl_add_test_source(test/test_component.cc)
                spl_add_required_interface(src/component_b)
                spl_add_required_interface(src/common)
                spl_create_component(LONG_NAME "Component")
                """
            )
        )
        # A component whose only source is a header.
        src_dir.joinpath("common/src").mkdir(parents=True, exist_ok=True)
        src_dir.joinpath("common/src/common_types.h").write_text("typedef int CommonValue;\n")
        src_dir.joinpath("common/doc").mkdir(parents=True, exist_ok=True)
        src_dir.joinpath("common/doc/index.md").write_text("# Common\n")
        src_dir.joinpath("common/CMakeLists.txt").write_text('spl_add_source(src/common_types.h)\nspl_create_component(LONG_NAME "Common")\n')

        result = self.spl_project.build(variant, "unittests", "test")
        assert result is not None and result.returncode == 0, "The unit tests of a component with a header source shall build."
        result = self.spl_project.build(variant, "source_docs", "test")
        assert result is not None and result.returncode == 0, "The source docs of header sources shall build."

        build_dir = self.spl_project.artifacts.get_build_dir(variant, "test")
        compiled_files = {Path(entry["file"]).name for entry in json.loads(build_dir.joinpath("compile_commands.json").read_text())}
        assert "component.c" in compiled_files
        assert not {"component_types.h", "common_types.h"} & compiled_files, "Header sources shall not be compiled."

        for component, header in [("src/component", "component_types.h"), ("src/common", "common_types.h")]:
            source_docs_dir = build_dir / component / "__source_docs"
            assert source_docs_dir.joinpath(f"src/{header}.rst").exists(), f"No source docs page for {header}"
            assert f"   src/{header}\n" in source_docs_dir.joinpath("index.rst").read_text(), f"{header} is not in the source docs toctree"

        header_page = build_dir / "src/component/__source_docs/src/component_types.h.rst"
        trace_item = re.compile(r"^\.\. impl:: Component result type$", re.MULTILINE)
        assert trace_item.search(header_page.read_text()), "An active trace in a header shall become a trace item."

        # The same header in a configuration without the feature.
        config_file = self.spl_project.artifacts.get_kconfig_config_file(variant)
        config_file.write_text(config_file.read_text().replace("CONFIG_USE_COMPONENT=y", "CONFIG_USE_COMPONENT=n"))
        result = self.spl_project.build(variant, "source_docs", "test")
        assert result is not None and result.returncode == 0, "The source docs shall build without the feature."

        header_page_text = header_page.read_text()
        assert not trace_item.search(header_page_text), "An inactive trace shall not become a trace item."
        assert "I_HDR_001" in header_page_text, "An inactive trace shall stay on the page as code."
