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
import swift_sources  # noqa: E402
import swift_rules as rules  # noqa: E402

POLICY = {
    "modules": {"VeyrandiCore": ["Foundation"], "VeyrandiApplication": ["Foundation", "VeyrandiCore"]},
    "files": {"Sources/VeyrandiApplication/Session.swift": ["Observation"]},
}


def masked(paths: dict[str, str]) -> dict[str, str]:
    return {path: swift_sources.code(text) for path, text in paths.items()}


class CodeTests(unittest.TestCase):
    def test_strings_and_comments_do_not_count(self):
        text = swift_sources.code(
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
        text = swift_sources.code('Text("a \\(try? load() ?? "x\\(Task.detached { })") b")\nlet s = "\\(n) try? \\(m)"\n')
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

    def test_insecure_crypto_permits_only_pbkdf2_in_the_sync_crypto_file(self):
        permitted = "Sources/VeyrandiIntegrations/Sync/CryptoKitSyncCrypto.swift"
        text = ("import CommonCrypto\nlet s = CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), b)\n"
                "let c = CCCrypt(a)\nlet h = CC_SHA1(d)\nlet d = Insecure.MD5.hash(data: e)\n")
        self.assertEqual(
            rules.occurrences(masked({permitted: text}), "insecure-crypto"),
            [(permitted, 3), (permitted, 4), (permitted, 5)])
        other = "Sources/VeyrandiIntegrations/Sync/Other.swift"
        self.assertEqual(
            rules.occurrences(masked({other: text}), "insecure-crypto"),
            [(other, 1), (other, 2), (other, 2), (other, 3), (other, 4), (other, 5)])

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
                patch.object(rules, "both_sources", lambda: (masked(paths), masked(paths))),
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
            with patch.object(rules, "sources", lambda keep_strings=False: paths), redirect_stdout(output):
                rules.command_list(argparse.Namespace(rule="try-optional", path=target))
            self.assertEqual(len(output.getvalue().splitlines()), expected, target)

    def test_real_clock_counts_each_ui_folder_and_skips_the_roots(self):
        paths = masked({"Sources/VeyrandiUI/Planning/A.swift": "let a = Date()\n",
                        "Sources/VeyrandiUI/Planning/B.swift": "let b = Date.now\n",
                        "Sources/VeyrandiUI/Capital/C.swift": "let c = Date()\n",
                        "Sources/VeyrandiCLI/VeyrandiCLIClock.swift": "let d = Date()\n",
                        "App/D.swift": "let e = Date()\n"})
        self.assertEqual(rules.counts(paths)["real-clock"],
                         {"Sources/VeyrandiUI/Capital": 1, "Sources/VeyrandiUI/Planning": 2})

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


SAMPLES: dict[str, tuple[str, str, str]] = {
    "data-migration": ("Sources/VeyrandiPersistence/A.swift",
                       "enum Plan: SchemaMigrationPlan {}\n", "enum Plan {}\n"),
    "network-outside-integrations": ("Sources/VeyrandiUI/A.swift",
                                     "let s = URLSession.shared\n", "let s = session\n"),
    "keychain-scope": ("Sources/VeyrandiIntegrations/A.swift",
                       "let q = [kSecAttrSynchronizable: true, kSecAttrAccessible: "
                       "kSecAttrAccessibleWhenUnlockedThisDeviceOnly]\nlet s = SecItemAdd(q, nil)\n",
                       "let q = [kSecAttrSynchronizable: false, kSecAttrAccessible: "
                       "kSecAttrAccessibleWhenUnlockedThisDeviceOnly]\nlet s = SecItemAdd(q, nil)\n"),
    "swiftdata-cloud-sync": ("Sources/VeyrandiPersistence/A.swift",
                             "let c = ModelConfiguration(cloudKitDatabase: .automatic)\n"
                             "let d = ModelConfiguration(\n    schema: s,\n    url: u)\n",
                             "let c = ModelConfiguration(\"L\", schema: s, url: u(x), cloudKitDatabase: .none)\n"),
    "insecure-crypto": ("Sources/VeyrandiIntegrations/A.swift",
                        "let d = Insecure.MD5.hash(data: data)\nlet r = arc4random()\n",
                        "let d = SHA256.hash(data: data)\n"),
    "console-log": ("App/A.swift", "print(amount)\nNSLog(\"%@\", name)\nSwift.print(total)\n", "logger.debug(\"step\")\nvalue.print()\n"),
    "log-public-value": ("App/A.swift", "log.info(\"\\(name, privacy: .public)\")\n",
                         "log.info(\"\\(name, privacy: .private)\")\n"),
    "test-api-in-production": ("Sources/VeyrandiCore/A.swift",
                               "@testable import VeyrandiCore\nfunc resetForTesting() {}\n", "func reset() {}\n"),
    "xctest-in-unit-tests": ("Tests/VeyrandiCoreTests/A.swift", "import XCTest\n", "import Testing\n"),
    "swift-testing-in-ui-tests": ("UITests/A.swift", "@testable import Testing\n", "import XCTest\n"),
    "fixed-sleep": ("UITests/A.swift", "Thread.sleep(forTimeInterval: 1)\ntry await Task.sleep(for: .seconds(1))\n",
                    "XCTAssertTrue(button.waitForExistence(timeout: 5))\n"),
    "static-shared": ("Sources/VeyrandiUI/A.swift", "public static let shared = Inbox()\n",
                      "static let sharedDefault = 1\n"),
    "observable-off-main-actor": ("Sources/VeyrandiUI/A.swift",
                                  "@Observable\nfinal class Model {}\n",
                                  "@MainActor\n@Observable\nfinal class Model {}\n@MainActor @Observable final class B {}\n"),
    "integrations-ledger-write": ("Sources/VeyrandiIntegrations/A.swift",
                                  "let r: any LedgerRepository\n", "let draft: LedgerDraft\n"),
    "model-container-owner": ("Sources/VeyrandiUI/A.swift", "let c = try ModelContainer(for: schema)\n",
                              "let c = container\n"),
    "dynamic-code": ("Sources/VeyrandiIntegrations/A.swift", "import JavaScriptCore\nlet h = dlopen(path, 0)\n",
                     "import Foundation\n"),
    "xml-external-entities": ("Sources/VeyrandiIntegrations/A.swift",
                              "parser.shouldResolveExternalEntities = true\n",
                              "parser.shouldResolveExternalEntities = false\n"),
    "audio-file-write": ("Sources/VeyrandiIntegrations/A.swift",
                         "let f = try AVAudioFile(forWriting: url, settings: s)\n",
                         "let f = try AVAudioFile(forReading: url)\n"),
    "core-device-clock": ("Sources/VeyrandiCore/A.swift", "let z = TimeZone.current\nlet c = Calendar.current\n",
                          "let z = zone\n"),
    "real-clock": ("Sources/VeyrandiApplication/A.swift",
                   "let a = Date()\nlet b = Date.now\nlet c = f(now: Date.init)\nlet d: Date = .now\n"
                   "let e = NativeFinancialDay.current(reference)\nlet g = expiry.timeIntervalSinceNow\n"
                   "let h = Date.init()\nlet i = Date.timeIntervalSinceReferenceDate\n",
                   "let a = now()\nlet b = Date(timeIntervalSince1970: 0)\nlet c = clock.now\n"
                   "let d = DispatchTime.now() + 1\nlet e = NativeFinancialDay.from(date)\nlet g = Date.init(t)\n"
                   "let h = date.timeIntervalSinceReferenceDate\n"),
    "core-codable": ("Sources/VeyrandiCore/A.swift", "public struct Record: Hashable, Codable {}\n"
                     "extension Kind: Decodable {}\n    @frozen public indirect enum Tree: Codable {}\n",
                     "public struct Record: Hashable, Sendable {}\n"),
    "core-sendable": ("Sources/VeyrandiCore/A.swift", "public struct Money: Hashable {}\n",
                      "public struct Money: Hashable, Sendable {}\npublic enum Kind {}\nextension Kind: Sendable {}\n"),
    "quantized-public-init": ("Sources/VeyrandiCore/Domain/Numerics/QuantizedDecimal.swift",
                              "public init(value: Decimal) {}\n", "init(value: Decimal) {}\n"),
    "time-zone-identifier": ("Sources/VeyrandiApplication/A.swift", "let z = TimeZone(identifier: id)\n",
                             "let z = DomainTimeZone.zone(id)\n"),
    "key-material-owner": ("Sources/VeyrandiPersistence/A.swift", "let k = protection.keyMaterial\n",
                           "let k = protection.seal(data)\n"),
    "ai-key-owner": ("Sources/VeyrandiUI/A.swift", "let k = NativeAIKeychain()\n", "let k = service\n"),
    "store-restore-owner": ("Sources/VeyrandiUI/A.swift", "try await AppStore.sync()\n",
                            "try await access.restore()\n"),
    "overview-install-owner": ("Sources/VeyrandiPersistence/B.swift", "try SwiftDataOverviewStore.install(at: url)\n",
                               "try SwiftDataOverviewStore.open(at: url)\n"),
    "store-log-step-name": ("App/A.swift", "try await NativeStoreLog.step(file) { }\n",
                            "try await NativeStoreLog.step(\"ledger\") { }\n"),
    "pasteboard-local-only": ("Sources/VeyrandiUI/A.swift", "UIPasteboard.general.string = link\n"
                              "UIPasteboard.general.setItems([item])\n",
                              "UIPasteboard.general.setItems(items, options: [.localOnly: true, "
                              ".expirationDate: date])\nlet s = UIPasteboard.general.string\n"),
    "debug-only-file": ("Sources/VeyrandiUI/ThinkingOrbGallery.swift",
                        "#if DEBUGGING\nstruct Gallery: View {}\n#endif\nstruct Leak {}\n",
                        "#if DEBUG\nstruct Gallery: View {}\n#endif\n"),
    "widget-entry": ("Widgets/TripWidget.swift", "struct TripView: View {}\n",
                     "view.widgetURL(url).accessibilityElement(children: .combine)\n"),
    "widget-control": ("Widgets/BudgetWidget.swift", "Button(intent: Refresh()) { label }\n",
                       "Link(destination: url) { label }\n"),
    "widget-motion": ("Widgets/BudgetWidget.swift", "withAnimation(.default) { }\n.contentTransition(.numericText())\n",
                      "Text(value)\n"),
    "ui-test-hardware-key": ("UITests/A.swift", "app.typeKey(\"a\", modifierFlags: [])\n", "field.typeText(\"1\")\n"),
    "ui-storage": (
        "Sources/VeyrandiUI/A.swift", "@AppStorage(\"k\") private var k = false\n",
        "@Environment(\\.nativeDevicePreferences) private var preferences\n",
    ),
    "ui-bundle-module": ("Sources/VeyrandiUI/Preferences/A.swift", "let u = Bundle.module.url(forResource: n)\n",
                         "let u = resourceBundle.url(forResource: n)\n"),
    "system-text-style": ("Sources/VeyrandiUI/A.swift", "Text(t).font(.headline)\n", "Text(t).font(.subheadline)\n"),
    "system-text-weight": ("Sources/VeyrandiUI/A.swift", "Text(t).fontWeight(.semibold)\nText(t).bold()\n",
                           "Text(t).fontWeight(.medium)\n"),
    "spacing-scale": ("Sources/VeyrandiUI/A.swift", "VStack(spacing: 6) { }\n.padding(.horizontal, 18)\n",
                      "VStack(spacing: 0) { }\n.padding(.horizontal, 20)\nHStack(spacing: 12) { }\n.padding(3)\n"),
    "literal-text-color": ("Sources/VeyrandiUI/A.swift", "Text(t).foregroundStyle(.white)\n",
                           "Text(t).foregroundStyle(.secondary)\n"),
    "docked-action-bar": ("Sources/VeyrandiUI/A.swift",
                          "form.safeAreaBar(edge: .bottom) { save }\n"
                          "form.safeAreaBar(edge: .bottom, spacing: 0) { save }\n"
                          "safeAreaBar(edge: VerticalEdge.bottom) { save }\n",
                          "form.lumenDock { save }\n"
                          "form.safeAreaBar(edge: .top, spacing: 0) { title }\n"),
    "placeholder-ink": ("Sources/VeyrandiUI/A.swift",
                        'TextField("Name", text: $t)\n'
                        'TextField(text: $t) { Text.shell("Name (short") }\n'
                        'SecureField(text: $t, prompt: Text(verbatim: off ? "" : "0")) { Text(t).foregroundStyle(Lumen.secondaryInk) }\n',
                        'TextField(text: $t) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }\n'
                        'TextField(text: $t, prompt: Text(verbatim: "0").foregroundStyle(Lumen.secondaryInk)) { Text(t) }\n'
                        'TextField(text: $t, prompt: Text(verbatim: "")) { Text(t) }\n'
                        'TextField(text: $t) { AmountPrompt(hidden: hidden) }\n'),
    "corner-radius-literal": ("Widgets/A.swift", "RoundedRectangle(cornerRadius: 12)\n",
                              "RoundedRectangle(cornerRadius: Lumen.cardRadius)\n"),
    "screen-blur": ("Sources/VeyrandiUI/A.swift", "image.blur(radius: 4)\n", "image.opacity(0.4)\n"),
    "direct-haptic": ("Sources/VeyrandiUI/DesignSystem/A.swift", "view.sensoryFeedback(.success, trigger: t)\n",
                      "view.nativeHaptic(.success, trigger: t)\n"),
    "device-idiom": ("Sources/VeyrandiUI/A.swift", "if UIDevice.current.userInterfaceIdiom == .pad { }\n",
                     "if horizontalSizeClass == .regular { }\n"),
    "minimum-scale-factor": ("Sources/VeyrandiUI/A.swift", "Text(t).minimumScaleFactor(0.5)\n",
                             "Text(t).minimumScaleFactor(0.7)\n"),
    "tap-gesture": ("Sources/VeyrandiUI/A.swift", "row.onTapGesture { open() }\n", "Button(action: open) { row }\n"),
    "ad-hoc-formatter": ("Sources/VeyrandiUI/A.swift", "let f = DateFormatter()\nlet s = String(format: \"%d\", n)\n",
                         "let s = date.formatted(.dateTime)\n"),
    "locale-digits": ("Sources/VeyrandiUI/A.swift",
                      "Text(verbatim: String(day.date.day))\nText(String(count))\n"
                      "Text(\n    verbatim: String(format: \"%02d\", hour))\n",
                      "Text(count, format: .number)\nText(verbatim: String(localized: \"Today\"))\n"
                      "Text(verbatim: name)\nlet key = String(count)\n"),
    "locale-current": ("Widgets/A.swift", "let l = Locale.current\n", "@Environment(\\.locale) var locale\n"),
    "color-picker": ("Sources/VeyrandiUI/A.swift", "ColorPicker(\"Color\", selection: $c)\n",
                     "CategoryColorPicker(selection: $c)\n"),
    "mac-ui-import": ("Mac/A.swift", "import VeyrandiUI\n", "import VeyrandiApplication\n"),
    "widget-file-write": ("Widgets/A.swift", "try data.write(to: url)\n", "let data = try Data(contentsOf: url)\n"),
    "runtime-type-name": ("Sources/VeyrandiCore/A.swift", "let key = String(describing: type(of: record))\n",
                          "let key = Record.stableTag\n"),
    "orb-playback-timer": ("Sources/VeyrandiUI/ThinkingOrbs/OrbPlayback.swift", "let t = Timer.publish(every: 1)\n",
                           "func frame(at date: Date) {}\n"),
    "live-ai-flag": ("Tests/VeyrandiIntegrationsTests/Live/A.swift", "import Testing\n@Suite struct Live {}\n",
                     "import Testing\n#if VEYRANDI_LIVE_AI\n@Suite struct Live {}\n#endif\n"),
    "continuous-corners": ("Widgets/A.swift", "RoundedRectangle(cornerRadius: 8, style: .circular)\n",
                           "RoundedRectangle(cornerRadius: 8).fill(.quaternary)\n"),
    "accessibility-unhide": ("Sources/VeyrandiUI/A.swift", "bar.accessibilityHidden(false)\n",
                             "bar.accessibilityHidden(true)\n"),
    "norn-mark": ("Sources/VeyrandiUI/A.swift", "Image(\"NornWave\")\n", "Image(\"Lumen\")\n"),
    "approx-space": ("Sources/VeyrandiUI/A.swift", "Text(\"\u2248 \\(amount)\")\n", "Text(\"\u2248\u00a0\\(amount)\")\n"),
    "ai-sparkle-symbol": ("Sources/VeyrandiUI/A.swift",
                          "Image(systemName: \"sparkles\")\nImage(systemName: \"wand.and.sparkles\")\n",
                          "ThinkingOrb()\n// sparkles\n"),
    "directional-symbol": ("Sources/VeyrandiUI/A.swift",
                           "Image(systemName: \"chevron.right\")\nImage(systemName: \"arrow.left.circle\")\n",
                           "Image(systemName: \"chevron.forward\")\nImage(systemName: \"arrow.left.arrow.right\")\n"
                           "Image(systemName: \"arrow.up.right\")\n"),
}
EXEMPT: dict[str, str] = {
    "network-outside-integrations": "Sources/VeyrandiIntegrations/Exchange/A.swift",
    "console-log": "Sources/VeyrandiCLI/A.swift",
    "time-zone-identifier": "Sources/VeyrandiCore/Domain/Primitives/DomainTimeZone.swift",
    "key-material-owner": "Sources/VeyrandiIntegrations/Data/CryptoKitNativeBackupProtection.swift",
    "ai-key-owner": "App/NativeAIComposition.swift",
    "store-restore-owner": "Sources/VeyrandiIntegrations/Access/StoreKitAccessStore.swift",
    "overview-install-owner": "Sources/VeyrandiPersistence/Data/SwiftDataLocalRegistryRestore.swift",
    "widget-control": "Widgets/AddEntryControl.swift",
    "system-text-style": "Sources/VeyrandiUI/DesignSystem/A.swift",
    "direct-haptic": "Sources/VeyrandiUI/Preferences/NativeHaptics.swift",
    "model-container-owner": "Sources/VeyrandiPersistence/A.swift",
    "real-clock": "Sources/VeyrandiUI/DesignSystem/LumenClock.swift",
}


class ProjectRuleTests(unittest.TestCase):
    """Each rule of docs/rules.md fires on a bad sample, and stays quiet on a good sample and an exempt path."""

    def found(self, rule: str, path: str, text: str) -> list[tuple[str, int]]:
        return rules.occurrences({path: swift_sources.code(text)}, rule, {path: swift_sources.code(text, keep_strings=True)})

    def test_each_rule_fires_on_the_bad_sample(self):
        for rule, (path, bad, _) in SAMPLES.items():
            with self.subTest(rule=rule):
                self.assertTrue(self.found(rule, path, bad), rule)

    def test_each_form_of_a_bad_sample_fires(self):
        for rule, lines in (("swiftdata-cloud-sync", [1, 2]), ("pasteboard-local-only", [1, 2]),
                            ("console-log", [1, 2, 3]), ("core-codable", [1, 2, 3]), ("ai-sparkle-symbol", [1, 2]),
                            ("directional-symbol", [1, 2]), ("locale-digits", [1, 2, 3]), ("debug-only-file", [1]), ("placeholder-ink", [1, 2, 3]),
                            ("real-clock", [1, 2, 3, 4, 5, 6, 7, 8])):
            path, bad, _ = SAMPLES[rule]
            with self.subTest(rule=rule):
                self.assertEqual([line for _, line in self.found(rule, path, bad)], lines)

    def test_each_rule_is_quiet_on_the_good_sample(self):
        for rule, (path, _, good) in SAMPLES.items():
            with self.subTest(rule=rule):
                self.assertEqual(self.found(rule, path, good), [], rule)

    def test_exempt_paths_and_other_areas_do_not_count(self):
        for rule, path in EXEMPT.items():
            with self.subTest(rule=rule):
                self.assertEqual(self.found(rule, path, SAMPLES[rule][1]), [], rule)
        self.assertEqual(self.found("xctest-in-unit-tests", "UITests/A.swift", "import XCTest\n"), [])
        self.assertEqual(self.found("widget-entry", "Widgets/SurfaceChrome.swift", "struct A {}\n"), [])

    def test_every_rule_has_a_sample(self):
        older = {"task-detached", "unchecked-sendable", "nonisolated-unsafe", "try-optional", "decimal-to-double",
                 "money-double", "unused-private", "swiftlint-disable", "obsolete-availability"}
        self.assertEqual(set(rules.RULES) - older - set(SAMPLES), set())

    def test_obsolete_availability_reads_the_deployment_floor(self):
        floors = rules.deployment_floors("platforms: [.iOS(.v26), .macOS(.v26_2), .watchOS(.v26)],")
        self.assertEqual(floors, {"iOS": (26, 0), "macOS": (26, 2)})
        text = swift_sources.code(
            "if #available(iOS 26, *) { }\n@available(macOS 26.1, *)\nif #available(iOS 26.4, macOS 27, *) { }\n"
            "if #unavailable(iOS 25.0) { }\n@available(*, deprecated)\n"
        )
        found = [rules.line_of(text, m.start()) for m in rules.obsolete_availability(text, floors)]
        self.assertEqual(found, [1, 2, 4])
        mixed = swift_sources.code("if #available(iOS 26.0, macOS 27.0, *) { }\nif #available(iOS 27.0, macOS 27.0, *) { }\n")
        self.assertEqual([rules.line_of(mixed, m.start()) for m in rules.obsolete_availability(mixed, floors)], [1])
