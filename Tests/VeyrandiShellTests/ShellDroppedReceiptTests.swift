#if os(iOS)
    import CoreGraphics
    import Foundation
    import SwiftUI
    import Testing
    import VeyrandiApplication

    @testable import VeyrandiUI

    @Suite("Dropped receipt and the Add label")
    @MainActor
    struct ShellDroppedReceiptTests {
        private func file(_ name: String, _ bytes: Data) throws -> URL {
            let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let url = folder.appending(path: name)
            try bytes.write(to: url)
            return url
        }

        @Test("A drop opens Add once, and an open sheet takes no drop")
        func dropOpensAdd() {
            let state = makeShellState()
            state.receiveDrop(.image(Data([1])))
            #expect(state.sheet == .add)
            #expect(state.takeDroppedReceipt() == .image(Data([1])))
            #expect(state.takeDroppedReceipt() == nil)

            state.receiveDrop(.image(Data([2])))
            #expect(state.takeDroppedReceipt() == nil, "Add is open, so the second drop is not kept.")
        }

        @Test("An image is read, a PDF is copied, and other files are refused")
        func fileKinds() throws {
            let image = try file("receipt.png", Data([0x89, 0x50, 0x4E, 0x47]))
            #expect(NativeDroppedFile.receipt(from: image) == .image(Data([0x89, 0x50, 0x4E, 0x47])))
            #expect(NativeDroppedFile.receipt(from: try file("empty.jpg", Data())) == .failed(.unreadable))
            #expect(NativeDroppedFile.receipt(from: try file("note.txt", Data("Coffee 4".utf8))) == nil)
            #expect(NativeDroppedFile.receipt(from: try file("statement.csv", Data("a,b".utf8))) == nil)

            let pdf = try file("bill.pdf", Data("%PDF-1.4".utf8))
            #expect(NativeDroppedFile.receipt(from: pdf) == .pdf(Data("%PDF-1.4".utf8), name: "bill"))
        }

        @Test("A PDF copy keeps its name in its own folder, and the next drop clears the folder")
        func pdfCopy() throws {
            let first = try NativeDroppedFile.write(Data("%PDF-1.4".utf8), name: "Water bill")
            #expect(first.lastPathComponent == "Water bill.pdf")
            #expect(first.path.hasPrefix(NativeDroppedFile.folder.path))
            let second = try NativeDroppedFile.write(Data("%PDF-1.5".utf8), name: "")
            #expect(second.lastPathComponent == "Receipt.pdf")
            #expect(!FileManager.default.fileExists(atPath: first.path))
            NativeDroppedFile.clearFolder()
            #expect(!FileManager.default.fileExists(atPath: NativeDroppedFile.folder.path))
        }

        @Test("At the top of a root, the Add label counts the window controls and the avatar")
        func addLabelAtTheTop() {
            var widths = RootBarItemWidths()
            widths.context = 44
            widths.more = 44
            widths.addWord = 90
            let bar = CGRect(x: 0, y: 0, width: 408, height: 0)
            widths.avatar = CGRect(x: 100, y: 0, width: 50, height: 44)
            #expect(widths.wordFits(titleWidth: nil, bar: bar, direction: .leftToRight))
            widths.addWord = 130
            #expect(!widths.wordFits(titleWidth: nil, bar: bar, direction: .leftToRight))

            widths.avatar = CGRect(x: 258, y: 0, width: 50, height: 44)
            widths.addWord = 90
            #expect(widths.wordFits(titleWidth: nil, bar: bar, direction: .rightToLeft))
            widths.addWord = 130
            #expect(!widths.wordFits(titleWidth: nil, bar: bar, direction: .rightToLeft))
        }

        @Test("Before Add is drawn with its label, the label measure decides")
        func addLabelBeforeItIsDrawn() {
            var widths = RootBarItemWidths()
            widths.context = 44
            widths.more = 44
            widths.avatar = CGRect(x: 100, y: 0, width: 50, height: 44)
            let bar = CGRect(x: 0, y: 0, width: 408, height: 0)
            #expect(widths.wordFits(titleWidth: nil, bar: bar, direction: .leftToRight), "No measure keeps the label.")
            widths.addLabel = 90
            #expect(!widths.wordFits(titleWidth: nil, bar: bar, direction: .leftToRight))
            widths.addLabel = 40
            #expect(widths.wordFits(titleWidth: nil, bar: bar, direction: .leftToRight))
            #expect(!widths.wordFits(titleWidth: 200, bar: bar, direction: .leftToRight))
        }

        @Test("An Add item in the overflow menu and an unmeasured avatar do not keep the label")
        func addLabelInTheOverflow() {
            var widths = RootBarItemWidths()
            widths.context = 48
            widths.more = 38
            widths.addLabel = 85
            widths.addWord = 20
            let bar = CGRect(x: 0, y: 0, width: 375, height: 0)
            #expect(!widths.wordFits(titleWidth: nil, bar: bar, direction: .leftToRight))
            widths.avatar = CGRect(x: 400, y: 0, width: 56, height: 36)
            #expect(!widths.wordFits(titleWidth: nil, bar: bar, direction: .leftToRight))
            widths.addLabel = 40
            widths.avatar = CGRect(x: 16, y: 0, width: 56, height: 36)
            #expect(widths.wordFits(titleWidth: nil, bar: bar, direction: .leftToRight))
        }
    }
#endif
