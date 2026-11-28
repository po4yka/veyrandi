"""Module import policy and unsafe-pattern ratchet (docs/code-quality.md, Source rules)."""
import argparse
import io
import json
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import swift_rules as rules  # noqa: E402

POLICY = {
    "modules": {"VeyrandiCore": ["Foundation"], "VeyrandiApplication": ["Foundation", "VeyrandiCore"]},
    "files": {"Sources/VeyrandiApplication/Session.swift": ["Observation"]},
}


def masked(paths: dict[str, str]) -> dict[str, str]:
    return {path: rules.code(text) for path, text in paths.items()}


class CodeTests(unittest.TestCase):
    def test_strings_and_comments_do_not_count(self):
        text = rules.code(
            'let a = "try? Task.detached"\n'
            'let b = #"raw @unchecked Sendable"#\n'
            'let c = """\n  nonisolated(unsafe) \\(try? f())\n  """\n'
            "// swiftlint:disable:next force_try\n"
            "let d = try? g()\n"
        )
        self.assertEqual(text.count("\n"), 7)
        self.assertEqual(
            rules.occurrences({"App/A.swift": text}, "try-optional"), [("App/A.swift", 4), ("App/A.swift", 7)]
        )
        for rule in ("task-detached", "unchecked-sendable", "nonisolated-unsafe"):
            self.assertEqual(rules.occurrences({"App/A.swift": text}, rule), [], rule)

    def test_interpolation_is_code(self):
        text = rules.code('Text("a \\(try? load() ?? "x\\(Task.detached { })") b")\nlet s = "\\(n) try? \\(m)"\n')
        self.assertEqual(rules.occurrences({"App/A.swift": text}, "try-optional"), [("App/A.swift", 1)])
        self.assertEqual(rules.occurrences({"App/A.swift": text}, "task-detached"), [("App/A.swift", 1)])

    def test_suppressions_count_in_production_and_tests(self):
        found = rules.counts(masked({
            "App/A.swift": "// swiftlint:disable:next force_unwrapping\nlet a = b!\n// swiftlint:enable force_try\n",
            "Tests/VeyrandiCoreTests/B.swift": "let c = try! d()  // swiftlint:disable:this force_try\n",
            "Sources/VeyrandiUI/C.swift": 'let s = "// swiftlint:disable all"\n// note swiftlint:disable\n',
        }))
        self.assertEqual(found["swiftlint-disable"], {"App": 1, "Tests": 1})

    def test_exact_amounts_stay_out_of_binary_floating_point(self):
        found = rules.counts(masked({
            "Sources/VeyrandiApplication/A.swift": (
                "var plotted: Double { NSDecimalNumber(decimal: money.amount.decimalValue).doubleValue }\n"
                "let x = Double(truncating: number)\n"
                "let y = Double(value.canonicalString)\n"
                "let amount: Double\n"
                "let totals: [Double]\n"
                "let share: Double\n"
            ),
            "Sources/VeyrandiUI/B.swift": "let totalWidth: CGFloat = 1\nlet z = n.floatValue\n",
        }))
        self.assertEqual(found["decimal-to-double"], {"Sources/VeyrandiApplication": 3, "Sources/VeyrandiUI": 1})
        self.assertEqual(found["money-double"], {"Sources/VeyrandiApplication": 2})

    def test_unused_private_declarations_count(self):
        text = (
            "struct A {\n"
            "    @Environment(\\.locale) private var locale\n"
            "    @State private var count = 0\n"
            "    @UIApplicationDelegateAdaptor(D.self) private var delegate\n"
            "    private(set) var visible = 1\n"
            "    private enum CodingKeys: String, CodingKey { case visible }\n"
            "    private static func helper() {}\n"
            "    private let used = 1\n"
            "    fileprivate func shown() -> Int { used + _count + $count.wrappedValue }\n"
            "    var body: some View { Text(\"locale \\(shown())\") }\n"
            "}\n"
        )
        found = rules.occurrences(masked({"Sources/VeyrandiUI/A.swift": text}), "unused-private")
        self.assertEqual(found, [("Sources/VeyrandiUI/A.swift", 2), ("Sources/VeyrandiUI/A.swift", 7)])

    def test_unused_private_skips_names_the_compiler_or_runtime_reads(self):
        text = (
            "struct Body: Encodable {\n"
            "    private let schemaVersion = 1\n"
            "    private let observation = center.addObserver(forName: name, object: nil, queue: nil) { _ in }\n"
            "    @MainActor private let cancellable = publisher.sink { _ in }\n"
            "    @UIApplicationDelegateAdaptor(D.self)\n"
            "    private var delegate\n"
            "    private var _storage = [Int]()\n"
            "    func add() { _storage.append(1) }\n"
            "    @Environment(\\.dismiss)\n"
            "    private var dismiss\n"
            "    private var shown: Int {\n"
            "        1\n"
            "    }\n"
            "    @State private var route: Route?\n"
            "    private struct Route {}\n"
            "}\n"
        )
        found = rules.occurrences(masked({"Sources/VeyrandiUI/A.swift": text}), "unused-private")
        self.assertEqual(found, [("Sources/VeyrandiUI/A.swift", 10), ("Sources/VeyrandiUI/A.swift", 11),
                                 ("Sources/VeyrandiUI/A.swift", 14)])

    def test_money_double_reads_the_last_word_of_the_name(self):
        text = (
            "let amount: Double\nlet totalAmount: [Double]\nlet monthly_spent: Float\n"
            "let totalDuration: Double\nlet feedbackWeight: Double\nlet remainingSeconds: CGFloat\nlet share: Double\n"
        )
        found = rules.occurrences(masked({"Sources/VeyrandiCore/A.swift": text}), "money-double")
        self.assertEqual([line for _, line in found], [1, 2, 3])

    def test_production_rules_skip_tests(self):
        found = rules.counts(masked({"Tests/VeyrandiCoreTests/A.swift": "let x = try? f()\nTask.detached { }\n"}))
        self.assertEqual(found["try-optional"], {})
        self.assertEqual(found["task-detached"], {})

    def test_less_common_forms_count(self):
        found = rules.counts(masked({
            "App/A.swift": (
                "let a = Task<Void, Never>.detached { }\n"
                "let b: Task<Void, Never> = .detached { }\n"
                "extension A: @unchecked @retroactive Sendable {}\n"
                "struct B: @unchecked Swift.Sendable {}\n"
                "let c = entry?.value ?? retry?.value\n"
            ),
        }))
        self.assertEqual(found["task-detached"], {"App": 2})
        self.assertEqual(found["unchecked-sendable"], {"App": 2})
        self.assertEqual(found["try-optional"], {})

    def test_each_rule_counts_by_area(self):
        found = rules.counts(masked({
            "Sources/VeyrandiUI/A.swift": "Task.detached { }\nlet x = try? f()\ntry? await Task.sleep(for: .seconds(1))\n",
            "Sources/VeyrandiUI/B.swift": "final class C: @unchecked Sendable {}\nnonisolated(unsafe) var v = 1\n",
            "App/C.swift": "let y = try?f()\ntry? Task.sleep(nanoseconds: 1)\n",
        }))
        self.assertEqual(found["task-detached"], {"Sources/VeyrandiUI": 1})
        self.assertEqual(found["unchecked-sendable"], {"Sources/VeyrandiUI": 1})
        self.assertEqual(found["nonisolated-unsafe"], {"Sources/VeyrandiUI": 1})
        self.assertEqual(found["try-optional"], {"App": 1, "Sources/VeyrandiUI": 1})

    def test_ui_storage_counts_only_in_the_ui_module(self):
        found = rules.counts(masked({
            "Sources/VeyrandiUI/A.swift": (
                "@AppStorage(\"k\") private var k = false\n"
                "let d = UserDefaults.standard\n"
                "let s = \"UserDefaults\"\n"
                "// @AppStorage\n"
            ),
            "App/B.swift": "let d = UserDefaults.standard\n",
            "Sources/VeyrandiPersistence/C.swift": "let d = UserDefaults.standard\n",
        }))
        self.assertEqual(found["ui-storage"], {"Sources/VeyrandiUI": 2})


class ImportTests(unittest.TestCase):
    def errors(self, paths: dict[str, str]) -> list[str]:
        base = {
            "Sources/VeyrandiCore/A.swift": "import Foundation\n",
            "Sources/VeyrandiApplication/B.swift": "public import VeyrandiCore\nimport Foundation\n",
            "Sources/VeyrandiApplication/Session.swift": "public import Observation\n",
        }
        return rules.import_errors(masked({**base, **paths}), POLICY)

    def test_allowed_imports_and_used_exceptions_pass(self):
        self.assertEqual(self.errors({}), [])

    def test_forbidden_import_fails_in_every_form(self):
        for line in (
            "import SwiftUI",
            "public import SwiftUI",
            "@preconcurrency internal import SwiftUI",
            "import struct SwiftUI.Color",
            "import `SwiftUI`",
            "import\n    SwiftUI",
            "let x = 1; import SwiftUI",
        ):
            errors = self.errors({"Sources/VeyrandiCore/C.swift": f"import Foundation\n{line}\n"})
            self.assertEqual(len(errors), 1, line)
            self.assertIn("Sources/VeyrandiCore/C.swift:2: VeyrandiCore cannot import SwiftUI", errors[0])

    def test_exception_belongs_to_one_file(self):
        errors = self.errors({"Sources/VeyrandiApplication/Other.swift": "import Observation\n"})
        self.assertEqual(len(errors), 1)
        self.assertIn("VeyrandiApplication cannot import Observation", errors[0])

    def test_import_in_a_string_does_not_count(self):
        self.assertEqual(self.errors({"Sources/VeyrandiCore/C.swift": 'let s = """\nimport SwiftUI\n"""\n'}), [])

    def test_stale_policy_entries_fail(self):
        errors = self.errors({
            "Sources/VeyrandiCore/A.swift": "",
            "Sources/VeyrandiApplication/Session.swift": "",
        })
        self.assertEqual(len(errors), 2)
        self.assertIn("VeyrandiCore allows Foundation, but no file imports it", errors[0])
        self.assertIn("Session.swift does not import Observation", errors[1])

    def test_redundant_exception_and_module_without_files_fail(self):
        policy = {
            "modules": {**POLICY["modules"], "VeyrandiGone": []},
            "files": {**POLICY["files"], "Sources/VeyrandiCore/A.swift": ["Foundation"]},
        }
        code_by_path = masked({
            "Sources/VeyrandiCore/A.swift": "import Foundation\n",
            "Sources/VeyrandiApplication/B.swift": "public import VeyrandiCore\nimport Foundation\n",
            "Sources/VeyrandiApplication/Session.swift": "public import Observation\n",
        })
        errors = rules.import_errors(code_by_path, policy)
        self.assertEqual(len(errors), 2)
        self.assertIn("module VeyrandiGone has no source files", errors[0])
        self.assertIn("the module already allows Foundation in Sources/VeyrandiCore/A.swift", errors[1])

    def test_module_without_policy_fails(self):
        errors = self.errors({"Sources/VeyrandiNew/A.swift": "import Foundation\n"})
        self.assertEqual(len(errors), 1)
        self.assertIn("module VeyrandiNew has no entry", errors[0])

    def test_repository_policy_names_every_module(self):
        policy = json.loads(rules.POLICY.read_text(encoding="utf-8"))
        modules = {p.name for p in (ROOT / "Sources").iterdir() if p.is_dir()}
        self.assertEqual(set(policy["modules"]), modules)
        self.assertEqual(policy["modules"]["VeyrandiCore"], ["Foundation"])
        for module in ("VeyrandiCore", "VeyrandiApplication", "VeyrandiUI"):
            self.assertNotIn("SwiftData", policy["modules"][module], module)
            self.assertNotIn("VeyrandiPersistence", policy["modules"][module], module)
            self.assertNotIn("VeyrandiIntegrations", policy["modules"][module], module)


class RatchetTests(unittest.TestCase):
    def test_compare_reports_growth_shrink_and_unknown_rule(self):
        baseline = {"try-optional": {"App": 2, "Mac": 1}, "old-rule": {"App": 1}}
        actual = {"try-optional": {"App": 3, "Widgets": 0}}
        grew, shrank = rules.compare(baseline, actual)
        self.assertEqual(len(grew), 2)
        self.assertIn("unknown rule old-rule", grew[0])
        self.assertIn("App: 3 try-optional, baseline 2", grew[1])
        self.assertIn("swift_rules.py list try-optional App", grew[1])
        self.assertEqual(shrank, ["Mac: 0 try-optional, baseline 1. Run python3 tools/swift_rules.py update."])

    def run_update(self, baseline: dict, paths: dict[str, str], init: bool = False) -> tuple[int, str, dict | None]:
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "baseline.json"
            if baseline is not None:
                path.write_text(json.dumps(baseline))
            output = io.StringIO()
            with (
                patch.object(rules, "BASELINE", path),
                patch.object(rules, "sources", lambda: masked(paths)),
                redirect_stdout(output),
            ):
                status = rules.command_update(argparse.Namespace(init=init))
            stored = json.loads(path.read_text()) if path.exists() else None
            return status, output.getvalue(), stored

    def test_update_shrinks_and_refuses_growth(self):
        status, _, stored = self.run_update({"try-optional": {"App": 2}}, {"App/A.swift": "try? f()\n"})
        self.assertEqual(status, 0)
        self.assertEqual(stored["try-optional"], {"App": 1})
        status, output, stored = self.run_update({"try-optional": {"App": 1}}, {"App/A.swift": "try? f()\ntry? g()\n"})
        self.assertEqual(status, 1)
        self.assertIn("cannot grow", output)
        self.assertEqual(stored, {"try-optional": {"App": 1}})

    def test_update_drops_an_unknown_rule(self):
        status, _, stored = self.run_update({"old-rule": {"App": 4}, "try-optional": {"App": 1}}, {"App/A.swift": "try? f()\n"})
        self.assertEqual(status, 0)
        self.assertNotIn("old-rule", stored)
        self.assertEqual(stored["try-optional"], {"App": 1})

    def test_update_adds_a_new_rule_with_its_current_counts(self):
        baseline = {name: {} for name in rules.RULES if name != "swiftlint-disable"}
        status, _, stored = self.run_update(baseline, {"App/A.swift": "// swiftlint:disable:next force_try\n"})
        self.assertEqual(status, 0)
        self.assertEqual(stored["swiftlint-disable"], {"App": 1})

    def test_hard_rule_fails_for_any_occurrence_and_takes_no_baseline(self):
        actual = {"ui-storage": {"Sources/VeyrandiUI": 1}}
        grew, shrank = rules.compare({}, actual)
        self.assertEqual(shrank, [])
        self.assertEqual(len(grew), 1)
        self.assertIn("Sources/VeyrandiUI: 1 ui-storage, none allowed", grew[0])
        grew, _ = rules.compare({"ui-storage": {"Sources/VeyrandiUI": 1}}, actual)
        self.assertEqual(len(grew), 2)
        self.assertIn("hard rule and has no baseline", grew[0])
        self.assertEqual(rules.compare({}, {"ui-storage": {}}), ([], []))

    def test_update_refuses_a_hard_rule_occurrence_and_never_stores_it(self):
        ui = {"Sources/VeyrandiUI/A.swift": "let d = UserDefaults.standard\n"}
        status, output, stored = self.run_update({"try-optional": {}}, ui)
        self.assertEqual(status, 1)
        self.assertIn("none allowed", output)
        self.assertEqual(stored, {"try-optional": {}})
        status, _, stored = self.run_update({"try-optional": {}}, {"Sources/VeyrandiUI/A.swift": "let a = 1\n"})
        self.assertEqual(status, 0)
        self.assertNotIn("ui-storage", stored)

    def test_list_accepts_an_area_or_a_file(self):
        paths = masked({"App/A.swift": "try? f()\n", "App/AB.swift": "try? g()\n", "Mac/C.swift": "try? h()\n"})
        for target, expected in (("App", 2), ("App/A.swift", 1), ("App/A", 0), (None, 3)):
            output = io.StringIO()
            with patch.object(rules, "sources", lambda: paths), redirect_stdout(output):
                rules.command_list(argparse.Namespace(rule="try-optional", path=target))
            self.assertEqual(len(output.getvalue().splitlines()), expected, target)

    def test_update_needs_init_for_a_missing_baseline(self):
        status, output, stored = self.run_update(None, {"App/A.swift": "try? f()\n"})
        self.assertEqual((status, stored), (1, None))
        self.assertIn("--init", output)
        status, _, stored = self.run_update(None, {"App/A.swift": "try? f()\n"}, init=True)
        self.assertEqual(status, 0)
        self.assertEqual(stored["try-optional"], {"App": 1})
        self.assertEqual(stored["task-detached"], {})


if __name__ == "__main__":
    unittest.main()
