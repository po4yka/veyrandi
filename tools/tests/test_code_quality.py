"""Exercise project quality policy through the actual SwiftLint command."""
import json
import pathlib
import shutil
import shlex
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


class SwiftQualityTests(unittest.TestCase):
    def lint_source(self, source, directory="Sources"):
        with tempfile.TemporaryDirectory(prefix="swift-quality-") as temporary:
            fixture = pathlib.Path(temporary).resolve()
            shutil.copy2(ROOT / ".swiftlint.yml", fixture / ".swiftlint.yml")
            for name in ("Tests", "UITests", "E2ETests", "SnapshotTests"):
                configuration = ROOT / name / ".swiftlint.yml"
                if configuration.exists():
                    (fixture / name).mkdir(exist_ok=True)
                    shutil.copy2(configuration, fixture / name / ".swiftlint.yml")
            shared = ROOT / "config/swiftlint-tests.yml"
            if shared.exists():
                (fixture / "config").mkdir()
                shutil.copy2(shared, fixture / "config/swiftlint-tests.yml")
            target = fixture / directory / "QualityCase.swift"
            target.parent.mkdir(exist_ok=True)
            target.write_text(source)
            result = subprocess.run(
                ["swiftlint", "lint", "--strict", "--quiet", "--no-cache", "--reporter", "json"],
                cwd=fixture, capture_output=True, text=True, check=False,
            )
            violations = json.loads(result.stdout)
            return result, {violation["rule_id"] for violation in violations}

    def test_production_type_above_200_code_lines_fails(self):
        properties = "\n".join(f"    let property{index} = {index}" for index in range(210))
        result, rules = self.lint_source(f"struct QualityCase {{\n{properties}\n}}\n")
        self.assertIn("type_body_length", rules)
        self.assertNotEqual(result.returncode, 0)

    def test_type_at_200_code_lines_passes(self):
        properties = "\n".join(f"    let property{index} = {index}" for index in range(200))
        result, rules = self.lint_source(f"struct QualityCase {{\n{properties}\n}}\n")
        self.assertEqual(result.returncode, 0, rules)

    def test_all_test_layers_inherit_fixture_budget_and_safety(self):
        properties = "\n".join(f"    let property{index} = {index}" for index in range(210))
        for directory in ("Tests", "UITests", "E2ETests", "SnapshotTests"):
            with self.subTest(directory=directory):
                result, rules = self.lint_source(f"struct QualityCase {{\n{properties}\n}}\n", directory)
                self.assertEqual(result.returncode, 0, rules)
                result, rules = self.lint_source("let optional: Int? = 1\nlet value = optional!\n", directory)
                self.assertIn("force_unwrapping", rules)
                self.assertNotEqual(result.returncode, 0)

    def test_extension_budget_is_not_excluded(self):
        properties = "\n".join(f"    var property{index}: Int {{ {index} }}" for index in range(210))
        _, rules = self.lint_source(f"extension QualityCase {{\n{properties}\n}}\n")
        self.assertIn("type_body_length", rules)

    def test_nested_functions_above_two_levels_fail(self):
        source = ("func outer() {\n    func inner() {\n        func deeper() {\n"
                  "            func deepest() {}\n        }\n    }\n}\n")
        result, rules = self.lint_source(source)
        self.assertIn("nesting", rules)
        self.assertNotEqual(result.returncode, 0)

    def test_metrics_fail_through_real_linter(self):
        statements = "\n".join('    print("value")' for _ in range(51))
        closure = "\n".join('    print("value")' for _ in range(41))
        branches = "\n".join(f"    if value == {index} {{ return {index} }}" for index in range(11))
        cases = {
            "file_length": "\n".join(f"let property{index} = {index}" for index in range(401)) + "\n",
            "function_body_length": f"func computeTotal() {{\n{statements}\n}}\n",
            "closure_body_length": f"let action = {{\n{closure}\n}}\n",
            "function_parameter_count": (
                "func computeTotal(first: Int, second: Int, third: Int, fourth: Int,\n"
                "    fifth: Int = 0, sixth: Int = 0) {}\n"
            ),
            "cyclomatic_complexity": f"func computeTotal(value: Int) -> Int {{\n{branches}\n    return -1\n}}\n",
            "nesting": "struct Outer {\n    struct Inner {\n        struct TooDeep {}\n    }\n}\n",
            "large_tuple": "let value: (Int, Int, Int, Int) = (1, 2, 3, 4)\n",
        }
        for rule, source in cases.items():
            with self.subTest(rule=rule):
                result, rules = self.lint_source(source)
                self.assertIn(rule, rules)
                self.assertNotEqual(result.returncode, 0)


class SemanticQualityTests(unittest.TestCase):
    def test_missing_compiler_input_fails_before_analysis(self):
        with tempfile.TemporaryDirectory(prefix="analysis evidence ") as temporary:
            fixture = pathlib.Path(temporary).resolve()
            (fixture / "Sources").mkdir()
            first = fixture / "Sources/First.swift"
            second = fixture / "Sources/Second.swift"
            first.write_text("struct First {}\n")
            second.write_text("struct Second {}\n")
            response = fixture / "sources.rsp"
            response.write_text(shlex.quote(str(first)))
            log = fixture / "compiler.log"
            log.write_text("/toolchain/usr/bin/swiftc -c " + shlex.quote("@" + str(response)) + "\n")
            command = ["python3", str(ROOT / "tools/verify-analysis.py"), str(log), "--root", str(fixture)]
            missing = subprocess.run(command, capture_output=True, text=True, check=False)
            self.assertNotEqual(missing.returncode, 0)
            self.assertIn("Missing compiler invocation: Sources/Second.swift", missing.stderr)
            response.write_text(shlex.join([str(first), str(second)]))
            complete = subprocess.run(command, capture_output=True, text=True, check=False)
            self.assertEqual(complete.returncode, 0, complete.stderr)
            self.assertIn("all 2 first-party Swift files", complete.stdout)
            analyzer = fixture / "analyzer.log"
            analyzer.write_text("Done analyzing! Found 0 violations, 0 serious in 0 files.\n")
            empty = subprocess.run(command + ["--analyzer-log", str(analyzer)],
                                   capture_output=True, text=True, check=False)
            self.assertNotEqual(empty.returncode, 0)
            self.assertIn("did not cover", empty.stderr)
            analyzer.write_text("Done analyzing! Found 0 violations, 0 serious in 2 files.\n")
            covered = subprocess.run(command + ["--analyzer-log", str(analyzer)],
                                     capture_output=True, text=True, check=False)
            self.assertEqual(covered.returncode, 0, covered.stderr)
            log.write_text(log.read_text() + str(second) + ":3:1: warning: unused variable\n")
            warning = subprocess.run(command, capture_output=True, text=True, check=False)
            self.assertNotEqual(warning.returncode, 0)
            self.assertIn("First-party compiler warning", warning.stderr)

    def test_unknown_analysis_argument_stops_before_tools(self):
        result = subprocess.run(
            ["bash", str(ROOT / "tools/analyze.sh"), "--unknown"],
            capture_output=True, text=True, check=False,
        )
        self.assertEqual(result.returncode, 2)
        self.assertIn("Usage: ./tools/analyze.sh", result.stderr)
        self.assertEqual(result.stdout, "")

    def test_unused_import_fails_actual_semantic_analyzer(self):
        with tempfile.TemporaryDirectory(prefix="semantic-quality-") as temporary:
            fixture = pathlib.Path(temporary).resolve()
            shutil.copy2(ROOT / ".swiftlint.yml", fixture / ".swiftlint.yml")
            (fixture / "Sources").mkdir()
            source = fixture / "Sources/QualityCase.swift"
            source.write_text("import Foundation\nlet value = 1\n")
            compiler = subprocess.check_output(["xcrun", "--find", "swiftc"], text=True).strip()
            sdk = subprocess.check_output(["xcrun", "--sdk", "macosx", "--show-sdk-path"], text=True).strip()
            arguments = [compiler, "-module-name", "QualityFixture", "-c", "-sdk", sdk, str(source), "-o", str(fixture / "quality.o")]
            subprocess.run(arguments, capture_output=True, text=True, check=True)
            log = fixture / "compiler.log"
            log.write_text(shlex.join(arguments) + "\n")
            command = ["swiftlint", "analyze", "--strict", "--reporter", "json", "--compiler-log-path", str(log)]
            unused = subprocess.run(command, cwd=fixture, capture_output=True, text=True, check=False)
            self.assertNotEqual(unused.returncode, 0, unused.stderr)
            self.assertIn("unused_import", {item["rule_id"] for item in json.loads(unused.stdout)})
            source.write_text("import Foundation\nlet value = Date().timeIntervalSince1970\n")
            subprocess.run(arguments, capture_output=True, text=True, check=True)
            used = subprocess.run(command, cwd=fixture, capture_output=True, text=True, check=False)
            self.assertEqual(used.returncode, 0, used.stderr)
            self.assertEqual(json.loads(used.stdout), [])


if __name__ == "__main__":
    unittest.main()
