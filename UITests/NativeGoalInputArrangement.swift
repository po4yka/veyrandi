import CoreGraphics
import XCTest

@MainActor
enum NativeGoalInputArrangement {
    static func prepareName(aligningName: Bool, in app: XCUIApplication, test: XCTestCase) -> Bool {
        let bars = app.navigationBars.matching(identifier: "New goal")
        let windows = app.windows.containing(.navigationBar, identifier: "New goal")
        guard bars.count == 1, windows.count == 1 else {
            capture(in: app, test: test, facts: "New goal bar/window counts: \(bars.count)/\(windows.count)")
            XCTFail("One New goal window must own the original pre-focus arrangement.")
            return false
        }
        let window = windows.firstMatch
        let forms = window.collectionViews.matching(identifier: "native.goal.form")
        let form = forms.firstMatch
        let names = form.textFields.matching(identifier: "native.goal.name")
        let currencies = form.buttons.matching(identifier: "native.goal.currency")
        let footers = window.descendants(matching: .any).matching(identifier: "native.goal.inputActions")
        let cells = form.cells.containing(.textField, identifier: "native.goal.name")
        let globalNames = app.textFields.matching(identifier: "native.goal.name")
        let globalCurrencies = app.buttons.matching(identifier: "native.goal.currency")
        let globalFooters = app.descendants(matching: .any).matching(identifier: "native.goal.inputActions")
        var facts: [String] = []
        var previousDrag: NativeGoalArrangementDrag?
        for movement in 0...4 {
            let counts = [
                bars.count, windows.count, forms.count, names.count, currencies.count, footers.count, cells.count,
                globalNames.count, globalCurrencies.count, globalFooters.count,
            ]
            guard counts.allSatisfy({ $0 == 1 }), !app.keyboards.firstMatch.exists else {
                capture(in: app, test: test, facts: facts.joined(separator: "\n") + "\ncounts: \(counts)")
                XCTFail("The empty pre-focus Goal pair and footer must have unique native owners without a keyboard.")
                return false
            }
            let name = names.firstMatch, currency = currencies.firstMatch
            let full = window.frame, body = form.frame, navigation = bars.firstMatch.frame
            let footer = footers.firstMatch.frame, input = name.frame, control = currency.frame
            let cell = cells.firstMatch.frame, content = body.intersection(full)
            let top = max(content.minY, navigation.maxY), bottom = min(content.maxY, footer.minY)
            let viewport = CGRect(x: content.minX, y: top, width: content.width, height: max(0, bottom - top))
            let frames = [full, body, navigation, footer, input, control, cell, viewport]
            let nameValue = name.value, placeholder = name.placeholderValue
            let validChecks: [(String, Bool)] = [
                ("finiteFrames", frames.allSatisfy(finite)),
                ("formInWindow", ShellFrameContainment.contains(body, in: full)),
                ("navigationInForm", ShellFrameContainment.contains(navigation, in: body)),
                ("footerInWindow", ShellFrameContainment.contains(footer, in: full)),
                ("footerInForm", ShellFrameContainment.contains(footer, in: body)),
                ("inputInCell", ShellFrameContainment.contains(input, in: cell)),
                ("globalNameFrame", globalNames.firstMatch.frame == input),
                ("globalCurrencyFrame", globalCurrencies.firstMatch.frame == control),
                ("globalFooterFrame", globalFooters.firstMatch.frame == footer),
                ("nameLabel", name.label == "Name"), ("noDuplicatePrompt", placeholder?.isEmpty == true),
                ("emptyName", (nameValue as? String)?.isEmpty == true),
                ("nameEnabled", name.isEnabled), ("currencyEnabled", currency.isEnabled),
                ("formHittable", form.isHittable),
                ("nameCellWidth44", cell.width >= 44), ("nameCellHeight44", cell.height >= 44),
                ("currencyWidth44", control.width >= 44), ("currencyHeight44", control.height >= 44),
            ]
            let valid = validChecks.allSatisfy { $0.1 }
            let host = [full, body, navigation, footer]
            guard
                let loss = NativeGoalArrangementDrag.loss(
                    after: previousDrag, host: host, cell: cell, control: control, facts: &facts)
            else {
                capture(in: app, test: test, facts: facts.joined(separator: "\n") + "\nInvalid drag observation.")
                XCTFail("The same native owners must provide finite same-direction Name-cell travel.")
                return false
            }
            let completeChecks: [(String, Bool)] = [
                ("valid", valid), ("inputInViewport", ShellFrameContainment.contains(input, in: viewport)),
                ("currencyInViewport", ShellFrameContainment.contains(control, in: viewport)),
                ("nameAligned", !aligningName || cell.minY <= viewport.minY),
            ]
            let complete = completeChecks.allSatisfy { $0.1 }
            let nameHittable = name.isHittable, currencyHittable = currency.isHittable
            let ready = complete && nameHittable && currencyHittable
            let valueType = nameValue.map { String(reflecting: type(of: $0)) } ?? "nil"
            facts.append(
                "movement \(movement)/4; frames: \(frames); counts: \(counts); complete: \(complete); ready: \(ready)\n"
                    + "valid conditions: \(validChecks); complete conditions: \(completeChecks)\n"
                    + "Name value: \(String(reflecting: nameValue)); type: \(valueType); "
                    + "placeholder: \(String(reflecting: placeholder)); "
                    + "nameHittable: \(nameHittable); currencyHittable: \(currencyHittable)")
            if ready || !valid || movement == 4 {
                capture(in: app, test: test, facts: facts.joined(separator: "\n"))
                XCTAssertTrue(ready, "The complete original Name/Currency pair must be arranged before one Name tap.")
                return ready
            }
            let padding = input.minY - cell.minY
            guard padding > 0, viewport.height > 88 else {
                capture(in: app, test: test, facts: facts.joined(separator: "\n"))
                XCTFail("The native Name cell must expose measurable padding and clear drag capacity.")
                return false
            }
            let distance = cell.minY - (viewport.minY - padding / 2)
            let direction: CGFloat = distance > 0 ? 1 : -1
            let compensation = previousDrag?.direction == direction ? loss : 0
            let travel = min(abs(distance) + compensation, viewport.height / 2)
            let drag = NativeGoalArrangementDrag(
                host: host, cell: cell, control: control, requested: travel, direction: direction)
            previousDrag = drag
            drag.perform(in: window, viewport: viewport, facts: &facts)
        }
        return false
    }

    static func prepareAssignmentSource(in app: XCUIApplication, test: XCTestCase) -> Int? {
        let source = app.buttons.matching(identifier: "native.goal.assignment.source").firstMatch
        var facts: [String] = []
        guard source.waitForExistence(timeout: shellTimeout) else {
            captureSource(in: app, test: test, stage: "Source absent", facts: facts)
            XCTFail("The original Assignment source must exist before its single activation.")
            return nil
        }
        let keyboard = app.keyboards.firstMatch
        if keyboard.waitForExistence(timeout: 2) {
            app.buttons["native.goal.assignment.inputDone"].tap()
            XCTAssertTrue(keyboard.waitForNonExistence(timeout: shellTimeout), "Done must close the keyboard.")
        }
        var previous: NativeGoalSourceObservation?
        for movement in 0...1 {
            do {
                guard let current = try NativeGoalSourceObservation(in: app, facts: &facts),
                    previous.map({ current.matches($0, facts: &facts) }) ?? true
                else { break }
                let ready =
                    current.complete && source.isEnabled && source.isHittable
                    && ShellFrameContainment.equivalentFrame(source.frame, current.targets[0])
                facts.append("source movement: \(movement)/1; complete/ready: \(current.complete)/\(ready)")
                if ready {
                    captureSource(in: app, test: test, stage: "Before source tap", facts: facts)
                    return movement
                }
                guard movement == 0, !current.complete else { break }
                previous = current
                guard
                    panAmount(
                        [current.targets[0], current.targets[1].union(current.targets[2])],
                        in: current.viewport, form: app.collectionViews["native.goal.assignment.form"],
                        frame: current.hosts[1], cells: current.cells, facts: &facts)
                else { break }
            } catch {
                facts.append("Current source snapshot error: \(String(reflecting: error))"); break
            }
        }
        captureSource(in: app, test: test, stage: "Source not ready", facts: facts)
        XCTFail("The complete original source Button, caption and value must be clear before its one tap.")
        return nil
    }

    static func waitForAssignmentPool(in app: XCUIApplication, test: XCTestCase) async -> Bool {
        let identifier = "native.goal.assignment.source.pool"
        let options = app.buttons.matching(identifier: identifier), option = options.firstMatch
        let actionReady = await test.waitForNativeAction(option, in: app)
        let windows = app.windows.containing(.button, identifier: identifier)
        var facts = ["pool action ready: \(actionReady); global/window counts: \(options.count)/\(windows.count)"]
        var ready = false
        if actionReady, options.count == 1, windows.count == 1 {
            let window = windows.firstMatch, scoped = window.buttons.matching(identifier: identifier)
            let full = window.frame, frame = option.frame
            ready =
                scoped.count == 1 && [full, frame].allSatisfy(finite)
                && ShellFrameContainment.contains(frame, in: full) && scoped.firstMatch.frame == frame
                && option.isEnabled && option.isHittable
            facts.append("pool scoped count: \(scoped.count); window/option: \(full)/\(frame); ready: \(ready)")
        }
        captureSource(in: app, test: test, stage: "Before pool tap", facts: facts)
        XCTAssertTrue(ready, "The exact original pool Button must be ready in one actual chooser window.")
        return ready
    }

    private static func captureSource(in app: XCUIApplication, test: XCTestCase, stage: String, facts: [String]) {
        let tree = XCTAttachment(string: facts.joined(separator: "\n") + "\n\n" + app.debugDescription)
        tree.name = "Original Goal Assignment source · " + stage
        tree.lifetime = .keepAlways; test.add(tree)
        let pixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        pixels.name = "Original Goal Assignment source window · " + stage
        pixels.lifetime = .keepAlways; test.add(pixels)
    }

    static func captureAmount(_ prefix: String, in app: XCUIApplication, test: XCTestCase, facts: [String]) {
        let tree = XCTAttachment(string: facts.joined(separator: "\n") + "\n\n" + app.debugDescription)
        tree.name = "Original Goal amount before one focus · " + prefix
        tree.lifetime = .keepAlways; test.add(tree)
        let pixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        pixels.name = "Original Goal amount before one focus window · " + prefix
        pixels.lifetime = .keepAlways; test.add(pixels)
    }

    static func panAmount(
        _ frames: [CGRect], in viewport: CGRect, form: XCUIElement, frame: CGRect, cells: [CGRect],
        facts: inout [String]
    ) -> Bool {
        guard frames.count == 2, (frames + [viewport, frame]).allSatisfy(finite) else {
            facts.append("Amount pan needs one current finite amount and its own caption in a finite native viewport.")
            return false
        }
        let target = frames[0].union(frames[1]), distance = target.midY - viewport.midY
        let travel = min(abs(distance), viewport.height / 2)
        let direction: CGFloat = distance > 0 ? 1 : -1
        let startY = direction > 0 ? viewport.maxY - 44 : viewport.minY + 44
        let endY = startY - direction * travel
        guard let laneX = panX(in: viewport, form: frame, cells: cells, from: startY, to: endY, facts: &facts) else {
            return false
        }
        let startPoint = CGPoint(x: laneX, y: startY), endPoint = CGPoint(x: laneX, y: endY)
        facts.append(
            "amount/caption union: \(target); center distance: \(distance); native drag requested: \(travel); "
                + "start/end: \(startPoint)/\(endPoint)")
        guard target.height <= viewport.height, distance.isFinite, travel.isFinite, travel > 0,
            viewport.height > 88, viewport.contains(startPoint), viewport.contains(endPoint)
        else { return false }
        let origin = form.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(CGVector(dx: startPoint.x - frame.minX, dy: startPoint.y - frame.minY))
        let end = origin.withOffset(CGVector(dx: endPoint.x - frame.minX, dy: endPoint.y - frame.minY))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        return true
    }

    static func panX(
        in viewport: CGRect, form: CGRect, cells: [CGRect], from startY: CGFloat, to endY: CGFloat,
        facts: inout [String]
    ) -> CGFloat? {
        facts.append("Owned native Form cells for pan lane: \(cells); Form/viewport: \(form)/\(viewport)")
        guard !cells.isEmpty, (cells + [viewport, form]).allSatisfy(finite),
            let edge = cells.map(\.minX).min(), edge > viewport.minX
        else { return nil }
        let laneX = viewport.minX + (edge - viewport.minX) / 2
        let start = CGPoint(x: laneX, y: startY), end = CGPoint(x: laneX, y: endY)
        let low = min(startY, endY), high = max(startY, endY)
        let clear = cells.allSatisfy {
            laneX < $0.minX || laneX > $0.maxX || high < $0.minY || low > $0.maxY
        }
        let inside = viewport.contains(start) && viewport.contains(end) && form.contains(start) && form.contains(end)
        facts.append(
            "Derived leading pan lane: \(viewport.minX)..\(edge); X: \(laneX); start/end: \(start)/\(end); "
                + "segment inside Form/clear viewport: \(inside); outside every realized cell: \(clear)")
        guard laneX.isFinite, startY.isFinite, endY.isFinite, laneX > viewport.minX, laneX < edge, inside, clear else {
            return nil
        }
        return laneX
    }

    static func finite(_ frame: CGRect) -> Bool {
        !frame.isNull && !frame.isEmpty && !frame.isInfinite
            && [frame.minX, frame.minY, frame.width, frame.height].allSatisfy(\.isFinite)
    }

    private static func capture(in app: XCUIApplication, test: XCTestCase, facts: String) {
        let tree = XCTAttachment(string: facts + "\n\n" + app.debugDescription)
        tree.name = "Original Goal Name/Currency before one focus"
        tree.lifetime = .keepAlways; test.add(tree)
        let pixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        pixels.name = "Original Goal Name/Currency before one focus window"
        pixels.lifetime = .keepAlways; test.add(pixels)
    }
}

@MainActor
private struct NativeGoalSourceObservation {
    let pid: Int32
    let hosts: [CGRect]
    let viewport: CGRect
    let targets: [CGRect]
    let cells: [CGRect]

    init?(in app: XCUIApplication, facts: inout [String]) throws {
        let nodes = try app.snapshot().allDescendants, identifier = "native.goal.assignment.source"
        let forms = nodes.filter { $0.elementType == .collectionView && $0.identifier == "native.goal.assignment.form" }
        let bars = nodes.filter { $0.elementType == .navigationBar && $0.identifier == "Set aside" }
        let footers = nodes.filter { $0.identifier == "native.goal.assignment.inputActions" }
        let buttons = nodes.filter { $0.elementType == .button && $0.identifier == identifier }
        let windows = nodes.filter {
            $0.elementType == .window
                && !$0.chain(toFirst: { $0.identifier == "native.goal.assignment.form" }).isEmpty
                && !$0.chain(toFirst: { $0.elementType == .navigationBar && $0.identifier == "Set aside" }).isEmpty
                && !$0.chain(toFirst: { $0.identifier == "native.goal.assignment.inputActions" }).isEmpty
        }
        facts.append(
            "source Form/bar/footer/Button/window counts: \([forms, bars, footers, buttons, windows].map(\.count))")
        guard [forms, bars, footers, buttons, windows].allSatisfy({ $0.count == 1 }) else { return nil }
        let fields = forms[0].allDescendants
        let ownedButtons = fields.filter { $0.elementType == .button && $0.identifier == identifier }
        let ownedCells = fields.filter {
            $0.elementType == .cell
                && !$0.chain(toFirst: { $0.elementType == .button && $0.identifier == identifier }).isEmpty
        }
        guard ownedButtons.count == 1, ownedCells.count == 1,
            ownedButtons[0].frame == buttons[0].frame, buttons[0].isEnabled,
            nodes.allSatisfy({ $0.elementType != .keyboard })
        else { return nil }
        let captions = ownedCells[0].allDescendants.filter {
            $0.elementType == .staticText && $0.label == "Money source"
        }
        let values = buttons[0].allDescendants.filter {
            $0.elementType == .staticText && $0.label == "Not set aside"
        }
        facts.append(
            "source own Button/cell/caption/value counts: \(ownedButtons.count)/\(ownedCells.count)/"
                + "\(captions.count)/\(values.count)"
        )
        guard captions.count <= 1, values.count == 1,
            buttons[0].label == "Money source, Not set aside"
        else { return nil }
        let currentHosts = [windows[0].frame, forms[0].frame, bars[0].frame, footers[0].frame]
        let content = currentHosts[0].intersection(currentHosts[1])
        let top = max(content.minY, currentHosts[2].maxY), bottom = min(content.maxY, currentHosts[3].minY)
        let clear = CGRect(x: content.minX, y: top, width: content.width, height: max(0, bottom - top))
        let currentTargets = [
            buttons[0].frame, captions.first?.frame ?? buttons[0].frame, values[0].frame,
        ]
        let currentCells = fields.filter { $0.elementType == .cell }.map(\.frame)
        let application = String(app.debugDescription.prefix { $0 != "\n" })
        facts.append(
            "source application: \(application); hosts: \(currentHosts); cell: \(ownedCells[0].frame); "
                + "targets: \(currentTargets); clear: \(clear)"
        )
        guard let marker = application.range(of: "pid: "),
            let currentPID = Int32(application[marker.upperBound...].prefix(while: \.isNumber)), currentPID > 0,
            (currentHosts + currentTargets + currentCells + [clear, ownedCells[0].frame]).allSatisfy(
                NativeGoalInputArrangement.finite),
            currentHosts.dropFirst().allSatisfy({ ShellFrameContainment.contains($0, in: currentHosts[0]) }),
            ShellFrameContainment.contains(currentTargets[0], in: ownedCells[0].frame),
            currentTargets.dropFirst().allSatisfy({ ShellFrameContainment.contains($0, in: currentTargets[0]) }),
            currentTargets[0].width >= 44, currentTargets[0].height >= 44,
            app.collectionViews["native.goal.assignment.form"].isHittable
        else { return nil }
        pid = currentPID; hosts = currentHosts; viewport = clear; targets = currentTargets; cells = currentCells
    }

    var complete: Bool { targets.allSatisfy { ShellFrameContainment.contains($0, in: viewport) } }

    func matches(_ previous: Self, facts: inout [String]) -> Bool {
        let sameHosts = zip(hosts, previous.hosts).allSatisfy { ShellFrameContainment.equivalentFrame($0, $1) }
        let current = targets[0], original = previous.targets[0]
        let aligned = CGRect(x: current.minX, y: original.minY, width: current.width, height: current.height)
        let travel = original.minY - current.minY
        let union = original.union(previous.targets[1].union(previous.targets[2]))
        let direction: CGFloat = union.midY > previous.viewport.midY ? 1 : -1
        facts.append(
            "source unchanged PID/hosts: \(pid == previous.pid)/\(sameHosts); "
                + "actual source travel/requested direction: \(travel)/\(direction)")
        return pid == previous.pid && sameHosts && travel.isFinite && travel * direction > 0
            && ShellFrameContainment.equivalentFrame(aligned, original)
    }
}

@MainActor
struct NativeGoalAmountDiscovery {
    private var pid: Int32?
    private var hosts: [CGRect] = []

    func matches(_ app: XCUIApplication, hosts current: [CGRect], facts: inout [String]) -> Bool {
        guard let pid else { return true }
        let actual = applicationPID(app, facts: &facts)
        let same =
            hosts.count == current.count
            && zip(hosts, current).allSatisfy { ShellFrameContainment.equivalentFrame($0, $1) }
        facts.append("Assignment discovery PID/hosts unchanged: \(actual == pid)/\(same); hosts: \(current)")
        return actual == pid && same
    }

    mutating func pan(
        _ targets: [CGRect], in viewport: CGRect, form: XCUIElement, snapshot: any XCUIElementSnapshot,
        nodes: [any XCUIElementSnapshot], hosts current: [CGRect], app: XCUIApplication, facts: inout [String]
    ) -> Bool {
        guard current.count == 4 else { return false }
        let fields = snapshot.allDescendants, sourceID = "native.goal.assignment.source"
        let cellFrames = fields.filter { $0.elementType == .cell }.map(\.frame)
        if targets.count == 2 {
            return NativeGoalInputArrangement.panAmount(
                targets, in: viewport, form: form, frame: current[1], cells: cellFrames, facts: &facts)
        }
        let amounts = fields.filter { $0.identifier == "native.goal.assignment.amount" }
        let amountCells = fields.filter {
            $0.elementType == .cell && !$0.chain(toFirst: { $0.identifier == "native.goal.assignment.amount" }).isEmpty
        }
        let amountCaptions = amountCells.flatMap(\.allDescendants).filter {
            $0.elementType == .staticText && $0.label == "Amount"
        }
        let source = fields.filter { $0.elementType == .button && $0.identifier == sourceID }
        let globalSource = nodes.filter { $0.elementType == .button && $0.identifier == sourceID }
        let currencyCells = fields.filter {
            $0.elementType == .cell
                && !$0.chain(toFirst: { $0.elementType == .staticText && $0.label == "Currency" }).isEmpty
        }
        let sourceCells = fields.filter {
            $0.elementType == .cell
                && !$0.chain(toFirst: { $0.elementType == .button && $0.identifier == sourceID }).isEmpty
        }
        let sourceCaptions = sourceCells.flatMap(\.allDescendants).filter {
            $0.elementType == .staticText && $0.label == "Money source"
        }
        facts.append(
            "Assignment discovery used/targets/amount/cell/caption/Currency-cell/source-cell/source/global-source/"
                + "source-caption: "
                + "\(pid != nil)/\(targets.count)/\(amounts.count)/\(amountCells.count)/\(amountCaptions.count)/"
                + "\(currencyCells.count)/"
                + "\(sourceCells.count)/\(source.count)/\(globalSource.count)/\(sourceCaptions.count)")
        guard pid == nil, targets.isEmpty, amounts.isEmpty, amountCells.isEmpty, amountCaptions.isEmpty,
            snapshot.identifier == "native.goal.assignment.form",
            currencyCells.count == 1, sourceCells.count == 1, source.count == 1, globalSource.count == 1,
            sourceCaptions.count == 1,
            let actualPID = applicationPID(app, facts: &facts)
        else { return false }
        let currency = currencyCells[0], button = source[0], sourceCell = sourceCells[0]
        let sourceCaption = sourceCaptions[0]
        let labels = currency.allDescendants.filter { $0.elementType == .staticText }
        let startY = viewport.maxY - 44, endY = startY - viewport.height / 2
        guard
            let laneX = NativeGoalInputArrangement.panX(
                in: viewport, form: current[1], cells: cellFrames, from: startY, to: endY, facts: &facts)
        else { return false }
        let startPoint = CGPoint(x: laneX, y: startY), endPoint = CGPoint(x: laneX, y: endY)
        facts.append(
            "Assignment Currency/source-cell/source Button: \(currency.frame)/\(sourceCell.frame)/\(button.frame); "
                + "source caption: \(sourceCaption.frame); "
                + "native discovery up requested: \(viewport.height / 2); start/end: \(startPoint)/\(endPoint)")
        guard labels.filter({ $0.label == "Currency" }).count == 1, labels.filter({ $0.label == "EUR" }).count == 1,
            button.label == "Money source, Not set aside", button.isEnabled,
            globalSource[0].frame == button.frame, button.frame.minY >= currency.frame.maxY,
            [currency.frame, button.frame, sourceCell.frame, sourceCaption.frame, viewport].allSatisfy(
                NativeGoalInputArrangement.finite),
            ShellFrameContainment.contains(button.frame, in: sourceCell.frame),
            ShellFrameContainment.contains(sourceCaption.frame, in: button.frame),
            [currency.frame, sourceCaption.frame].allSatisfy({ ShellFrameContainment.contains($0, in: viewport) }),
            button.frame.intersects(viewport), button.frame.minY >= viewport.minY,
            button.frame.minX >= viewport.minX, button.frame.maxX <= viewport.maxX,
            ShellFrameContainment.equivalentFrame(form.frame, current[1]), form.isHittable,
            viewport.height > 88, viewport.contains(startPoint), viewport.contains(endPoint)
        else { return false }
        pid = actualPID; hosts = current
        let origin = form.coordinate(withNormalizedOffset: .zero), body = current[1]
        let start = origin.withOffset(CGVector(dx: startPoint.x - body.minX, dy: startPoint.y - body.minY))
        let end = origin.withOffset(CGVector(dx: endPoint.x - body.minX, dy: endPoint.y - body.minY))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        return true
    }

    private func applicationPID(_ app: XCUIApplication, facts: inout [String]) -> Int32? {
        let header = String(app.debugDescription.prefix { $0 != "\n" })
        facts.append("Assignment discovery application: " + header)
        guard let marker = header.range(of: "pid: "),
            let value = Int32(header[marker.upperBound...].prefix(while: { $0.isNumber })), value > 0
        else { return nil }
        return value
    }
}

private struct NativeGoalArrangementDrag {
    let host: [CGRect]
    let cell: CGRect
    let control: CGRect
    let requested: CGFloat
    let direction: CGFloat

    @MainActor func perform(in window: XCUIElement, viewport: CGRect, facts: inout [String]) {
        let startY = direction > 0 ? viewport.maxY - 44 : viewport.minY + 44
        let endY = startY - direction * requested
        let full = host[0], origin = window.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(CGVector(dx: viewport.midX - full.minX, dy: startY - full.minY))
        let end = origin.withOffset(CGVector(dx: viewport.midX - full.minX, dy: endY - full.minY))
        facts.append("native drag requested: \(requested); (\(viewport.midX),\(startY)) -> (\(viewport.midX),\(endY))")
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
    }

    static func loss(
        after previous: Self?, host: [CGRect], cell: CGRect, control: CGRect, facts: inout [String]
    ) -> CGFloat? {
        guard let previous else { return 0 }
        guard let actual = previous.observed(host: host, cell: cell, control: control, facts: &facts)
        else { return nil }
        let loss = max(0, previous.requested - actual)
        facts.append("prior drag requested: \(previous.requested); observed: \(actual); loss: \(loss)")
        return loss
    }

    private func observed(
        host: [CGRect], cell: CGRect, control: CGRect, facts: inout [String]
    ) -> CGFloat? {
        let hostChecks = zip(self.host, host).map { ShellFrameContainment.equivalentFrame($0.0, $0.1) }
        let alignedCell = CGRect(x: cell.minX, y: self.cell.minY, width: cell.width, height: cell.height)
        let alignedControl = CGRect(
            x: control.minX, y: self.control.minY, width: control.width, height: control.height)
        let cellMatches = ShellFrameContainment.equivalentFrame(self.cell, alignedCell)
        let controlMatches = ShellFrameContainment.equivalentFrame(self.control, alignedControl)
        let actual = (self.cell.minY - cell.minY) * direction
        facts.append(
            "previous/current raw host: \(self.host)/\(host); previous/current raw cell: \(self.cell)/\(cell); "
                + "previous/current raw Currency: \(self.control)/\(control); "
                + "Window/Form/bar/footer equivalence: \(hostChecks); host counts: \(self.host.count)/\(host.count); "
                + "aligned cell/Currency: \(alignedCell)/\(alignedControl); "
                + "cell/Currency equivalent: \(cellMatches)/\(controlMatches); "
                + "actual travel/direction: \(actual)/\(direction); "
                + "finite/nonnegative: \(actual.isFinite)/\(actual >= 0)"
        )
        guard self.host.count == host.count, hostChecks.allSatisfy({ $0 }), cellMatches, controlMatches,
            actual.isFinite, actual >= 0
        else { return nil }
        return actual
    }
}
