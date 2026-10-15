import Testing
import VeyrandiUI

struct NativeRetainedNameInputTests {
    @Test(
        "Original owner names stay hidden on focus, and replacement visibility is bound to exact active input",
        arguments: [
            "Budget EUR900 more", "Envelope EUR900 less", "Goal EUR900 income", "Debt EUR900 owed",
        ])
    func retainedOwnerName(_ original: String) {
        var projection = NativeRetainedNameInput()
        var raw = original
        #expect(projection.text(raw, hidden: true, focused: false).isEmpty)
        #expect(projection.text(raw, hidden: true, focused: true).isEmpty)
        #expect(raw == original)
        #expect(projection.text(raw, hidden: false, focused: false) == original)
        #expect(projection.replace("Accidental inactive update", hidden: true, focused: false) == nil)
        if let value = projection.replace("Deliberate EUR20 replacement", hidden: true, focused: true) { raw = value }
        #expect(raw == "Deliberate EUR20 replacement")
        #expect(projection.text(raw, hidden: true, focused: true) == raw)
        #expect(projection.text(raw, hidden: true, focused: false).isEmpty)
        #expect(projection.text("Different saved owner EUR500", hidden: true, focused: true).isEmpty)
        projection.reset()
        #expect(projection.text(raw, hidden: true, focused: true).isEmpty)
        #expect(raw == "Deliberate EUR20 replacement")
    }

    @Test("Typing while visible cannot authorize disclosure after hiding")
    func visibleTypingDoesNotGrantHiddenReveal() {
        var projection = NativeRetainedNameInput()
        let raw = projection.replace("Visible EUR300 edit", hidden: false, focused: true) ?? ""
        #expect(raw == "Visible EUR300 edit")
        #expect(projection.text(raw, hidden: false, focused: true) == raw)
        #expect(projection.text(raw, hidden: true, focused: true).isEmpty)
    }
}
