import UIKit
import XCTest

struct BudgetEditProfile: Equatable {
    var model: String
    var system: Int
    var window: CGRect
    var scale: CGFloat
    var ordinary: Bool
    var english: Bool
    var dark: Bool

    var qualified: Bool {
        model == "iPad17,4" && system == 27 && window == CGRect(x: 0, y: 0, width: 1032, height: 1376)
            && scale == 2 && ordinary && english && dark
    }
}

struct BudgetEditBinding: Equatable {
    var budget: String
    var identifier = "native.budget.edit"
    var title = "Contrast limit"
    var label = "Edit"
    var frame: CGRect
    var bar: CGRect
    var window: CGRect
    var clearOfSiblings: Bool
    var enabled: Bool
    var hittable: Bool

    var valid: Bool {
        let prefix = "native.budget.row."
        guard budget.hasPrefix(prefix), let uuid = UUID(uuidString: String(budget.dropFirst(prefix.count))),
            prefix + uuid.uuidString == budget, identifier == "native.budget.edit", title == "Contrast limit",
            label == "Edit", enabled, hittable, clearOfSiblings
        else { return false }
        return [frame, bar, window, target].allSatisfy {
            !$0.isEmpty && !$0.isNull && !$0.isInfinite
                && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
        } && window.contains(frame) && bar.contains(frame) && window.contains(target) && bar.contains(target)
    }

    var target: CGRect { CGRect(x: frame.midX - 22, y: frame.midY - 22, width: 44, height: 44) }
}

struct BudgetEditReport {
    let contrast: Bool
    let button: Bool
    let identifier: String?
    let label: String?
    let frame: CGRect?
}

enum BudgetEditAdmissionPolicy {
    static func admits(
        profile: BudgetEditProfile, binding: BudgetEditBinding?, report: BudgetEditReport,
        expectedBudget: String, duplicate: Bool
    ) -> Bool {
        guard profile.qualified, let binding, binding.valid, binding.window == profile.window else { return false }
        return report.contrast && report.button && !duplicate && binding.budget == expectedBudget
            && report.identifier == binding.identifier && report.label == binding.label && report.frame == binding.frame
    }

    static func speechMatches(_ speech: String) -> Bool {
        speech.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty } == ["edit", "button"]
    }

    static func complete(_ proof: BudgetEditProof, original: BudgetEditBinding) -> Bool {
        original.valid && proof.original == original && proof.financialComplete
            && proof.glyph.isFinite && proof.glyph >= 4.5 && proof.ocr == "Edit"
            && proof.cornerBudgets == Array(repeating: original.budget, count: 4)
            && proof.cornerCancellationUnchanged == [true, true, true, true]
            && speechMatches(proof.speech) && proof.freshSelection && proof.editorBudget == original.budget
            && proof.originalFacts && proof.saved && proof.reopenedBudget == original.budget
            && proof.reopenedFacts && proof.cleanup
    }
}

struct BudgetEditProof {
    let original: BudgetEditBinding
    var financialComplete = false
    var glyph = Double.nan
    var ocr = ""
    var cornerBudgets: [String] = []
    var cornerCancellationUnchanged: [Bool] = []
    var speech = ""
    var freshSelection = false
    var editorBudget = ""
    var originalFacts = false
    var saved = false
    var reopenedBudget = ""
    var reopenedFacts = false
    var cleanup = false
}

/// One owner-approved profile and one visible control; all admission remains provisional.
@MainActor
final class NativeBudgetVisibleEdit {
    private let app: XCUIApplication
    private let test: XCTestCase
    private let rowID: String
    private let launchArguments: [String]
    private let profile: BudgetEditProfile
    private let originalTerms: [String]?
    private var admitted: BudgetEditBinding?
    private var originalPixels: CGImage?
    private var originalEditorFacts: [String]?
    private var initialVoiceOver: Bool?
    private var speech = ""
    private var matched = false
    private var speechError: (any Error)?

    init(app: XCUIApplication, rowID: String?, darkCanvas: Bool, test: XCTestCase) {
        self.app = app; self.test = test; self.rowID = rowID ?? ""; launchArguments = app.launchArguments
        profile = Self.currentProfile(in: app, darkCanvas: darkCanvas)
        let terms = Self.terms(in: app)
        originalTerms = terms?.first == "Currency\nEUR" && terms?[1] == "Limit\n€150.00" ? terms : nil
    }

    private static func currentProfile(in app: XCUIApplication, darkCanvas: Bool) -> BudgetEditProfile {
        let arguments = app.launchArguments
        return BudgetEditProfile(
            model: ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? "",
            system: ProcessInfo.processInfo.operatingSystemVersion.majorVersion,
            window: app.windows.firstMatch.frame, scale: app.windows.firstMatch.screenshot().image.scale,
            ordinary: UIApplication.shared.preferredContentSizeCategory == .large
                && !arguments.contains("-UIPreferredContentSizeCategoryName")
                && app.launchEnvironment["UIPreferredContentSizeCategoryName"] == nil,
            english: arguments.count == 6 && arguments.starts(with: ShellLaunch.english)
                && arguments[4] == "-native-test-store" && UUID(uuidString: arguments[5]) != nil
                && app.launchEnvironment["AppleLanguages"] == nil && app.launchEnvironment["AppleLocale"] == nil,
            dark: darkCanvas && XCUIDevice.shared.appearance == .dark)
    }

    func admit(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        let element = issue.element
        let binding = observe()
        let allowed = BudgetEditAdmissionPolicy.admits(
            profile: profile, binding: binding,
            report: BudgetEditReport(
                contrast: issue.auditType == .contrast, button: element?.elementType == .button,
                identifier: element?.identifier, label: element?.label, frame: element?.frame),
            expectedBudget: rowID, duplicate: admitted != nil)
        retain(
            "Profile: \(profile); original: \(String(describing: binding)); provisional: \(allowed)",
            name: "Visible Budget Edit original admission")
        guard allowed, originalTerms != nil, let binding, let element else { return false }
        guard let pixels = element.screenshot().image.cgImage else { return false }
        originalPixels = pixels; admitted = binding
        image(pixels, name: "Visible Budget Edit original reported native pixels")
        return true
    }

    func revalidate() async throws {
        guard let original = admitted else { return }
        guard #available(iOS 27, *) else { throw failure("Public VoiceOver proof is unavailable.") }
        guard Self.currentProfile(in: app, darkCanvas: profile.dark) == profile else {
            throw failure("The intrinsic current native profile changed after the original audit.")
        }
        var proof = BudgetEditProof(original: original)
        // Caller reaches here only after every unchanged financial proof returned successfully.
        proof.financialComplete = true
        do {
            guard let pixels = originalPixels else { throw failure("Original native pixels are missing.") }
            let glyphs = try NativeExactValuePixels.exactValue("Edit", in: pixels)
            proof.glyph = try NativeExactValuePixels.contrast(glyphs); proof.ocr = "Edit"
            image(glyphs, name: "Visible Budget Edit original exact native glyphs")
            retain(
                "Native Edit contrast: \(proof.glyph); original floor: 4.5", name: "Visible Budget Edit glyph reading")
            guard proof.glyph.isFinite, proof.glyph >= 4.5 else { throw failure("Original Edit glyph floor failed.") }
            let service = XCUIDevice.shared.voiceOverService
            let initial = service.isEnabled; initialVoiceOver = initial
            test.addTeardownBlock { @MainActor in _ = self.restoreVoiceOver() }
            defer { _ = restoreVoiceOver() }
            if service.isEnabled { try service.disable() }
            try await probeCorners(original, proof: &proof)
            try service.enable()
            try await activateWithVoiceOver(original, proof: &proof)
            guard restoreVoiceOver(to: false) else { throw failure("Cannot leave VO before native input.") }
            try await correctAndReopen(original, proof: &proof)
            proof.cleanup = restoreVoiceOver()
            guard BudgetEditAdmissionPolicy.complete(proof, original: original) else {
                throw failure("Every provisional Edit finding needs complete native proof and successful cleanup.")
            }
            capture("Visible Budget Edit complete conditional proof: \(proof)")
        } catch {
            capture("Visible Budget Edit failed conditional proof: \(proof); error: \(error)")
            throw error
        }
    }

    private func observe() -> BudgetEditBinding? {
        let matches = app.buttons.matching(identifier: "native.budget.edit")
        let bars = app.navigationBars.matching(identifier: "Contrast limit")
        guard matches.count == 1, bars.count == 1, !app.shellElement("native.budget.form").exists else { return nil }
        let edit = matches.firstMatch, bar = bars.firstMatch
        var binding = BudgetEditBinding(
            budget: rowID, frame: edit.frame, bar: bar.frame, window: app.windows.firstMatch.frame,
            clearOfSiblings: false, enabled: edit.isEnabled, hittable: edit.isHittable)
        binding.identifier = edit.identifier; binding.label = edit.label; binding.title = bar.identifier
        binding.clearOfSiblings = bar.buttons.allElementsBoundByIndex.filter {
            $0.identifier != binding.identifier
        }.allSatisfy { !$0.frame.intersects(binding.target) }
        return binding
    }

    private func sameControl(_ original: BudgetEditBinding) -> Bool {
        guard Self.currentProfile(in: app, darkCanvas: profile.dark) == profile,
            let current = observe(), current.valid
        else { return false }
        return current.budget == original.budget && current.identifier == original.identifier
            && current.title == original.title && current.label == original.label
            && current.frame == original.frame && current.window == original.window
    }

    private static func terms(in app: XCUIApplication) -> [String]? {
        let detail = app.collectionViews.matching(identifier: "native.budget.detail")
        guard detail.count == 1 else { return nil }
        var result: [String] = []
        for label in ["Currency", "Limit", "Repeat every", "Anchor date", "Horizon end"] {
            let cells = detail.firstMatch.cells.containing(.staticText, identifier: label)
            guard cells.count == 1 else { return nil }
            let value = cells.firstMatch.staticTexts.allElementsBoundByIndex.map(\.label)
            guard value.count >= 2, value.contains(label) else { return nil }
            result.append(value.joined(separator: "\n"))
        }
        let rollover = detail.firstMatch.staticTexts.matching(identifier: "No rollover")
        guard result[0] == "Currency\nEUR", rollover.count == 1 else { return nil }
        result.append(rollover.firstMatch.label)
        return result
    }

    private func failure(_ message: String) -> NSError {
        NSError(domain: "VeyrandiUITests.BudgetVisibleEdit", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }

    private func retain(_ text: String, name: String) {
        let attachment = XCTAttachment(string: text)
        attachment.name = name; attachment.lifetime = .keepAlways; test.add(attachment)
    }

    private func image(_ pixels: CGImage, name: String) {
        let attachment = XCTAttachment(image: UIImage(cgImage: pixels))
        attachment.name = name; attachment.lifetime = .keepAlways; test.add(attachment)
    }

    private func capture(_ text: String) {
        retain(text + "\n" + app.debugDescription, name: "Visible Budget Edit complete original hierarchy")
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = "Visible Budget Edit original window"; attachment.lifetime = .keepAlways; test.add(attachment)
    }
}

@MainActor
private extension NativeBudgetVisibleEdit {
    func reveal(_ element: XCUIElement) throws {
        for _ in 0..<10 {
            if element.exists && element.isHittable { return }
            app.collectionViews["native.budget.form"].swipeUp()
        }
        throw failure("The same native editor field was not reachable within ten movements.")
    }

    func editorFacts(limit: String) throws -> [String] {
        let forms = app.collectionViews.matching(identifier: "native.budget.form")
        guard forms.firstMatch.waitForExistence(timeout: shellTimeout), forms.count == 1 else {
            throw failure("The unique native editor is missing.")
        }
        let name = app.textFields["native.budget.name"]
        for _ in 0..<10 where !name.exists || !name.isHittable { forms.firstMatch.swipeDown() }
        guard
            app.navigationBars.matching(identifier: "Edit budget").count == 1,
            app.textFields.matching(identifier: "native.budget.name").count == 1,
            app.textFields["native.budget.name"].value as? String == "Contrast limit",
            app.textFields["native.budget.limit"].value as? String == limit,
            !app.shellElement("native.budget.saved").exists
        else { throw failure("Wrong, missing or premature editor, original name or limit.") }
        let currency = app.shellElement("native.budget.currency")
        guard currency.exists,
            (currency.label + " " + (currency.value as? String ?? ""))
                .range(of: #"(?<![\p{L}\p{N}])EUR(?![\p{L}\p{N}])"#, options: .regularExpression) != nil
        else { throw failure("The editor must retain its original EUR currency.") }
        var facts: [String] = []
        for identifier in ["cycle", "interval", "anchor", "horizon", "rollover"] {
            let field = app.shellElement("native.budget." + identifier)
            try reveal(field)
            let description = try scheduleFact(identifier, field: field)
            facts.append(description)
        }
        capture("Same Budget \(rowID); editor name Contrast limit; EUR; limit \(limit); schedule \(facts)")
        return facts
    }

    func scheduleFact(_ identifier: String, field: XCUIElement) throws -> String {
        if ["anchor", "horizon"].contains(identifier) {
            let pickers = app.datePickers.matching(identifier: "native.budget." + identifier)
            guard pickers.count == 1 else { throw failure("The exact native DatePicker is missing or ambiguous.") }
            let buttons = pickers.firstMatch.children(matching: .button).matching(
                NSPredicate(format: "label == %@", "Date Picker"))
            let index = identifier == "anchor" ? 3 : 4
            guard buttons.count == 1, let value = buttons.firstMatch.value as? String, !value.isEmpty,
                let originalTerms, originalTerms[index].components(separatedBy: "\n").last == value
            else {
                throw failure("The bound DatePicker needs its unique child Button's exact original date value.")
            }
            return field.identifier + "\n" + value
        }
        let value = field.value as? String ?? ""
        let description = field.label + "\n" + value
        guard !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            identifier != "interval" || !value.isEmpty
        else {
            throw failure("An original native schedule fact is missing.")
        }
        return description
    }

    func closeEditor(_ original: BudgetEditBinding) throws -> String {
        try dismissEditor()
        return try originalDetail(original)
    }

    @discardableResult
    func originalDetail(_ original: BudgetEditBinding) throws -> String {
        let detail = app.collectionViews["native.budget.detail"]
        guard detail.waitForExistence(timeout: shellTimeout) else { throw failure("Budget detail was lost.") }
        let back = app.navigationBars["Contrast limit"].buttons.matching(identifier: "BackButton")
        guard back.count == 1, back.firstMatch.isHittable else {
            throw failure("The original native back route is missing.")
        }
        back.firstMatch.tap()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.row."))
        guard rows.firstMatch.waitForExistence(timeout: shellTimeout), rows.count == 1,
            rows.firstMatch.identifier == original.budget
        else { throw failure("The selected Budget UUID changed.") }
        let actual = rows.firstMatch.identifier
        rows.firstMatch.tap()
        guard detail.waitForExistence(timeout: shellTimeout),
            Self.terms(in: app) == originalTerms, sameControl(original)
        else {
            throw failure("The original Budget terms, identity or native Edit binding changed.")
        }
        return actual
    }

    func probeCorners(_ original: BudgetEditBinding, proof: inout BudgetEditProof) async throws {
        try originalDetail(original)
        let dark = try await test.waitForShellCanvas(in: app.staticTexts["€150.00"].firstMatch, appearance: .dark)
        guard dark, Self.currentProfile(in: app, darkCanvas: dark) == profile else {
            throw failure("The original native Dark profile must still hold before physical Edit proof.")
        }
        for (offsetX, offsetY) in [(-21.5, -21.5), (21.5, -21.5), (-21.5, 21.5), (21.5, 21.5)] {
            guard sameControl(original) else { throw failure("The original physical target moved before a corner.") }
            capture("Physical centered44 square \(original.target); inner-corner offset \(offsetX),\(offsetY)")
            let point = app.windows.firstMatch.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(
                    dx: original.frame.midX - original.window.minX + offsetX,
                    dy: original.frame.midY - original.window.minY + offsetY))
            point.tap()
            let facts = try editorFacts(limit: "150.00")
            guard originalEditorFacts == nil || originalEditorFacts == facts else {
                throw failure("A corner reached a different schedule.")
            }
            originalEditorFacts = facts
            let unchangedBudget = try closeEditor(original)
            proof.cornerBudgets.append(unchangedBudget)
            proof.cornerCancellationUnchanged.append(true)
        }
    }
}

@MainActor
private extension NativeBudgetVisibleEdit {
    @available(iOS 27, *)
    func activateWithVoiceOver(_ original: BudgetEditBinding, proof: inout BudgetEditProof) async throws {
        guard sameControl(original), !app.shellElement("native.budget.form").exists else {
            throw failure("The original native Edit route changed before VO selection.")
        }
        let title = app.navigationBars["Contrast limit"].staticTexts["Contrast limit"]
        guard title.exists, title.isHittable else { throw failure("A distinct visible native VO anchor is missing.") }
        title.tap()
        try await waitForSpeech { words in
            words == ["contrast", "limit"] || words == ["contrast", "limit", "heading"]
        }
        guard sameControl(original), !app.shellElement("native.budget.form").exists else {
            throw failure("An editor appeared before native Edit VO activation.")
        }
        app.buttons["native.budget.edit"].tap()
        try await waitForSpeech { $0 == ["edit", "button"] }
        guard BudgetEditAdmissionPolicy.speechMatches(speech), sameControl(original) else {
            throw failure("Exact fresh native Edit Button selection is missing.")
        }
        proof.speech = speech; proof.freshSelection = true
        app.buttons["native.budget.edit"].doubleTap()
        let forms = app.collectionViews.matching(identifier: "native.budget.form")
        guard forms.firstMatch.waitForExistence(timeout: shellTimeout), forms.count == 1,
            app.navigationBars.matching(identifier: "Edit budget").count == 1
        else {
            throw failure("Actual native VO activation did not open the unique Budget editor.")
        }
    }

    @available(iOS 27, *)
    func waitForSpeech(_ accepts: @escaping ([String]) -> Bool) async throws {
        speech = ""; matched = false; speechError = nil
        let expected = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in
                MainActor.assumeIsolated {
                    if self.matched || self.speechError != nil { return true }
                    guard !self.app.shellElement("native.budget.form").exists else {
                        self.speechError = self.failure("Premature editor before VoiceOver activation."); return true
                    }
                    do {
                        self.speech = try XCUIDevice.shared.voiceOverService.currentSpeech().utterance
                        let words = self.speech.lowercased().components(
                            separatedBy: CharacterSet.alphanumerics.inverted
                        )
                        .filter { !$0.isEmpty }
                        self.matched = accepts(words)
                        return self.matched
                    } catch let error as XCUIVoiceOverService.Error where error.code == .noSpeech {
                        return false
                    } catch { self.speechError = error; return true }
                }
            }, object: nil)
        let result = await XCTWaiter.fulfillment(of: [expected], timeout: shellTimeout)
        capture("Exact native VO selection: \(speech); waiter: \(result)")
        if let speechError { throw speechError }
        guard result == .completed, matched else { throw failure("Native exact speech proof did not complete.") }
    }

    @available(iOS 27, *)
    @discardableResult
    func restoreVoiceOver(to requested: Bool? = nil) -> Bool {
        guard let initial = initialVoiceOver else { return false }
        let expected = requested ?? initial
        let service = XCUIDevice.shared.voiceOverService
        do {
            if service.isEnabled != expected {
                if expected { try service.enable() } else { try service.disable() }
            }
            guard service.isEnabled == expected else { throw failure("Original VoiceOver restoration failed.") }
            retain(
                "Initial VO: \(initial); requested: \(expected); actual: \(service.isEnabled)",
                name: "Visible Edit VO cleanup")
            return true
        } catch { XCTFail("Visible Edit VoiceOver cleanup failed: \(error)"); return false }
    }

    func correctAndReopen(_ original: BudgetEditBinding, proof: inout BudgetEditProof) async throws {
        let before = try editorFacts(limit: "150.00")
        guard before == originalEditorFacts else { throw failure("VO activated a different original editor state.") }
        // UUID is bound through the unique native detail route, not an internal editor metadata read.
        proof.editorBudget = original.budget; proof.originalFacts = true
        let form = app.collectionViews["native.budget.form"]
        let amount = app.textFields["native.budget.limit"]
        for _ in 0..<10 where !amount.exists || !amount.isHittable { form.swipeDown() }
        guard amount.exists, amount.isHittable else { throw failure("The exact original limit is not actionable.") }
        amount.tap()
        await test.replaceSoftwareBudgetInput(amount, with: "200", previous: "150.00", in: app)
        guard amount.value as? String == "200" else { throw failure("Native amount replacement changed raw input.") }
        await test.completeNativeBudgetInput(amount, raw: "200", in: app, numeric: true)
        let save = app.buttons["native.budget.save"]
        guard await test.waitForNativeAction(save, in: app) else { throw failure("Native Save is not ready.") }
        save.tap()
        try requireAcknowledgedSave()
        proof.saved = true
        app.buttons["native.budget.done"].tap()
        app.terminate(); app.launchArguments = launchArguments; app.launch()
        test.shellTabButton(.planning, in: app).tap()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.budget.row."))
        guard rows.firstMatch.waitForExistence(timeout: shellTimeout), rows.count == 1,
            rows.firstMatch.identifier == original.budget, rows.firstMatch.label.contains("Contrast limit")
        else { throw failure("The exact original Budget UUID was not retained after relaunch.") }
        let reopenedID = rows.firstMatch.identifier
        rows.firstMatch.tap()
        guard app.shellElement("native.budget.detail").waitForExistence(timeout: shellTimeout),
            let terms = Self.terms(in: app), let originalTerms,
            terms[0] == originalTerms[0], terms[1] == "Limit\n€200.00",
            Array(terms.dropFirst(2)) == Array(originalTerms.dropFirst(2))
        else { throw failure("The corrected limit or unchanged original currency/schedule/dates was not retained.") }
        proof.reopenedBudget = reopenedID
        app.buttons["native.budget.edit"].tap()
        let after = try editorFacts(limit: "200.00")
        guard after == before else { throw failure("The same Budget's original schedule changed after Save/relaunch.") }
        try dismissEditor()
        proof.reopenedFacts = true
    }
    func requireAcknowledgedSave() throws {
        guard app.shellElement("native.budget.saved").waitForExistence(timeout: shellTimeout),
            app.shellElement("native.budget.saved.name").label.contains("Contrast limit"),
            app.shellElement("native.budget.saved.currency").label.contains("EUR"),
            app.shellElement("native.budget.saved.limit").label.contains("€200.00")
        else { throw failure("No acknowledged Saved correction with original name and EUR currency.") }
    }

    func dismissEditor() throws {
        let cancel = app.navigationBars["Edit budget"].buttons["Cancel"]
        guard cancel.exists && cancel.isEnabled && cancel.isHittable else {
            throw failure("Native Cancel unavailable.")
        }
        cancel.tap()
        let discard = app.buttons["Discard changes"]
        guard discard.waitForExistence(timeout: shellTimeout), discard.isEnabled, discard.isHittable else {
            throw failure("Native explicit discard is unavailable.")
        }
        discard.tap()
        guard app.shellElement("native.budget.form").waitForNonExistence(timeout: shellTimeout) else {
            throw failure("Cancellation did not close the editor.")
        }
    }

}
