import UIKit
import XCTest

struct BudgetContrastIdentity: Equatable, Hashable {
    let period: String
    let metric: String

    static func parse(_ identifier: String?) -> Self? {
        guard let identifier else { return nil }
        let parts = identifier.components(separatedBy: ".")
        guard parts.count == 6, parts.starts(with: ["native", "budget", "period"]),
            let uuid = UUID(uuidString: parts[3]), uuid.uuidString == parts[3], ["label", "value"].contains(parts[5]),
            ["spending", "carry", "remaining"].contains(parts[4])
        else { return nil }
        return Self(period: parts[3], metric: parts[4])
    }

    var prefix: String { "native.budget.period." + period }
    var valueID: String { prefix + "." + metric + ".value" }
    var labelID: String { prefix + "." + metric + ".label" }
    var headerID: String { prefix + ".header" }
    var label: String {
        switch metric {
        case "spending": "Spending"
        case "carry": "Outgoing carry"
        default: "Remaining"
        }
    }
}

struct BudgetContrastObservation {
    let identity: BudgetContrastIdentity
    let header: String
    let value: String
    let row: CGRect
    let labelFrame: CGRect
    let valueFrame: CGRect
    let headerFrame: CGRect
    let window: CGRect
    let viewport: CGRect
    let tab: CGRect

    func frame(for identifier: String) -> CGRect? {
        switch identifier {
        case identity.labelID: labelFrame
        case identity.valueID: valueFrame
        default: nil
        }
    }

    func text(for identifier: String) -> String? {
        switch identifier {
        case identity.labelID: identity.label
        case identity.valueID: value
        default: nil
        }
    }

    var finite: Bool {
        [row, labelFrame, valueFrame, headerFrame, window, viewport, tab].allSatisfy {
            !$0.isEmpty && !$0.isNull && !$0.isInfinite
                && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
        }
    }
}

enum BudgetContrastAdmissionPolicy {
    static func admits(
        contrast: Bool, identifier: String?, reported: CGRect?, reportedText: String?,
        observation: BudgetContrastObservation?, expectedValue: String?, alreadyAdmitted: Set<String> = []
    ) -> Bool {
        guard contrast, let identifier, let identity = BudgetContrastIdentity.parse(identifier),
            let reported, let observation, observation.finite, identity == observation.identity,
            reported == observation.frame(for: identifier), reportedText == observation.text(for: identifier),
            let expectedValue, !expectedValue.isEmpty, observation.value == expectedValue,
            !alreadyAdmitted.contains(identifier), !observation.header.isEmpty, !observation.value.isEmpty,
            observation.window.contains(reported), observation.tab.contains(reported),
            observation.viewport.contains(observation.headerFrame),
            observation.tab.minY >= observation.viewport.maxY,
            observation.row.contains(observation.labelFrame), observation.row.contains(observation.valueFrame)
        else { return false }
        return true
    }

    static func proofMatches(
        original: BudgetContrastObservation, current: BudgetContrastObservation,
        valueContrast: Double, labelContrast: Double?, reportedIDs: Set<String>
    ) -> Bool {
        current.finite && original.identity == current.identity && original.header == current.header
            && original.value == current.value && original.window == current.window && original.tab == current.tab
            && current.viewport.contains(current.row)
            && current.viewport.contains(current.labelFrame) && current.viewport.contains(current.valueFrame)
            && current.row.contains(current.labelFrame) && current.row.contains(current.valueFrame)
            && !current.tab.intersects(current.row) && valueContrast.isFinite && valueContrast >= 4.5
            && !reportedIDs.isEmpty
            && reportedIDs.isSubset(of: [original.identity.valueID, original.identity.labelID])
            && (!reportedIDs.contains(original.identity.labelID)
                || labelContrast.map { $0.isFinite && $0 >= 4.5 } == true)
    }

    static func supportsTraversal(
        _ row: BudgetContrastObservation, period: String?, headers: [(period: String, label: String)],
        expectedValue: String
    ) -> Bool {
        let boundHeaders = headers.filter { $0.period == period }
        return row.finite && row.identity.period == period
            && BudgetContrastIdentity.parse(row.identity.valueID) == row.identity
            && boundHeaders.count == 1 && boundHeaders[0].label == row.header
            && !expectedValue.isEmpty && row.value == expectedValue
            && row.window.contains(row.viewport) && row.viewport.contains(row.row)
            && row.viewport.contains(row.labelFrame) && row.viewport.contains(row.valueFrame)
            && row.row.contains(row.labelFrame) && row.row.contains(row.valueFrame)
            && !row.tab.intersects(row.row)
    }

    static func requireComplete(admitted: Set<String>, verified: Set<String>) throws {
        guard admitted == verified else {
            throw NSError(
                domain: "VeyrandiUITests.BudgetContrast", code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey: "Every conditionally handled issue needs native VO and pixel proof."
                ])
        }
    }
}

struct BudgetContrastTraversal {
    var verified: Set<String> = []
    private(set) var activePeriod: String?
    private var pending: BudgetContrastObservation?
    private var pendingUnreported: BudgetContrastObservation?
    var unreportedRows: [(observation: BudgetContrastObservation, expectedValue: String)] = []

    mutating func consume(
        _ speech: String, headers: [(period: String, label: String)], candidates: [BudgetContrastObservation]
    ) -> BudgetContrastObservation? {
        let exact = speech.trimmingCharacters(in: .whitespacesAndNewlines)
        let spoken = headers.filter { exact == $0.label || exact == $0.label + " Heading" }
        let bound = unreportedRows.filter {
            BudgetContrastAdmissionPolicy.supportsTraversal(
                $0.observation, period: activePeriod, headers: headers, expectedValue: $0.expectedValue)
        }.map(\.observation)
        if spoken.count == 1 {
            activePeriod = spoken[0].period; pending = nil; pendingUnreported = nil
        } else if spoken.isEmpty, let target = pending, exact == target.value {
            pending = nil
            return target
        } else if spoken.isEmpty, let previous = pendingUnreported {
            let matching = bound.filter {
                $0.identity == previous.identity && $0.header == previous.header && $0.value == previous.value
                    && $0.window == previous.window && $0.tab == previous.tab
                    && $0.viewport == previous.viewport
            }
            pendingUnreported = nil
            if exact != previous.value || matching.count != 1 { activePeriod = nil }
        } else if spoken.isEmpty {
            let matching = candidates.filter { $0.identity.period == activePeriod && exact == $0.identity.label }
            let context = bound.filter { exact == $0.identity.label }
            if matching.count == 1 {
                pending = matching[0]; pendingUnreported = nil
            } else if matching.isEmpty, context.count == 1 {
                pending = nil; pendingUnreported = context[0]
            } else {
                activePeriod = nil; pending = nil; pendingUnreported = nil
            }
        } else {
            activePeriod = nil; pending = nil; pendingUnreported = nil
        }
        return nil
    }
}

/// Handler admission is provisional. Only revalidate() can complete this conditional test boundary.
@MainActor
final class NativeBudgetContrastAdjudication {
    private let app: XCUIApplication
    private let anchor: XCUIElement
    private let test: XCTestCase
    private let expectedValues: [String: String]
    private var admitted: [String: BudgetContrastObservation] = [:]
    private var anchorSpeech = ""
    private var anchorMatched = false
    private var speechError: (any Error)?

    init(app: XCUIApplication, anchor: XCUIElement, expectedValues: [String: String], test: XCTestCase) {
        self.app = app; self.anchor = anchor; self.expectedValues = expectedValues; self.test = test
    }

    func admit(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        let element = issue.element
        let observation = element.flatMap { observe($0.identifier) }
        let accepted =
            element?.elementType == .staticText
            && BudgetContrastAdmissionPolicy.admits(
                contrast: issue.auditType == .contrast, identifier: element?.identifier,
                reported: element?.frame, reportedText: element?.label, observation: observation,
                expectedValue: observation.flatMap { expectedValues[$0.identity.metric] },
                alreadyAdmitted: Set(admitted.keys))
        retain(
            "Conditional admission: \(accepted); associated ID: \(element?.identifier ?? "nil"); "
                + "observation: \(String(reflecting: observation))", name: "Budget original issue admission decision")
        guard accepted, let observation, let element else { return false }
        admitted[element.identifier] = observation
        return true
    }

    private var rowCandidates: [BudgetContrastObservation] {
        Dictionary(grouping: admitted.values, by: { $0.identity.valueID }).values.compactMap(\.first)
            .sorted { $0.identity.valueID < $1.identity.valueID }
    }

    func revalidate() async throws {
        guard !admitted.isEmpty else { return }
        guard #available(iOS 27, *) else {
            throw failure("Conditional findings require the public iOS 27 VoiceOver service; no proof was obtained.")
        }
        do {
            try await traverse()
        } catch {
            capture(step: -1, speech: "Native revalidation failed: \(error)")
            throw error
        }
    }

    private func observe(_ identifier: String) -> BudgetContrastObservation? {
        guard let identity = BudgetContrastIdentity.parse(identifier) else { return nil }
        let details = app.collectionViews.matching(identifier: "native.budget.detail")
        guard details.count == 1 else { return nil }
        let detail = details.firstMatch
        let values = detail.staticTexts.matching(identifier: identity.valueID)
        let labels = detail.staticTexts.matching(identifier: identity.labelID)
        let headers = detail.staticTexts.matching(identifier: identity.headerID)
        let rows = detail.cells.containing(.staticText, identifier: identity.valueID)
        let bars = app.navigationBars.containing(.button, identifier: "native.budget.edit")
        let window = app.windows.firstMatch.frame
        let tabs = app.tabBars.allElementsBoundByIndex.filter { !$0.frame.isEmpty && $0.frame.intersects(window) }
        guard values.count == 1, labels.count == 1, headers.count == 1, rows.count == 1, bars.count == 1,
            tabs.count == 1, labels.firstMatch.label == identity.label,
            rows.firstMatch.staticTexts.count == 2,
            Set(rows.firstMatch.staticTexts.allElementsBoundByIndex.map(\.identifier))
                == Set([identity.valueID, identity.labelID])
        else { return nil }
        let top = max(window.minY, bars.firstMatch.frame.maxY)
        let bottom = min(window.maxY, tabs[0].frame.minY)
        guard bottom > top else { return nil }
        return BudgetContrastObservation(
            identity: identity, header: headers.firstMatch.label, value: values.firstMatch.label,
            row: rows.firstMatch.frame, labelFrame: labels.firstMatch.frame, valueFrame: values.firstMatch.frame,
            headerFrame: headers.firstMatch.frame, window: window,
            viewport: CGRect(x: window.minX, y: top, width: window.width, height: bottom - top), tab: tabs[0].frame)
    }

    @available(iOS 27, *)
    private func traverse() async throws {
        let service = XCUIDevice.shared.voiceOverService
        let initial = service.isEnabled
        test.addTeardownBlock { @MainActor in self.restoreVoiceOver(initial: initial) }
        defer { restoreVoiceOver(initial: initial) }
        if !initial { try service.enable() }
        guard let first = rowCandidates.first, let clear = observe(first.identity.valueID),
            clear.viewport.contains(anchor.frame),
            anchor.isHittable
        else {
            throw failure("The original visible audit header must remain actionable before the one VO selection.")
        }
        let expectedAnchor = anchor.label
        anchor.tap()
        let expected = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in
                MainActor.assumeIsolated { self.readAnchor(expectedAnchor) }
            }, object: nil)
        let result = await XCTWaiter.fulfillment(of: [expected], timeout: shellTimeout)
        capture(step: 0, speech: anchorSpeech)
        if let speechError { throw speechError }
        guard result == .completed && anchorMatched else { throw failure("Actual speech did not prove anchor focus.") }
        var state = BudgetContrastTraversal()
        for step in 0...40 {
            let speech = step == 0 ? anchorSpeech : try service.moveForward().utterance
            if step > 0 { capture(step: step, speech: speech) }
            try consume(speech, state: &state)
            if state.verified.count == admitted.count { break }
        }
        try BudgetContrastAdmissionPolicy.requireComplete(
            admitted: Set(admitted.keys), verified: state.verified)
    }

    @available(iOS 27, *)
    private func restoreVoiceOver(initial: Bool) {
        let service = XCUIDevice.shared.voiceOverService
        do {
            if service.isEnabled != initial {
                if initial { try service.enable() } else { try service.disable() }
            }
            XCTAssertEqual(service.isEnabled, initial)
            self.retain("Original VoiceOver: \(initial); restored: \(service.isEnabled)", name: "Budget VO cleanup")
        } catch { XCTFail("Restoring original VoiceOver failed: \(error)") }
    }

    private func consume(_ speech: String, state: inout BudgetContrastTraversal) throws {
        let headers = app.collectionViews["native.budget.detail"].staticTexts.allElementsBoundByIndex.filter {
            let parts = $0.identifier.components(separatedBy: ".")
            return parts.count == 5 && parts.starts(with: ["native", "budget", "period"])
                && UUID(uuidString: parts[3]) != nil && parts[4] == "header"
        }
        let known = headers.map { (period: $0.identifier.components(separatedBy: ".")[3], label: $0.label) }
        state.unreportedRows = expectedValues.sorted { $0.key < $1.key }.compactMap { metric, expected in
            guard let period = state.activePeriod else { return nil }
            let identity = BudgetContrastIdentity(period: period, metric: metric)
            guard !admitted.values.contains(where: { $0.identity == identity }),
                let observation = observe(identity.valueID)
            else { return nil }
            return (observation: observation, expectedValue: expected)
        }
        if let target = state.consume(speech, headers: known, candidates: rowCandidates) {
            state.verified.formUnion(try verify(target))
        }
    }

    @available(iOS 27, *)
    private func readAnchor(_ expected: String) -> Bool {
        if anchorMatched || speechError != nil { return true }
        do {
            anchorSpeech = try XCUIDevice.shared.voiceOverService.currentSpeech().utterance
            anchorMatched = headerSpeech(anchorSpeech, equals: expected)
            return anchorMatched
        } catch let error as XCUIVoiceOverService.Error where error.code == .noSpeech {
            return false
        } catch {
            speechError = error
            return true
        }
    }

    private func verify(_ original: BudgetContrastObservation) throws -> Set<String> {
        let identity = original.identity
        let reports = admitted.filter { $0.value.identity == identity }
        let reportedIDs = Set(reports.keys)
        guard let current = observe(identity.valueID) else { throw failure("The admitted row identity was lost.") }
        guard current.viewport.contains(current.row), current.viewport.contains(current.valueFrame) else {
            throw failure("The spoken admitted row must be fully revealed above native chrome.")
        }
        let valueRatio = try measure(
            app.staticTexts[identity.valueID], expected: original.value, name: "value")
        let labelRatio =
            try reportedIDs.contains(identity.labelID)
            ? measure(app.staticTexts[identity.labelID], expected: identity.label, name: "label") : nil
        retain(
            "Original: \(original); revealed: \(current); reports: \(reportedIDs.sorted()); "
                + "value contrast: \(valueRatio); label contrast: \(String(describing: labelRatio)); floor: 4.5",
            name: "Budget conditional exact-row proof")
        guard
            reports.allSatisfy({ identifier, observation in
                BudgetContrastAdmissionPolicy.proofMatches(
                    original: observation, current: current, valueContrast: valueRatio, labelContrast: labelRatio,
                    reportedIDs: [identifier])
            })
        else {
            throw failure("Same complete row, native value proof and every reported label need the original 4.5 floor.")
        }
        return reportedIDs
    }

    private func measure(_ element: XCUIElement, expected: String, name: String) throws -> Double {
        let pixels = try XCTUnwrap(element.screenshot().image.cgImage)
        let full = XCTAttachment(image: UIImage(cgImage: pixels))
        full.name = "Adjudicated same-row original native \(name) pixels"
        full.lifetime = .keepAlways; test.add(full)
        let glyphs = try NativeExactValuePixels.exactValue(expected, in: pixels)
        let ratio = try NativeExactValuePixels.contrast(glyphs)
        let measured = XCTAttachment(image: UIImage(cgImage: glyphs))
        measured.name = "Adjudicated same-row native \(name) glyphs"
        measured.lifetime = .keepAlways; test.add(measured)
        return ratio
    }

    private func exactSpeech(_ speech: String, equals label: String) -> Bool {
        speech.trimmingCharacters(in: .whitespacesAndNewlines) == label
    }

    private func headerSpeech(_ speech: String, equals label: String) -> Bool {
        exactSpeech(speech, equals: label) || exactSpeech(speech, equals: label + " Heading")
    }

    private func retain(_ value: String, name: String) {
        let attachment = XCTAttachment(string: value)
        attachment.name = name; attachment.lifetime = .keepAlways; test.add(attachment)
    }

    private func capture(step: Int, speech: String) {
        retain(
            "Step \(step); actual speech: \(String(reflecting: speech)); "
                + "bound targets: \(admitted.mapValues { observe($0.identity.valueID) })\n" + app.debugDescription,
            name: "Budget conditional native traversal \(step)")
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = "Budget conditional original full screen \(step)"; image.lifetime = .keepAlways; test.add(image)
    }

    private func failure(_ message: String) -> NSError {
        NSError(domain: "VeyrandiUITests.BudgetContrast", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }
}

@MainActor
final class NativeBudgetContrastAdmissionTests: XCTestCase {
    private let identity = BudgetContrastIdentity(period: "00000000-0000-0000-0000-000000000001", metric: "spending")

    /// These opaque sRGB cores test the measurement algorithm, not installed native UI contrast.
    func testNativeGlyphContrastMeasuresBothPolaritiesWithoutRelaxingFloor() throws {
        let pairs: [(UInt8, UInt8)] = [(255, 0), (0, 255)]
        for (background, foreground) in pairs {
            let image = try contrastFixture(background: background, foreground: foreground)
            XCTAssertEqual(try NativeExactValuePixels.contrast(image), 21, accuracy: 0.000000000001)
        }
        let darkOnLight = try NativeExactValuePixels.contrast(contrastFixture(background: 128, foreground: 96))
        let lightOnDark = try NativeExactValuePixels.contrast(contrastFixture(background: 96, foreground: 128))
        XCTAssertGreaterThan(darkOnLight, 1)
        XCTAssertGreaterThan(lightOnDark, 1)
        XCTAssertLessThan(darkOnLight, 4.5)
        XCTAssertLessThan(lightOnDark, 4.5)
        XCTAssertEqual(darkOnLight, lightOnDark, accuracy: 0.000000000001)
    }

    func testOnlyFullyOccludedIdentifiedContrastLeafIsAdmitted() throws {
        let candidate = observation()
        for identifier in [identity.valueID, identity.labelID] {
            XCTAssertTrue(admit(identifier, observed: candidate))
            XCTAssertFalse(admit(identifier, observed: observation(visible: true)))
            XCTAssertFalse(admit(identifier, observed: observation(leafY: 175)))
            XCTAssertFalse(admit(identifier, observed: candidate, contrast: false))
            XCTAssertFalse(admit(identifier, observed: candidate, text: "Wrong financial text"))
            XCTAssertFalse(admit(identifier, observed: candidate, duplicate: true))
            XCTAssertFalse(admit(identifier, observed: candidate, expectedValue: nil))
            XCTAssertFalse(admit(identifier, observed: observation(value: "Unavailable")))
            XCTAssertFalse(admit(identifier, observed: observation(period: "00000000-0000-0000-0000-000000000002")))
            XCTAssertFalse(
                BudgetContrastAdmissionPolicy.admits(
                    contrast: true, identifier: identifier, reported: candidate.frame(for: identifier),
                    reportedText: candidate.text(for: identifier), observation: nil, expectedValue: "€0.00"))
        }
        let carry = observation(metric: "carry")
        XCTAssertTrue(admit(carry.identity.labelID, observed: carry))
        XCTAssertFalse(admit(carry.identity.labelID, observed: carry, text: "Spending"))
        XCTAssertFalse(admit("€0.00", observed: candidate))
        XCTAssertFalse(admit(identity.valueID + ".unknown", observed: candidate))
        XCTAssertFalse(admit(identity.labelID, observed: observation(labelY: 175, rowHeight: 35)))
        XCTAssertFalse(admit(identity.labelID, observed: observation(labelY: 100, rowHeight: 100)))
        XCTAssertFalse(
            BudgetContrastAdmissionPolicy.admits(
                contrast: true, identifier: nil, reported: candidate.valueFrame,
                reportedText: candidate.value, observation: candidate, expectedValue: "€0.00"))
        XCTAssertFalse(
            BudgetContrastAdmissionPolicy.admits(
                contrast: true, identifier: identity.labelID, reported: candidate.labelFrame,
                reportedText: nil, observation: candidate, expectedValue: "€0.00"))
        XCTAssertFalse(
            BudgetContrastAdmissionPolicy.admits(
                contrast: true, identifier: identity.labelID, reported: candidate.valueFrame,
                reportedText: identity.label, observation: candidate, expectedValue: "€0.00"))
        XCTAssertTrue(
            BudgetContrastAdmissionPolicy.admits(
                contrast: true, identifier: identity.labelID, reported: candidate.labelFrame,
                reportedText: identity.label, observation: candidate, expectedValue: "€0.00",
                alreadyAdmitted: [identity.valueID]))
    }

    func testAdmissionAloneCannotCompleteAndChangedOrInvisibleProofFails() throws {
        let original = observation(), visible = observation(visible: true)
        XCTAssertFalse(proof(original, current: original))
        XCTAssertTrue(proof(original, current: visible, value: 4.5))
        XCTAssertFalse(proof(original, current: visible, value: 4.49))
        XCTAssertFalse(proof(original, current: observation(visible: true, rowHeight: 5)))
        XCTAssertFalse(proof(original, current: observation(visible: true, value: "€1.00")))
        XCTAssertFalse(
            proof(original, current: observation(visible: true, period: "00000000-0000-0000-0000-000000000002")))
        let both: Set<String> = [identity.valueID, identity.labelID]
        XCTAssertFalse(proof(original, current: visible, reports: both))
        XCTAssertFalse(proof(original, current: visible, label: 4.49, reports: both))
        XCTAssertFalse(proof(original, current: visible, value: 4.49, label: 21, reports: both))
        XCTAssertTrue(proof(original, current: visible, label: 4.5, reports: both))
        XCTAssertFalse(proof(original, current: visible, reports: [identity.labelID]))
        XCTAssertFalse(proof(original, current: visible, value: 4.49, label: 21, reports: [identity.labelID]))
        XCTAssertTrue(proof(original, current: visible, label: 4.5, reports: [identity.labelID]))
        XCTAssertFalse(proof(original, current: visible, label: 21, reports: ["unknown"]))
        XCTAssertThrowsError(try BudgetContrastAdmissionPolicy.requireComplete(admitted: both, verified: []))
        XCTAssertThrowsError(
            try BudgetContrastAdmissionPolicy.requireComplete(admitted: both, verified: [identity.valueID]))
        XCTAssertThrowsError(
            try BudgetContrastAdmissionPolicy.requireComplete(admitted: both, verified: [identity.labelID]))
        XCTAssertThrowsError(
            try BudgetContrastAdmissionPolicy.requireComplete(admitted: both, verified: [identity.valueID + ".other"]))
        XCTAssertNoThrow(try BudgetContrastAdmissionPolicy.requireComplete(admitted: both, verified: both))
    }

    func testUnknownSpeechInvalidatesThePeriodBeforeMetricAndValueProof() {
        let candidate = observation()
        let headers = [(period: identity.period, label: candidate.header)]
        var stale = BudgetContrastTraversal()
        for speech in [candidate.header + " Heading", "Unknown period", "Spending", "€0.00"] {
            XCTAssertNil(stale.consume(speech, headers: headers, candidates: [candidate]))
        }
        var consecutive = BudgetContrastTraversal()
        XCTAssertNil(consecutive.consume(candidate.header + " Heading", headers: headers, candidates: [candidate]))
        XCTAssertNil(consecutive.consume("Spending", headers: headers, candidates: [candidate]))
        XCTAssertEqual(
            consecutive.consume("€0.00", headers: headers, candidates: [candidate])?.identity, identity)
        var interrupted = BudgetContrastTraversal()
        for speech in [candidate.header + " Heading", "Spending", "Unknown focus", "€0.00"] {
            XCTAssertNil(interrupted.consume(speech, headers: headers, candidates: [candidate]))
        }

        let carry = observation(metric: "carry")
        let spending = observation(visible: true)
        var throughUnreported = BudgetContrastTraversal()
        throughUnreported.unreportedRows = [(spending, "€0.00")]
        for speech in [candidate.header + " Heading", "Spending", "€0.00", "Outgoing carry"] {
            XCTAssertNil(throughUnreported.consume(speech, headers: headers, candidates: [carry]))
        }
        XCTAssertTrue(throughUnreported.verified.isEmpty, "Unreported rows cannot verify an admitted finding.")
        XCTAssertEqual(
            throughUnreported.consume("€0.00", headers: headers, candidates: [carry])?.identity, carry.identity)

        for invalid in [
            observation(visible: true, period: "00000000-0000-0000-0000-000000000002"),
            observation(visible: true, value: "€1.00"), observation(visible: true, rowHeight: 5),
            observation(leafY: 175),
        ] {
            var rejected = BudgetContrastTraversal()
            rejected.unreportedRows = [(invalid, "€0.00")]
            for speech in [candidate.header + " Heading", "Spending", "€0.00", "Outgoing carry", "€0.00"] {
                XCTAssertNil(rejected.consume(speech, headers: headers, candidates: [carry]))
            }
        }
        for interruptedSpeech in ["Unknown focus", "€1.00", "Remaining", "Outgoing carry"] {
            var rejected = BudgetContrastTraversal()
            rejected.unreportedRows = [(spending, "€0.00")]
            for speech in [candidate.header + " Heading", "Spending", interruptedSpeech, "Outgoing carry", "€0.00"] {
                XCTAssertNil(rejected.consume(speech, headers: headers, candidates: [carry]))
            }
        }
        var duplicate = BudgetContrastTraversal()
        duplicate.unreportedRows = [(spending, "€0.00"), (spending, "€0.00")]
        for speech in [candidate.header + " Heading", "Spending", "€0.00", "Outgoing carry", "€0.00"] {
            XCTAssertNil(duplicate.consume(speech, headers: headers, candidates: [carry]))
        }
        var lost = BudgetContrastTraversal()
        lost.unreportedRows = [(spending, "€0.00")]
        XCTAssertNil(lost.consume(candidate.header + " Heading", headers: headers, candidates: [carry]))
        XCTAssertNil(lost.consume("Spending", headers: headers, candidates: [carry]))
        lost.unreportedRows = []
        for speech in ["€0.00", "Outgoing carry", "€0.00"] {
            XCTAssertNil(lost.consume(speech, headers: headers, candidates: [carry]))
        }
    }

    private func contrastFixture(background: UInt8, foreground: UInt8) throws -> CGImage {
        var pixels: [UInt8] = []
        for index in 0..<256 {
            let column = index % 16, row = index / 16
            // A32-pixel flat core exceeds the unchanged12-pixel requirement; background remains dominant.
            let component = (6..<10).contains(column) && (4..<12).contains(row) ? foreground : background
            pixels.append(contentsOf: [component, component, component, 255])
        }
        let colorSpace = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        let provider = try XCTUnwrap(CGDataProvider(data: Data(pixels) as CFData))
        return try XCTUnwrap(
            CGImage(
                width: 16, height: 16, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: 64,
                space: colorSpace,
                bitmapInfo: CGBitmapInfo(
                    rawValue: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue),
                provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent))
    }

    private func admit(
        _ identifier: String, observed: BudgetContrastObservation, text: String? = nil,
        duplicate: Bool = false, contrast: Bool = true, expectedValue: String? = "€0.00"
    ) -> Bool {
        BudgetContrastAdmissionPolicy.admits(
            contrast: contrast, identifier: identifier, reported: observed.frame(for: identifier),
            reportedText: text ?? observed.text(for: identifier), observation: observed, expectedValue: expectedValue,
            alreadyAdmitted: duplicate ? [identifier] : [])
    }

    private func proof(
        _ original: BudgetContrastObservation, current: BudgetContrastObservation,
        value: Double = 21, label: Double? = nil, reports: Set<String>? = nil
    ) -> Bool {
        BudgetContrastAdmissionPolicy.proofMatches(
            original: original, current: current, valueContrast: value, labelContrast: label,
            reportedIDs: reports ?? [identity.valueID])
    }

    private func observation(
        visible: Bool = false, value: String = "€0.00", period: String = "00000000-0000-0000-0000-000000000001",
        leafY: CGFloat? = nil, labelY: CGFloat? = nil, rowHeight: CGFloat = 25, metric: String = "spending"
    ) -> BudgetContrastObservation {
        let valueTop = leafY ?? (visible ? 100 : 185), labelTop = labelY ?? valueTop
        return BudgetContrastObservation(
            identity: BudgetContrastIdentity(period: period, metric: metric),
            header: "First period", value: value,
            row: CGRect(x: 0, y: min(valueTop, labelTop) - 5, width: 100, height: rowHeight),
            labelFrame: CGRect(x: 10, y: labelTop, width: 30, height: 10),
            valueFrame: CGRect(x: 70, y: valueTop, width: 20, height: 10),
            headerFrame: CGRect(x: 0, y: 120, width: 100, height: 20),
            window: CGRect(x: 0, y: 0, width: 100, height: 200),
            viewport: CGRect(x: 0, y: 20, width: 100, height: 160), tab: CGRect(x: 0, y: 180, width: 100, height: 20))
    }
}

/// Main's separate conditional journey retains its original simultaneous-readout framing.
@MainActor
enum NativeBudgetConditionalFraming {
    static func frame(
        _ app: XCUIApplication, heading: XCUIElement, amount: XCUIElement, caption: XCUIElement, center: CGRect,
        test: XCTestCase
    ) throws -> Bool {
        let originalHeading = heading.label
        var previous: (geometry: ConditionalBudgetAuditGeometry, travel: CGFloat)?
        for movement in 0...10 {
            let sameHeading = heading.label == originalHeading
            XCTAssertTrue(sameHeading, "Position the selected original period, without replacing it.")
            guard sameHeading else { return false }
            let window = app.windows.firstMatch
            let detail = app.collectionViews["native.budget.detail"]
            let bars = app.navigationBars.matching(identifier: "Contrast limit")
            XCTAssertEqual(bars.count, 1)
            guard bars.count == 1 else { return false }
            let frame = detail.frame.intersection(window.frame)
            var top = max(frame.minY, bars.firstMatch.frame.maxY)
            var bottom = frame.maxY
            for bar in app.tabBars.allElementsBoundByIndex where frame.intersects(bar.frame) {
                let visible = frame.intersection(bar.frame)
                if visible.midY < frame.midY {
                    top = max(top, visible.maxY)
                } else {
                    bottom = min(bottom, visible.minY)
                }
            }
            let content = CGRect(x: frame.minX, y: top, width: frame.width, height: bottom - top)
            let text = try detail.snapshot().allDescendants.filter {
                $0.elementType == .staticText
                    && !$0.allDescendants.contains { $0.elementType == .staticText }
            }.map(\.frame).filter { !$0.isEmpty }
            let geometry = ConditionalBudgetAuditGeometry(
                window: frame, content: content, center: center, heading: heading.frame,
                required: [amount.frame, caption.frame], text: text)
            let observation = XCTAttachment(string: "movement: \(movement)/10; \(geometry)")
            observation.name = "Complete Budget audit frame \(movement)"; observation.lifetime = .keepAlways
            test.add(observation)
            if geometry.isComplete(after: 0) { return true }
            guard movement < 10, content.height > 88 else { break }
            let displacement: CGFloat?
            if !center.contains(heading.frame) {
                displacement = heading.frame.midY < center.midY ? 100 : -100
            } else {
                displacement = geometry.displacement
            }
            guard let displacement else { break }
            let travel = geometry.touchTravel(displacement, after: previous)
            let distance = min(abs(travel), content.height * 0.8, content.height - 88)
            guard distance > 0 else { break }
            previous = (geometry, displacement > 0 ? distance : -distance)
            let startY = displacement > 0 ? content.minY + 44 : content.maxY - 44
            let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: content.midX - window.frame.minX, dy: startY - window.frame.minY))
            let gesture = XCTAttachment(
                string: "requested vertical displacement: \(displacement); distance: \(distance)")
            gesture.name = "Budget audit native movement \(movement + 1)"; gesture.lifetime = .keepAlways
            test.add(gesture)
            start.press(
                forDuration: 0.05,
                thenDragTo: start.withOffset(CGVector(dx: 0, dy: displacement > 0 ? distance : -distance)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        captureScreen(app, name: "Incomplete Budget contrast frame", test: test)
        XCTFail("Keep the original measured facts clear and every window-intersecting detail text frame complete.")
        return false
    }

    private static func captureScreen(_ app: XCUIApplication, name: String, test: XCTestCase) {
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        test.add(image)
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = name + " hierarchy"
        hierarchy.lifetime = .keepAlways
        test.add(hierarchy)
    }
}

private struct ConditionalBudgetAuditGeometry {
    let window: CGRect
    let content: CGRect
    let center: CGRect
    let heading: CGRect
    let required: [CGRect]
    let text: [CGRect]

    func touchTravel(_ intent: CGFloat, after previous: (geometry: Self, travel: CGFloat)?) -> CGFloat {
        guard let previous, heading == previous.geometry.heading, required == previous.geometry.required,
            window == previous.geometry.window, content == previous.geometry.content,
            (intent > 0) == (previous.travel > 0)
        else { return intent }
        return intent + previous.travel
    }

    func isComplete(after displacement: CGFloat) -> Bool {
        guard !window.isEmpty, !content.isEmpty, !text.isEmpty,
            center.contains(heading.offsetBy(dx: 0, dy: displacement)),
            required.allSatisfy({ content.contains($0.offsetBy(dx: 0, dy: displacement)) })
        else { return false }
        return text.allSatisfy { original in
            guard !original.isNull, !original.isInfinite else { return false }
            let frame = original.offsetBy(dx: 0, dy: displacement)
            guard frame.intersects(window) else { return true }
            return window.contains(frame)
                && (content.contains(frame) || frame.maxY <= content.minY || frame.minY >= content.maxY)
        }
    }

    var displacement: CGFloat? {
        let bound = min(content.height * 0.8, content.height - 88)
        guard bound > 0 else { return nil }
        let edges = [window.minY, content.minY, content.maxY, window.maxY, center.minY, center.maxY]
        let crossings = (text + required + [heading]).flatMap { frame in
            edges.flatMap { [$0 - frame.minY, $0 - frame.maxY] }
        }
        let limits = Set((crossings + [-bound, 0, bound]).filter { $0.isFinite && abs($0) <= bound }).sorted()
        // Between consecutive edge crossings the same complete-frame predicate holds.
        // Choose an interior point, then verify the actual native result on the next iteration.
        let candidates = zip(limits, limits.dropFirst()).map { (offset: ($0 + $1) / 2, width: $1 - $0) }
            .filter { $0.offset != 0 && isComplete(after: $0.offset) }
        // Move toward later content when possible; prefer room over a narrow edge interval.
        let negative = candidates.filter { $0.offset < 0 }
        let preferred = negative.isEmpty ? candidates.filter { $0.offset > 0 } : negative
        return preferred.max { left, right in
            if left.width == right.width { return left.offset > right.offset }
            return left.width < right.width
        }?.offset
    }
}
