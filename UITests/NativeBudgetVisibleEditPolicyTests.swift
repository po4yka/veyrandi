import XCTest

@MainActor
final class NativeBudgetVisibleEditPolicyTests: XCTestCase {
    private var binding: BudgetEditBinding {
        BudgetEditBinding(
            budget: "native.budget.row.00000000-0000-0000-0000-000000000001",
            frame: CGRect(x: 964.5, y: 36, width: 53.5, height: 36),
            bar: CGRect(x: 0, y: 24, width: 1032, height: 54),
            window: CGRect(x: 0, y: 0, width: 1032, height: 1376),
            clearOfSiblings: true, enabled: true, hittable: true)
    }

    private var profile: BudgetEditProfile {
        BudgetEditProfile(
            model: "iPad17,4", system: 27, window: binding.window, scale: 2,
            ordinary: true, english: true, dark: true)
    }

    func testOnlyExactVisibleEditOnApprovedProfileCanBeProvisional() {
        XCTAssertTrue(admit())
        XCTAssertFalse(
            BudgetEditAdmissionPolicy.admits(
                profile: profile, binding: nil, report: report(), expectedBudget: binding.budget, duplicate: false))
        XCTAssertFalse(admit(contrast: false))
        XCTAssertFalse(admit(button: false))
        XCTAssertFalse(
            BudgetEditAdmissionPolicy.admits(
                profile: profile, binding: binding, report: report(identifier: nil), expectedBudget: binding.budget,
                duplicate: false))
        XCTAssertFalse(admit(identifier: "native.budget.other"))
        XCTAssertFalse(admit(duplicate: true))
        for invalid in [
            BudgetEditReport(
                contrast: true, button: true, identifier: binding.identifier, label: nil, frame: binding.frame),
            BudgetEditReport(contrast: true, button: true, identifier: binding.identifier, label: "Edit", frame: nil),
            BudgetEditReport(
                contrast: true, button: true, identifier: binding.identifier, label: "Other", frame: binding.frame),
        ] {
            XCTAssertFalse(
                BudgetEditAdmissionPolicy.admits(
                    profile: profile, binding: binding, report: invalid, expectedBudget: binding.budget,
                    duplicate: false))
        }
        var wrong = binding
        wrong.budget = "native.budget.row.not-a-UUID"; XCTAssertFalse(admit(observation: wrong))
        wrong = binding; wrong.budget = "native.budget.row.00000000-0000-0000-0000-000000000002"
        XCTAssertFalse(admit(observation: wrong))
        wrong = binding; wrong.enabled = false; XCTAssertFalse(admit(observation: wrong))
        wrong = binding; wrong.hittable = false; XCTAssertFalse(admit(observation: wrong))
        wrong = binding; wrong.clearOfSiblings = false; XCTAssertFalse(admit(observation: wrong))
        wrong = binding; wrong.frame.origin.y = 0; XCTAssertFalse(admit(observation: wrong))
        wrong = binding; wrong.frame.size.height = .infinity; XCTAssertFalse(admit(observation: wrong))
        wrong = binding; wrong.frame.size.width = 0; XCTAssertFalse(admit(observation: wrong))
        wrong = binding; wrong.window.size.height = 1200
        XCTAssertTrue(wrong.valid, "This is valid current geometry on a different, unsupported window.")
        XCTAssertFalse(admit(observation: wrong))
        var other = profile
        other.model = "iPad17,2"; XCTAssertFalse(admit(qualified: other))
        other.window = CGRect(x: 0, y: 0, width: 834, height: 1210)
        XCTAssertFalse(admit(qualified: other))
        other = profile; other.model = "iPad16,3"; XCTAssertFalse(admit(qualified: other))
        other = profile; other.system = 26; XCTAssertFalse(admit(qualified: other))
        other = profile; other.window.size.width = 744; XCTAssertFalse(admit(qualified: other))
        other = profile; other.ordinary = false; XCTAssertFalse(admit(qualified: other))
        other = profile; other.english = false; XCTAssertFalse(admit(qualified: other))
        other = profile; other.dark = false; XCTAssertFalse(admit(qualified: other))
        XCTAssertFalse(
            BudgetEditAdmissionPolicy.admits(
                profile: profile, binding: binding,
                report: BudgetEditReport(
                    contrast: true, button: true, identifier: binding.identifier, label: "Edit",
                    frame: binding.frame.offsetBy(dx: 1, dy: 0)),
                expectedBudget: binding.budget, duplicate: false))
    }

    func testEveryPhysicalSpeechEditorPersistenceAndCleanupProofIsRequired() {
        let original = binding
        var complete = BudgetEditProof(original: original)
        XCTAssertFalse(BudgetEditAdmissionPolicy.complete(complete, original: original))
        complete.financialComplete = true; complete.glyph = 4.5; complete.ocr = "Edit"
        complete.cornerBudgets = Array(repeating: original.budget, count: 4)
        complete.cornerCancellationUnchanged = [true, true, true, true]
        complete.speech = "Edit Button"; complete.freshSelection = true
        complete.editorBudget = original.budget; complete.originalFacts = true
        complete.saved = true; complete.reopenedBudget = original.budget
        complete.reopenedFacts = true; complete.cleanup = true
        XCTAssertTrue(BudgetEditAdmissionPolicy.complete(complete, original: original))
        let mutations: [(inout BudgetEditProof) -> Void] = [
            { $0.financialComplete = false }, { $0.glyph = 4.49 }, { $0.glyph = .nan }, { $0.ocr = "E…" },
            { $0.cornerBudgets.removeLast() }, { $0.cornerBudgets[0] = "other" },
            { $0.cornerCancellationUnchanged[2] = false }, { $0.speech = "Other Edit Button" },
            { $0.speech = "Edit" }, { $0.freshSelection = false }, { $0.editorBudget = "other" },
            { $0.originalFacts = false }, { $0.saved = false }, { $0.reopenedBudget = "other" },
            { $0.reopenedFacts = false }, { $0.cleanup = false },
        ]
        for mutation in mutations {
            var rejected = complete; mutation(&rejected)
            XCTAssertFalse(BudgetEditAdmissionPolicy.complete(rejected, original: original))
        }
        for speech in ["", "Edit", "Edit Other Button", "Other Edit Button", "Edit Button Other", "Settings Button"] {
            XCTAssertFalse(BudgetEditAdmissionPolicy.speechMatches(speech))
        }
        XCTAssertTrue(BudgetEditAdmissionPolicy.speechMatches("Edit, Button"))
    }

    private func report(identifier: String? = "native.budget.edit") -> BudgetEditReport {
        BudgetEditReport(contrast: true, button: true, identifier: identifier, label: "Edit", frame: binding.frame)
    }

    private func admit(
        observation: BudgetEditBinding? = nil, qualified: BudgetEditProfile? = nil,
        contrast: Bool = true, button: Bool = true, identifier: String = "native.budget.edit", duplicate: Bool = false
    ) -> Bool {
        BudgetEditAdmissionPolicy.admits(
            profile: qualified ?? profile, binding: observation ?? binding,
            report: BudgetEditReport(
                contrast: contrast, button: button, identifier: identifier, label: "Edit", frame: binding.frame),
            expectedBudget: binding.budget, duplicate: duplicate)
    }
}
