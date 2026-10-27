import Foundation
import XCTest

@MainActor
extension ShellAccessibilityTests {
    @available(iOS 27, *)
    func observeSettingsBaselineVoiceOver(in app: XCUIApplication) async throws {
        let baseline = try settingsVoiceOverBaseline(in: app)
        retainSettingsVoiceOver(in: app, checkpoint: "original baseline", facts: baseline.description)
        try prepareSettingsVoiceOver(in: app)
        var firstSpeechError: (any Error)?
        for (index, label) in SettingsVoiceOverBaseline.labels.enumerated() {
            let before = try settingsVoiceOverBaseline(in: app)
            guard before.matches(baseline) else {
                throw settingsVoiceOverFailure("Baseline ownership or geometry changed before \(label).", in: app)
            }
            retainSettingsVoiceOver(in: app, checkpoint: "before sentinel \(index)", facts: before.description)
            before.title.tap()
            let sentinel = try await readSettingsVoiceOver("Settings", in: app, checkpoint: "sentinel \(index)")
            let afterSentinel = try settingsVoiceOverBaseline(in: app)
            retainSettingsVoiceOver(in: app, checkpoint: "after sentinel \(index)", facts: afterSentinel.description)
            guard afterSentinel.matches(baseline) else {
                throw settingsVoiceOverFailure(
                    "Baseline ownership or geometry changed at the Settings sentinel.", in: app)
            }
            afterSentinel.leaves[index].tap()
            var speechError: (any Error)?
            do {
                _ = try await readSettingsVoiceOver(label, in: app, checkpoint: "target \(index)", after: sentinel)
            } catch { speechError = error }
            let after = try settingsVoiceOverBaseline(in: app)
            retainSettingsVoiceOver(in: app, checkpoint: "after focus \(index)", facts: after.description)
            guard after.matches(baseline) else {
                throw settingsVoiceOverFailure("Baseline ownership or geometry changed after \(label).", in: app)
            }
            if let speechError {
                firstSpeechError = firstSpeechError ?? speechError
                XCTFail("The baseline VoiceOver text observation failed: \(speechError)")
            }
        }
        if let firstSpeechError { throw firstSpeechError }
    }

    @available(iOS 27, *)
    private func prepareSettingsVoiceOver(in app: XCUIApplication) throws {
        let voiceOver = XCUIDevice.shared.voiceOverService
        let wasEnabled = voiceOver.isEnabled
        // Match ShellSheetTests: this runs before launchShell's earlier app-termination teardown.
        addTeardownBlock { @MainActor in
            do {
                if voiceOver.isEnabled != wasEnabled {
                    if wasEnabled { try voiceOver.enable() } else { try voiceOver.disable() }
                }
                let facts = "Initial VoiceOver enabled: \(wasEnabled); restored: \(voiceOver.isEnabled)"
                self.retainSettingsVoiceOver(in: app, checkpoint: "state restoration", facts: facts)
                XCTAssertEqual(voiceOver.isEnabled, wasEnabled, "Restore the initial VoiceOver state.")
            } catch {
                self.retainSettingsVoiceOver(
                    in: app, checkpoint: "state restoration failed", facts: String(describing: error))
                XCTFail("Restoring the original VoiceOver state failed: \(error)")
            }
        }
        retainSettingsVoiceOver(
            in: app, checkpoint: "initial state", facts: "Initial VoiceOver enabled: \(wasEnabled)")
        if !wasEnabled { try voiceOver.enable() }
        guard voiceOver.isEnabled else {
            throw settingsVoiceOverFailure("The public VoiceOver service did not enable.", in: app)
        }
    }

    private func settingsVoiceOverBaseline(in app: XCUIApplication) throws -> SettingsVoiceOverBaseline {
        let forms = app.collectionViews.matching(identifier: "native.settings.form")
        let bars = app.navigationBars.matching(identifier: "Settings")
        let titles = bars.firstMatch.staticTexts.matching(identifier: "Settings")
        let closes = app.buttons.matching(identifier: "shell.sheet.close")
        let windows = app.windows.containing(.collectionView, identifier: "native.settings.form")
            .containing(.navigationBar, identifier: "Settings").containing(.button, identifier: "shell.sheet.close")
        let form = forms.firstMatch
        let footerCells = form.cells.containing(.staticText, identifier: SettingsVoiceOverBaseline.labels[0])
        let scopeCells = form.cells.containing(.staticText, identifier: "native.settings.scope.space")
        let footers = footerCells.firstMatch.staticTexts.matching(identifier: SettingsVoiceOverBaseline.labels[0])
        let scopes = scopeCells.firstMatch.staticTexts.matching(identifier: "native.settings.scope.space")
        let personal = scopeCells.firstMatch.staticTexts.matching(identifier: SettingsVoiceOverBaseline.labels[2])
        let toggles = form.switches.matching(identifier: "shell.settings.amounts")
        let application = String(app.debugDescription.prefix { $0 != "\n" })
        guard forms.count == 1, bars.count == 1, titles.count == 1, closes.count == 1, windows.count == 1,
            footerCells.count == 1, scopeCells.count == 1, footers.count == 1, scopes.count == 1,
            personal.count == 1, scopeCells.firstMatch.staticTexts.count == 2, toggles.count == 1,
            let amounts = toggles.firstMatch.value as? String,
            let marker = application.range(of: "pid: "),
            let pid = Int32(application[marker.upperBound...].prefix(while: { $0.isNumber })), pid > 0,
            !app.keyboards.firstMatch.exists
        else { throw settingsVoiceOverFailure("The baseline needs unique native owners and text leaves.", in: app) }
        let leaves = [footers.firstMatch, scopes.firstMatch, personal.firstMatch]
        let title = titles.firstMatch
        let hosts = [windows.firstMatch.frame, form.frame, bars.firstMatch.frame, closes.firstMatch.frame]
        let cells = [footerCells.firstMatch.frame, scopeCells.firstMatch.frame]
        let body = hosts[0].intersection(hosts[1])
        let top = max(body.minY, hosts[2].maxY)
        let clear = CGRect(x: body.minX, y: top, width: body.width, height: body.maxY - top)
        let frames = hosts + [title.frame] + cells + leaves.map(\.frame) + [clear]
        guard
            frames.allSatisfy({ frame in
                !frame.isNull && !frame.isEmpty && !frame.isInfinite
                    && [frame.minX, frame.minY, frame.maxX, frame.maxY].allSatisfy(\.isFinite)
            }), hosts[0].contains(hosts[1]), hosts[0].contains(hosts[2]), hosts[2].contains(hosts[3]),
            title.label == "Settings", title.isHittable, hosts[2].contains(title.frame),
            !title.frame.intersects(hosts[3]),
            cells.allSatisfy({ clear.contains($0) }), cells[0].contains(leaves[0].frame),
            cells[1].contains(leaves[1].frame), cells[1].contains(leaves[2].frame),
            leaves.enumerated().allSatisfy({ index, leaf in
                leaf.isHittable && leaf.label == SettingsVoiceOverBaseline.labels[index] && clear.contains(leaf.frame)
            })
        else {
            throw settingsVoiceOverFailure("The complete baseline text must remain visible in its owners.", in: app)
        }
        return SettingsVoiceOverBaseline(pid: pid, frames: frames, leaves: leaves, title: title, amounts: amounts)
    }

    @available(iOS 27, *)
    private func readSettingsVoiceOver(
        _ label: String, in app: XCUIApplication, checkpoint: String, after sentinel: String? = nil
    ) async throws -> String {
        let voiceOver = XCUIDevice.shared.voiceOverService
        let expectedWords = label.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
        var utterance = ""
        var transitions: [String] = []
        var serviceError: (any Error)?
        var noSpeechCount = 0
        var reads = 0
        var matched = false
        let focused = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in
                MainActor.assumeIsolated {
                    if matched || serviceError != nil { return true }
                    do {
                        reads += 1
                        utterance = try voiceOver.currentSpeech().utterance
                        if transitions.last != utterance && transitions.count < 8 { transitions.append(utterance) }
                        let words = utterance.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted)
                            .filter { !$0.isEmpty }
                        matched =
                            !expectedWords.isEmpty && Array(words.prefix(expectedWords.count)) == expectedWords
                            && (sentinel.map { utterance != $0 } ?? true)
                        return matched
                    } catch let error as XCUIVoiceOverService.Error where error.code == .noSpeech {
                        noSpeechCount += 1
                        return false
                    } catch {
                        serviceError = error
                        return true
                    }
                }
            }, object: nil)
        let result = await XCTWaiter.fulfillment(of: [focused], timeout: shellTimeout)
        let facts =
            "diagnostic_only: true; native_acceptance: false; complete text: \(label); "
            + "waiter: \(result); matched complete text prefix: \(matched); current utterance: \(utterance); "
            + "preceding Settings sentinel utterance: \(String(describing: sentinel)); "
            + "utterance transitions (maximum8): \(transitions); reads: \(reads); no speech: \(noSpeechCount); "
            + "service error: \(String(describing: serviceError))"
        retainSettingsVoiceOver(in: app, checkpoint: "actual speech \(checkpoint)", facts: facts)
        print("SETTINGS_BASELINE_VOICEOVER_OBSERVATION \(checkpoint): \(facts)")
        if let serviceError { throw serviceError }
        guard result == .completed && matched else {
            throw NSError(
                domain: "VeyrandiUITests.SettingsVoiceOver", code: 2,
                userInfo: [NSLocalizedDescriptionKey: facts])
        }
        return utterance
    }

    private func retainSettingsVoiceOver(in app: XCUIApplication, checkpoint: String, facts: String) {
        let trace = XCTAttachment(string: facts + "\n\n" + app.debugDescription)
        trace.name = "Settings baseline VoiceOver \(checkpoint) geometry and full AX"
        trace.lifetime = .keepAlways
        add(trace)
        let pixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        pixels.name = "Settings baseline VoiceOver \(checkpoint) original full screen"
        pixels.lifetime = .keepAlways
        add(pixels)
    }

    private func settingsVoiceOverFailure(_ message: String, in app: XCUIApplication) -> NSError {
        retainSettingsVoiceOver(in: app, checkpoint: "invalid baseline", facts: message)
        XCTFail(message)
        return NSError(
            domain: "VeyrandiUITests.SettingsVoiceOver", code: 1,
            userInfo: [NSLocalizedDescriptionKey: message])
    }
}

@MainActor
private struct SettingsVoiceOverBaseline {
    static let labels = [
        "Hides amounts across the app. The setting resets when the app restarts.", "This space", "Personal",
    ]
    let pid: Int32
    let frames: [CGRect]
    let leaves: [XCUIElement]
    let title: XCUIElement
    let amounts: String

    var description: String {
        let names = [
            "window", "Form", "bar", "Close", "Settings title", "Footer cell", "Scope cell", "Footer", "This space",
            "Personal", "clear",
        ]
        let geometry = zip(names, frames).map { "\($0): \($1)" }.joined(separator: "\n")
        return "diagnostic_only: true; native_acceptance: false; public AUT PID: \(pid); amounts value: \(amounts)\n"
            + geometry + "\n" + leaves.map(\.debugDescription).joined(separator: "\n")
    }

    func matches(_ original: Self) -> Bool {
        pid == original.pid && amounts == original.amounts && frames.count == original.frames.count
            && zip(frames, original.frames).allSatisfy { ShellFrameContainment.equivalentFrame($0, $1) }
    }
}

@MainActor
extension ShellAccessibilityTests {
    func auditSettingsBaselineVoiceOver() async throws {
        let environment = ProcessInfo.processInfo.environment
        let conflicts = [
            "VEYRANDI_SETTINGS_STAGED_SCROLL", "VEYRANDI_SETTINGS_FOREGROUND_SCROLL",
            "VEYRANDI_SETTINGS_INSPECTOR_PAUSE",
        ]
        guard !conflicts.contains(where: { environment[$0] == "1" }) else {
            XCTFail("The baseline VoiceOver diagnostic must not share another diagnostic flag.")
            throw NSError(domain: "VeyrandiUITests.SettingsVoiceOver", code: 1)
        }
        guard #available(iOS 27, *) else {
            XCTFail("The explicit baseline VoiceOver diagnostic requires the public iOS 27 service.")
            throw NSError(domain: "VeyrandiUITests.SettingsVoiceOver", code: 1)
        }
        let app = await launchAcceptedShell(ShellLaunch.english + ShellLaunch.largestText)
        selectShellRoot(.overview, in: app)
        openNativeAdd(in: app)
        try app.performAccessibilityAudit(for: Self.enforced)
        closeShellSheet(in: app)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let continuation = continueAfterFailure
        defer { continueAfterFailure = continuation }
        continueAfterFailure = true
        captureSettingsAudit(in: app, checkpoint: "VoiceOver diagnostic baseline before audit")
        var originalError: (any Error)?
        var observationError: (any Error)?
        var count = 0
        do {
            try app.performAccessibilityAudit(for: Self.enforced) { issue in
                count += 1
                self.captureSettingsIssue(issue, in: app)
                return false
            }
        } catch { originalError = error }
        let facts = XCTAttachment(
            string: "diagnostic_only: true; native_acceptance: false; unhandled baseline issues: \(count); "
                + "original audit error: \(String(describing: originalError))")
        facts.name = "Settings baseline VoiceOver diagnostic original audit result"
        facts.lifetime = .keepAlways
        add(facts)
        do { try await observeSettingsBaselineVoiceOver(in: app) } catch {
            observationError = error
            let failure = XCTAttachment(string: "VoiceOver observation error: \(error)")
            failure.name = "Settings baseline VoiceOver diagnostic observation failed"
            failure.lifetime = .keepAlways
            add(failure)
            captureSettingsAudit(in: app, checkpoint: "VoiceOver diagnostic observation failed")
        }
        if let originalError { throw originalError }
        if let observationError { throw observationError }
    }

    func captureSettingsAudit(in app: XCUIApplication, checkpoint: String) {
        let pixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        pixels.name = "Settings original full screen: \(checkpoint)"
        pixels.lifetime = .keepAlways
        add(pixels)
        let tree = XCTAttachment(string: app.debugDescription)
        tree.name = "Settings original full hierarchy: \(checkpoint)"
        tree.lifetime = .keepAlways
        add(tree)
    }

    @discardableResult
    func captureSettingsIssue(_ issue: XCUIAccessibilityAuditIssue, in app: XCUIApplication) -> String {
        var facts =
            "audit type: \(issue.auditType.rawValue)\n"
            + "compact: \(issue.compactDescription)\ndetail: \(issue.detailedDescription)\n"
        if let element = issue.element {
            facts += "element frame: \(element.frame)\n" + element.debugDescription
        } else {
            facts += "element: nil"
        }
        let attachment = XCTAttachment(string: facts)
        attachment.name = "Settings original public audit issue"
        attachment.lifetime = .keepAlways
        add(attachment)
        captureSettingsAudit(in: app, checkpoint: "Reported issue")
        return facts
    }
}
