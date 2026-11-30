import SwiftUI
import Testing

@testable import VeyrandiUI

@Suite("Chip of a summary sentence: geometry and cast")
struct LumenChipMathTests {
    private let rest = CGVector(dx: 0.26, dy: 0.97)

    private func plan(unit: CGFloat = 22, mirrored: Bool = false, open: Bool = true) -> LumenChipPlan {
        let glyph = CGRect(x: mirrored ? 178 : 100, y: 0, width: 22, height: 26)
        let runs = CGRect(x: 100, y: 0, width: 100, height: 26)
        return LumenChipPlan(glyph: glyph, runs: runs, baseline: 20, light: rest, unit: unit, open: open)
    }

    @Test("The capsule is the cap height with 0.2 em above and below it", arguments: [17.0, 22, 40])
    func capsuleHeight(unit: Double) {
        let plan = plan(unit: unit)
        #expect(abs(plan.capsule.height - unit * 1.1) < 0.0001)
        #expect(abs(plan.capsule.maxY - (20 + unit * 0.2)) < 0.0001)
    }

    @Test("The bead is concentric with the leading cap and has one unit of space", arguments: [17.0, 22, 40])
    func beadPlace(unit: Double) {
        let plan = plan(unit: unit)
        #expect(abs(plan.center.x - (plan.capsule.minX + plan.capsule.height / 2)) < 0.0001)
        #expect(abs(plan.center.y - plan.capsule.midY) < 0.0001)
        let space = (plan.capsule.height - plan.side) / 2
        #expect(space >= plan.step * 0.85 && space <= plan.step)
    }

    @Test("An open chip has a light that ends 2.75 units after the name")
    func openTail() {
        let open = plan()
        let closed = plan(open: false)
        #expect(closed.trail == 200)
        #expect(abs(open.trail - (200 + 2.75 * open.step)) < 0.0001)
    }

    @Test("A right-to-left run order mirrors the bead, the light, and the end")
    func mirror() {
        let plan = plan(mirrored: true)
        #expect(plan.direction == -1)
        #expect(abs(plan.center.x - (200 - plan.capsule.height / 2)) < 0.0001)
        #expect(plan.light.dx == -0.26)
        #expect(plan.light.dy == 0.97)
        #expect(abs(plan.trail - (100 - 2.75 * plan.step)) < 0.0001)
        #expect(plan.capsule.maxX == 200)
    }

    @Test("The light values are the values of the token source")
    func tokenValues() throws {
        let source = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "docs/design/color-tokens.json")
        let root = try JSONSerialization.jsonObject(with: Data(contentsOf: source)) as? [String: Any]
        let chip = try #require(root?["chipLight"] as? [String: [String: Double]])
        #expect(chip["trail"] == ["light": LumenChipPaint.trail.light, "dark": LumenChipPaint.trail.dark])
        #expect(chip["flat"] == ["light": LumenChipPaint.flat.light, "dark": LumenChipPaint.flat.dark])
    }

    @Test("Increase Contrast and Reduce Transparency select a flat form")
    func formSelection() {
        #expect(LumenChipPaint.Form.select(increasedContrast: false, reduceTransparency: false) == .lit)
        #expect(LumenChipPaint.Form.select(increasedContrast: false, reduceTransparency: true) == .flat)
        #expect(LumenChipPaint.Form.select(increasedContrast: true, reduceTransparency: false) == .outlined)
        #expect(LumenChipPaint.Form.select(increasedContrast: true, reduceTransparency: true) == .outlined)
    }

    @Test("A neutral chip has the neutral fill only in the lit form, and only a category chip is open")
    func fillSelection() {
        func paint(_ form: LumenChipPaint.Form, neutral: Bool) -> LumenChipPaint {
            LumenChipPaint(form: form, dark: false, body: .gray, lit: .gray, neutral: neutral, pixel: 1)
        }
        #expect(paint(.lit, neutral: false).fill == .trail)
        #expect(paint(.lit, neutral: true).fill == .neutral)
        for form in [LumenChipPaint.Form.flat, .outlined] {
            #expect(paint(form, neutral: false).fill == .flat)
            #expect(paint(form, neutral: true).fill == .flat)
        }
        #expect(paint(.lit, neutral: false).open)
        #expect(!paint(.lit, neutral: true).open)
        #expect(!paint(.flat, neutral: false).open)
    }

    @Test("The first frame of a cast is equal to the chip at rest")
    func firstFrame() {
        let leaving = LumenChipCast(role: .leaving, ease: 0)
        for place in stride(from: CGFloat(0), through: 300, by: 20) {
            #expect(leaving.shown(at: place, span: 300) == 1)
        }
        #expect(leaving.others == 1)
        #expect(leaving.turn == 0)
    }

    @Test("At the end of a cast the old chip is gone and the new chip is complete")
    func lastFrame() {
        let leaving = LumenChipCast(role: .leaving, ease: 1)
        let arriving = LumenChipCast(role: .arriving, ease: 1)
        for place in stride(from: CGFloat(0), through: 300, by: 20) {
            #expect(leaving.shown(at: place, span: 300) == 0)
            #expect(arriving.shown(at: place, span: 300) == 1)
        }
        #expect(leaving.others == 0)
        #expect(arriving.turn == 1)
        #expect(arriving.later == 1)
    }

    @Test("On a line after the chip, the old text is gone before the new text shows")
    func laterLines() {
        for ease in stride(from: 0.0, through: 1, by: 0.05) {
            let old = LumenChipCast(role: .leaving, ease: ease).later
            let new = LumenChipCast(role: .arriving, ease: ease).later
            #expect(old == 0 || new == 0)
        }
    }

    @Test("The front has a soft start and the bead completes its turn before the front ends")
    func frontAndTurn() {
        let early = LumenChipCast(role: .arriving, ease: 0.2)
        #expect(early.flow < 0.2)
        let middle = LumenChipCast(role: .arriving, ease: 0.8)
        #expect(middle.turn == 1)
        #expect(middle.front(span: 300) < 370)
        #expect(middle.shown(at: 10, span: 300) == 1)
        #expect(middle.shown(at: 290, span: 300) < 1)
    }

    @Test("A chip change keeps the last entry of the old chip for the cast")
    func memory() {
        let housing = SummaryChip(kind: .account, name: "Housing")
        let food = SummaryChip(kind: .account, name: "Food")
        let memory = ChipMemory()
        #expect(memory.note(ChipEntry(chip: housing, trailing: "") { $0 }) == nil)
        #expect(memory.note(ChipEntry(chip: housing, trailing: ".") { $0 }) == nil)
        #expect(memory.note(ChipEntry(chip: food, trailing: "") { $0 })?.trailing == ".")
        #expect(memory.note(ChipEntry(chip: food, trailing: ":") { $0 })?.chip == housing)
        #expect(memory.note(ChipEntry(chip: nil, trailing: "") { $0 })?.trailing == ":")
    }
}
