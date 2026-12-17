"""Check actual target membership, direct imports and CI selection on the Apple host."""
import graphlib
import json
import re
from pathlib import Path
import runpy
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from swift_sources import IMPORT, code  # noqa: E402

sys.path.insert(0, str(Path(__file__).parent))
from test_repository_rules import SHARE_INPUTS, SHARE_MODULES  # noqa: E402


def source_path(source):
    return source if isinstance(source, str) else source["path"]


def swift_files(sources):
    for source in sources:
        root = ROOT / source_path(source)
        if root.is_dir():
            patterns = [] if isinstance(source, str) else source.get("excludes", [])
            excluded = {path for pattern in patterns for path in root.glob(pattern)}
            for file in root.rglob("*.swift"):
                if file not in excluded and not excluded.intersection(file.parents):
                    yield file, file.relative_to(root)
        elif root.suffix == ".swift":
            yield root, Path(root.name)


def imported_modules(text, *, platform=None, widget=False):
    if "import" not in text or "Veyrandi" not in text:
        return set()
    source = code(text)
    for condition, active in (("os(iOS)", platform != "macOS"), ("!VEYRANDI_WIDGET", not widget)):
        block = r"(?m)^[ \t]*#if " + re.escape(condition) + r"[ \t]*\n((?:[ \t]*import \w+[ \t]*\n)+)[ \t]*#endif[ \t]*(?:\n|$)"
        source = re.sub(block, r"\1" if active else "", source)
    return set(IMPORT.findall(source))


class BuildBoundaries(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with tempfile.TemporaryDirectory() as tmp:
            dump = Path(tmp) / "project.json"
            subprocess.run(["xcodegen", "dump", "--type", "json", "--file", dump], cwd=ROOT, check=True)
            cls.targets = json.loads(dump.read_text())["targets"]
        package = json.loads(subprocess.check_output(["swift", "package", "dump-package"], cwd=ROOT))
        cls.package = {t["name"]: t for t in package["targets"]}
        cls.edges = {name: {(d["byName"] if "byName" in d else d["product"])[0] for d in target["dependencies"]}
                     for name, target in cls.package.items()}

    def check_imports(self, name, sources, direct):
        platform = self.targets[name]["platform"] if name in self.targets else None
        widget = name in {"VeyrandiWidgets", "VeyrandiMacWidgets", "VeyrandiWidgetTests"}
        if widget:
            conditions = self.targets[name]["settings"]["base"]["SWIFT_ACTIVE_COMPILATION_CONDITIONS"]
            self.assertIn("VEYRANDI_WIDGET", conditions.split())
        for file, _ in swift_files(sources):
            imports = imported_modules(file.read_text(), platform=platform, widget=widget)
            missing = (imports & self.package.keys()) - direct - {name}
            self.assertFalse(missing, f"{name} imports {missing} in {file.relative_to(ROOT)} without a direct edge")

    def test_import_detection_includes_scoped_and_spaced_imports(self):
        for text in ("import struct VeyrandiCore.Money", "import  VeyrandiCore", "import\t`VeyrandiCore`"):
            with self.subTest(text=text):
                self.assertEqual(imported_modules(text), {"VeyrandiCore"})
        self.assertEqual(imported_modules('let example = "import VeyrandiCore"'), set())

    def test_shared_file_checks_each_active_import(self):
        source = ("import Core\n#if !VEYRANDI_WIDGET\n    import VeyrandiPresentation\n"
                  "    #if os(iOS)\n        import VeyrandiUI\n    #endif\n#endif\nimport Extra")
        for platform in ("iOS", "macOS"):
            app = {"Core", "Extra", "VeyrandiPresentation"}
            if platform == "iOS":
                app.add("VeyrandiUI")
            self.assertEqual(imported_modules(source, platform=platform), app)
            self.assertEqual(imported_modules(source, platform=platform, widget=True), {"Core", "Extra"})
        guarded = "#if os(iOS)\nimport VeyrandiUI\n#endif\nimport VeyrandiUI"
        self.assertEqual(imported_modules(guarded, platform="macOS"), {"VeyrandiUI"})

    def test_share_privacy_check_covers_the_entire_extension(self):
        target = self.targets["VeyrandiShare"]
        self.assertEqual({source_path(s) for s in target["sources"]}, set(SHARE_INPUTS))
        products = {d["product"] for d in target["dependencies"]}
        self.assertEqual(products, {"VeyrandiApplication"})
        self.assertEqual(products | self.edges["VeyrandiApplication"], set(SHARE_MODULES))
        self.assertFalse(self.edges["VeyrandiCore"])

    def test_widget_entry_point_is_compiled_only_by_the_extension(self):
        entry = ROOT / "Widgets/VeyrandiWidgetBundle.swift"
        for target, included in [("VeyrandiWidgets", True), ("VeyrandiWidgetTests", False)]:
            files = {file for file, _ in swift_files(self.targets[target]["sources"])}
            self.assertEqual(entry in files, included, target)
            self.assertIn(ROOT / "Widgets/Shared/SystemSurfaceFigure.swift", files)

    def test_package_imports_and_acyclic_graph(self):
        list(graphlib.TopologicalSorter(self.edges).static_order())
        for name, target in self.package.items():
            folder = "Tests" if target["type"] == "test" else "Sources"
            self.check_imports(name, [target.get("path") or f"{folder}/{name}"], self.edges[name])

    def package_dependencies(self, target):
        reachable = {dep.get("product") for dep in target.get("dependencies", [])}
        for dependency in reversed(list(graphlib.TopologicalSorter(self.edges).static_order())):
            if dependency in reachable:
                reachable.update(self.edges.get(dependency, set()))
        return reachable

    def test_mcp_stays_out_of_the_mobile_app_and_extensions(self):
        self.assertEqual({name for name, edges in self.edges.items() if "MCP" in edges}, {"VeyrandiMCP"})
        for name, target in self.targets.items():
            if target["type"] not in {"application", "app-extension"}:
                continue
            reachable = self.package_dependencies(target)
            self.assertEqual("MCP" in reachable, name == "VeyrandiMac", name)

    def test_project_imports_and_acyclic_graph(self):
        graph = {name: {d.get("product") or d.get("target") for d in t.get("dependencies", [])}
                 for name, t in self.targets.items()}
        list(graphlib.TopologicalSorter({**self.edges, **graph}).static_order())
        for name, edges in graph.items():
            if name == "VeyrandiAppTests":
                self.assertIn("Veyrandi", edges)
                edges = edges | graph["Veyrandi"]
            self.check_imports(name, self.targets[name]["sources"], edges)

    def test_platform_routes_include_shared_sources_and_resources(self):
        routes = runpy.run_path(str(ROOT / "tools/ci-source.py"))
        for name, target in self.targets.items():
            mac = target["platform"] == "macOS"
            if not mac and target["type"] not in {"application", "app-extension"}:
                continue
            inputs = routes["MAC_BUILD_INPUTS" if mac else "IOS_BUILD_INPUTS"]
            for dependency in self.package_dependencies(target) & self.package.keys():
                path = Path(self.package[dependency].get("path") or f"Sources/{dependency}")
                self.assertTrue(any(path.is_relative_to(root) for root in inputs), f"{name} misses {path}")
            for source in target["sources"]:
                path = source_path(source)
                self.assertTrue(any(Path(path).is_relative_to(root) for root in inputs), f"{name} misses {path}")

    def test_apple_targets_have_no_folder_cycles(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            targets = []
            for name in self.targets.keys() - self.package.keys():
                test = self.targets[name]["type"].startswith("bundle.")
                destination = root / ("Tests" if test else "Sources") / name
                targets.append(('.testTarget' if test else '.target') + f'(name: "{name}")')
                for file, relative in swift_files(self.targets[name]["sources"]):
                    output = destination / relative
                    self.assertFalse(output.exists(), output)
                    output.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copyfile(file, output)
            (root / "Package.swift").write_text(
                '// swift-tools-version:6.4\nimport PackageDescription\n'
                'let package = Package(name: "Platform", targets: [' + ',\n'.join(targets) + '])\n'
            )
            scan = subprocess.run(["deslop-please", "--lang", "swift", "--json"], cwd=root,
                                  capture_output=True, text=True)
            self.assertIn(scan.returncode, (0, 1), scan.stderr)
            result = json.loads(scan.stdout)
            self.assertFalse([item for item in result["diagnostics"] if item["lint"] == "module-cycle"])
