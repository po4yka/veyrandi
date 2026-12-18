import Foundation
import Testing

struct MacQuickEntryShortcutTests {
    @Test func standardShortcutIsFreeAndShowsItsKeys() {
        #expect(MacQuickEntryShortcut.standard.problem(reserved: []) == nil)
        #expect(MacQuickEntryShortcut.standard.label == "⌃⌥⌘N")
    }

    @Test func shortcutNeedsControlWithOptionOrCommand() {
        let add = MacQuickEntryShortcut(keyCode: 45, key: "N", command: true)
        let shiftAdd = MacQuickEntryShortcut(keyCode: 45, key: "N", shift: true, command: true)
        let newWindow = MacQuickEntryShortcut(keyCode: 45, key: "N", option: true, command: true)
        let controlOnly = MacQuickEntryShortcut(keyCode: 45, key: "N", control: true)
        let controlOption = MacQuickEntryShortcut(keyCode: 0, key: "A", control: true, option: true)
        #expect(add.problem(reserved: []) == .needsControl)
        #expect(shiftAdd.problem(reserved: []) == .needsControl)
        #expect(newWindow.problem(reserved: []) == .needsControl)
        #expect(controlOnly.problem(reserved: []) == .needsControl)
        #expect(controlOption.problem(reserved: []) == nil)
    }

    @Test func systemShortcutIsRefusedByKeyAndModifiers() {
        let fullScreen = MacQuickEntryShortcut(keyCode: 3, key: "F", control: true, command: true)
        let emoji = MacQuickEntryShortcut(keyCode: 49, key: "", control: true, command: true)
        let spaceLeft = MacQuickEntryShortcut(keyCode: 123, key: "", control: true, option: true)
        #expect(fullScreen.problem(reserved: []) == .system)
        #expect(emoji.problem(reserved: []) == .system)
        #expect(MacQuickEntryShortcut.standard.problem(reserved: [spaceLeft]) == nil)
        let taken = MacQuickEntryShortcut(keyCode: 45, key: "", control: true, option: true, command: true)
        #expect(MacQuickEntryShortcut.standard.problem(reserved: [taken]) == .system)
        let shifted = MacQuickEntryShortcut(
            keyCode: 45, key: "", control: true, option: true, shift: true, command: true)
        #expect(MacQuickEntryShortcut.standard.problem(reserved: [shifted]) == nil)
    }

    @Test func storedValueKeepsTheChoiceOrTheRemoval() {
        let choice = MacQuickEntryShortcut(keyCode: 0, key: "A", control: true, option: true, shift: true)
        #expect(MacQuickEntryShortcut.stored(nil) == .standard)
        #expect(MacQuickEntryShortcut.stored(choice.storage) == choice)
        #expect(MacQuickEntryShortcut.stored("") == nil)
        #expect(MacQuickEntryShortcut.stored("{") == nil)
        #expect(choice.label == "⌃⌥⇧A")
    }
}
