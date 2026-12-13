"""Check actual target membership, direct imports and CI selection on the Apple host."""
import graphlib
import json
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


class BuildBoundaries(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with tempfile.TemporaryDirectory() as tmp:
            dump = Path(tmp) / "project.json"
            subprocess.run(["xcodegen", "dump", "--type", "json", "--file", dump], cwd=ROOT, check=True)
            cls.targets = json.loads(dump.read_text())["targets"]
        package = json.loads(subprocess.check_output(["swift", "package", "dump-package"], cwd=ROOT))
        cls.package = {t["name"]: t for t in package["targets"]}
        cls.edges = {name: {d["byName"][0] for d in target["dependencies"]}
                     for name, target in cls.package.items()}
        cls.paths = {name: [s if isinstance(s, str) else s["path"] for s in target["sources"]]
                     for name, target in cls.targets.items()}

    def check_imports(self, name, paths, direct):
        for path in paths:
            root = ROOT / path
            files = root.rglob("*.swift") if root.is_dir() else [root] if root.suffix == ".swift" else []
            for file in files:
                text = file.read_text()
                if "import Veyrandi" not in text and "import `Veyrandi" not in text:
                    continue
                modules = set(IMPORT.findall(code(text)))
                if name in {"VeyrandiWidgets", "VeyrandiWidgetTests"}:
                    conditions = self.targets[name]["settings"]["base"]["SWIFT_ACTIVE_COMPILATION_CONDITIONS"]
                    self.assertIn("VEYRANDI_WIDGET", conditions.split())
                    app_import = "#if !VEYRANDI_WIDGET\n    import VeyrandiUI\n#endif"
                    modules = set(IMPORT.findall(code(text.replace(app_import, ""))))
                missing = (modules & self.package.keys()) - direct - {name}
                self.assertFalse(missing, f"{name} imports {missing} in {file.relative_to(ROOT)} without a direct edge")

    def test_package_imports_and_acyclic_graph(self):
        list(graphlib.TopologicalSorter(self.edges).static_order())
        for name, target in self.package.items():
            folder = "Tests" if target["type"] == "test" else "Sources"
            self.check_imports(name, [target.get("path") or f"{folder}/{name}"], self.edges[name])

    def test_project_imports_and_acyclic_graph(self):
        graph = {name: {d.get("product") or d.get("target") for d in t.get("dependencies", [])}
                 for name, t in self.targets.items()}
        list(graphlib.TopologicalSorter({**self.edges, **graph}).static_order())
        for name, edges in graph.items():
            if name == "VeyrandiAppTests":
                self.assertIn("Veyrandi", edges)
                edges = edges | graph["Veyrandi"]
            self.check_imports(name, self.paths[name], edges)

    def test_platform_routes_include_shared_sources_and_resources(self):
        routes = runpy.run_path(str(ROOT / "tools/ci-source.py"))
        for name, target in self.targets.items():
            mac = target["platform"] == "macOS"
            if not mac and target["type"] not in {"application", "app-extension"}:
                continue
            inputs = routes["MAC_BUILD_INPUTS" if mac else "IOS_BUILD_INPUTS"]
            for path in self.paths[name]:
                self.assertTrue(any(Path(path).is_relative_to(root) for root in inputs), f"{name} misses {path}")

    def test_apple_targets_have_no_folder_cycles(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            targets = []
            for name in self.targets.keys() - self.package.keys():
                test = self.targets[name]["type"].startswith("bundle.")
                destination = root / ("Tests" if test else "Sources") / name
                targets.append(('.testTarget' if test else '.target') + f'(name: "{name}")')
                for path in self.paths[name]:
                    source = ROOT / path
                    files = source.rglob("*.swift") if source.is_dir() else [source] if source.suffix == ".swift" else []
                    for file in files:
                        output = destination / (file.relative_to(source) if source.is_dir() else file.name)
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
