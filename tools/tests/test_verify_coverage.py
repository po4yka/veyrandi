"""Exercise the coverage floor check through its command line."""
import json
import pathlib
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "tools/verify-coverage.py"


def entry(path, count, covered):
    return {"filename": path, "summary": {"lines": {"count": count, "covered": covered}}}


class CoverageFloorTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory(prefix="coverage-")
        self.addCleanup(temporary.cleanup)
        self.directory = pathlib.Path(temporary.name).resolve()
        self.sources = self.directory / "Sources"
        (self.sources / "Core").mkdir(parents=True)
        (self.sources / "Core" / "A.swift").write_text("")

    def path(self, relative):
        return str(self.directory / relative)

    def run_check(self, report, floor, options=None, excluded=()):
        report_path = self.directory / "report.json"
        floor_path = self.directory / "floor.json"
        report_path.write_text(report if isinstance(report, str) else json.dumps(report))
        floor_path.write_text(json.dumps({"lines": floor, "excludedFiles": list(excluded)}))
        options = ["--sources", str(self.sources)] if options is None else options
        return subprocess.run(
            ["python3", str(SCRIPT), str(report_path), "--floor-file", str(floor_path), *options],
            capture_output=True, text=True, check=False,
        )

    def report(self, *files):
        return {"data": [{"files": list(files)}]}

    def test_coverage_at_the_floor_passes_and_prints_both_values(self):
        result = self.run_check(self.report(entry(self.path("Sources/Core/A.swift"), 100, 80)), 80.0)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("80.00", result.stdout)
        self.assertIn("80/100", result.stdout)

    def test_coverage_below_the_floor_fails_and_names_both_values(self):
        result = self.run_check(self.report(entry(self.path("Sources/Core/A.swift"), 100, 79)), 80.0)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("79.00", result.stderr)
        self.assertIn("80.00", result.stderr)
        self.assertIn("79/100", result.stderr)

    def test_non_finite_or_out_of_range_floors_fail(self):
        report = self.report(entry(self.path("Sources/Core/A.swift"), 100, 100))
        for floor in (float("nan"), -1, 101):
            with self.subTest(floor=floor):
                result = self.run_check(report, floor)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("invalid coverage floor", result.stderr)

    def test_duplicate_files_and_invalid_line_totals_cannot_raise_coverage(self):
        first = entry(self.path("Sources/Core/A.swift"), 100, 100)
        second = self.path("Sources/Core/B.swift")
        (self.sources / "Core/B.swift").write_text("func cost() -> Int { 0 }")
        for report in (self.report(first, first, entry(second, 10, 0)),
                       self.report(first, entry(second, 0, 0)),
                       self.report(first, entry(second, 10, 11)),
                       self.report(first, entry(second, -1, 0)),
                       self.report(first, entry(second, 1, float("nan")))):
            with self.subTest(report=report):
                result = self.run_check(report, 95)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("Core/", result.stderr)

    def test_files_outside_the_sources_directory_do_not_count(self):
        result = self.run_check(
            self.report(
                entry(self.path("Sources/Core/A.swift"), 100, 70),
                entry(self.path("Tests/CoreTests/ATests.swift"), 1000, 1000),
                entry(self.path(".build/checkouts/Dependency/Sources/Dependency/B.swift"), 1000, 1000),
            ),
            80.0,
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("70.00", result.stderr)

    def test_a_report_without_sources_fails(self):
        result = self.run_check(self.report(entry(self.path("Tests/ATests.swift"), 10, 10)), 1.0)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Sources", result.stderr)

    def test_invalid_json_fails(self):
        result = self.run_check("not json", 1.0)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("JSON", result.stderr)

    def test_a_missing_report_fails(self):
        result = subprocess.run(
            ["python3", str(SCRIPT), "/nonexistent/report.json"],
            capture_output=True, text=True, check=False,
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("report", result.stderr)

    def test_a_report_without_a_module_of_the_repository_fails_and_names_it(self):
        modules = sorted({path.relative_to(ROOT / "Sources").parts[0] for path in (ROOT / "Sources").rglob("*.swift")})
        self.assertGreater(len(modules), 1)
        report = self.report(entry(str(ROOT / "Sources" / modules[0] / "A.swift"), 100, 100))
        result = self.run_check(report, 80.0, options=[])
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn(modules[0], result.stderr)
        for module in modules[1:]:
            self.assertIn(module, result.stderr)

    def test_a_directory_without_swift_files_is_not_a_module(self):
        (self.sources / "Leftover").mkdir()
        (self.sources / "Leftover" / "notes.txt").write_text("")
        result = self.run_check(self.report(entry(self.path("Sources/Core/A.swift"), 100, 90)), 80.0)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_report_paths_through_a_symbolic_link_count(self):
        (self.directory / "link").symlink_to(self.directory)
        result = self.run_check(self.report(entry(self.path("link/Sources/Core/A.swift"), 100, 90)), 80.0)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("90.00", result.stdout)

    def test_an_excluded_file_does_not_count_and_its_module_stays_measured(self):
        (self.sources / "Adapter").mkdir()
        (self.sources / "Adapter" / "B.swift").write_text("")
        report = self.report(
            entry(self.path("Sources/Core/A.swift"), 100, 90),
            entry(self.path("Sources/Adapter/B.swift"), 100, 0),
        )
        result = self.run_check(report, 80.0, excluded=["Adapter/B.swift"])
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("90/100", result.stdout)

    def test_missing_implementation_with_a_measured_sibling_fails(self):
        (self.sources / "Core/B.swift").write_text("func amount() -> Int { 42 }")
        result = self.run_check(self.report(entry(self.path("Sources/Core/A.swift"), 100, 100)), 90)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Core/B.swift", result.stderr)

    def test_omitted_generic_functions_accessors_and_closures_fail_together(self):
        implementations = {
            "Function": "func value(get: Int) -> Int { get }",
            "Generic": "func withLock<Value: Sendable>(_ body: () -> Value) -> Value { body() }",
            "Computed": "var restoreKind: Int { 3 }",
            "Accessor": "var value: Int { get { 42 } }",
            "Subscript": "subscript(index: Int) -> Int { index }",
            "Deinit": "deinit { print(0) }",
            "Operator": "static func == (lhs: Operator, rhs: Operator) -> Bool { true }",
            "Closure": "static let now: @Sendable () -> Date = { Date() }",
        }
        for name, implementation in implementations.items():
            (self.sources / f"Core/{name}.swift").write_text(f"final class {name} {{ {implementation} }}")
        result = self.run_check(self.report(entry(self.path("Sources/Core/A.swift"), 100, 100)), 90)
        self.assertNotEqual(result.returncode, 0)
        for name in implementations:
            self.assertIn(f"Core/{name}.swift", result.stderr)

    def test_omitted_property_initializers_observers_and_trailing_closures_fail(self):
        implementations = {
            "Identity": "let id = UUID()",
            "Clock": "private let date: Date = .init()",
            "Observer": "var amount = 0 { didSet { record(amount) } }",
            "Derived": "static let derived = records.map { $0.cost }",
        }
        for name, implementation in implementations.items():
            (self.sources / f"Core/{name}.swift").write_text(f"struct {name} {{ {implementation} }}")
        result = self.run_check(self.report(entry(self.path("Sources/Core/A.swift"), 100, 100)), 90)
        self.assertNotEqual(result.returncode, 0)
        for name in implementations:
            self.assertIn(f"Core/{name}.swift", result.stderr)

    def test_static_values_and_environment_entries_can_lack_coverage(self):
        (self.sources / "Core/Defaults.swift").write_text(
            "enum Scale { public static let currency = DecimalQuantization(catalogScale: 2) }\n"
            "extension EnvironmentValues { @Entry public var light = CGVector(dx: 0, dy: 1) }"
        )
        result = self.run_check(self.report(entry(self.path("Sources/Core/A.swift"), 100, 100)), 90)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_protocol_requirements_and_stored_values_need_no_coverage(self):
        (self.sources / "Core/Contract.swift").write_text(
            "protocol Contract {\nvar name: String { get set }\n"
            "var level: Int { get async throws }\nsubscript(key: Int) -> Int { get }\n"
            "func transform<T>(_ value: T) -> T\n}\n"
            "struct Constants { let name = \"var value: Int { 1 }\" }"
        )
        result = self.run_check(self.report(entry(self.path("Sources/Core/A.swift"), 100, 100)), 90)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_host_functions_after_and_inside_platform_branches_are_required(self):
        bodies = (
            "#if os(iOS)\nimport UIKit\n#endif\nfunc after() {}",
            "#if os(iOS)\n#if DEBUG\nfunc phone() {}\n#endif\n#else\nfunc desktop() {}\n#endif",
            "#if os(iOS)\n#elseif os(macOS)\nstruct Value { init() {} }\n#endif",
            "#if os(iOS) || os(macOS)\nfunc both() {}\n#endif",
        )
        for body in bodies:
            with self.subTest(body=body):
                (self.sources / "Core/B.swift").write_text(body)
                result = self.run_check(self.report(entry(self.path("Sources/Core/A.swift"), 100, 100)), 90)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("Core/B.swift", result.stderr)

    def test_nested_inactive_implementations_do_not_require_host_instrumentation(self):
        (self.sources / "Core/B.swift").write_text(
            "#if os(iOS)\n#if DEBUG\nfunc phone() {}\n#else\nfunc release() {}\n#endif\n"
            "func stillPhone() {}\n#elseif os(macOS)\nstruct Host {}\n#else\nfunc other() {}\n#endif"
        )
        result = self.run_check(self.report(entry(self.path("Sources/Core/A.swift"), 100, 100)), 90)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_an_exclusion_of_an_absent_file_fails_and_names_it(self):
        report = self.report(entry(self.path("Sources/Core/A.swift"), 100, 90))
        result = self.run_check(report, 80.0, excluded=["Core/Gone.swift"])
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Core/Gone.swift", result.stderr)

    def test_the_tracked_floor_is_a_valid_percentage(self):
        floor = json.loads((ROOT / "config/coverage-floor.json").read_text())["lines"]
        self.assertGreater(floor, 0)
        self.assertLessEqual(floor, 100)


if __name__ == "__main__":
    unittest.main()
