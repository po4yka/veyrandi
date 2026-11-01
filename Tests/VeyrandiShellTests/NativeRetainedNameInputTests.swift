import Testing
import VeyrandiUI

struct NativeRetainedNameInputTests {
    @Test(
        "Hidden owner names retain raw input on empty display updates and permit deliberate replacement",
        arguments: [
            "Budget EUR900 more", "Envelope EUR900 less", "Goal EUR900 income", "Debt EUR900 owed",
            "Salary500more",
        ])
    func retainedOwnerName(_ original: String) {
        var projection = NativeRetainedNameInput()
        var raw = original
        #expect(projection.text(raw, hidden: true, focused: false).isEmpty)
        #expect(projection.text(raw, hidden: true, focused: true).isEmpty)
        #expect(raw == original)
        let initialEmpty = projection.replace("", hidden: true, focused: true)
        #expect(initialEmpty == nil)
        if let initialEmpty { raw = initialEmpty }
        #expect(raw == original)
        #expect(projection.replace("", hidden: true, focused: false) == nil)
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
        #expect(projection.replace("", hidden: true, focused: true) == nil)
        #expect(projection.replace(raw, hidden: true, focused: true) == raw)
        let deliberateDeletion = projection.replace("", hidden: true, focused: true)
        #expect(deliberateDeletion?.isEmpty == true)
        if let deliberateDeletion { raw = deliberateDeletion }
        #expect(raw.isEmpty)
    }

    @Test("Typing while visible cannot authorize disclosure after hiding")
    func visibleTypingDoesNotGrantHiddenReveal() {
        var projection = NativeRetainedNameInput()
        let raw = projection.replace("Visible EUR300 edit", hidden: false, focused: true) ?? ""
        #expect(raw == "Visible EUR300 edit")
        #expect(projection.text(raw, hidden: false, focused: true) == raw)
        #expect(projection.text(raw, hidden: true, focused: true).isEmpty)
        #expect(projection.replace("", hidden: false, focused: false)?.isEmpty == true)
    }
}
