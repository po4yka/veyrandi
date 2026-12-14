#if DEBUG
    import SwiftUI

    enum BookWindowVariant: String, CaseIterable, Identifiable {
        case inspector
        case sheet
        case inlineRow

        var id: Self { self }

        var title: String {
            switch self {
            case .inspector: "A: Form in the inspector"
            case .sheet: "B: Form in a sheet"
            case .inlineRow: "C: New row in the table"
            }
        }
    }

    struct BookWindowPrototypeApp: App {
        static let argument = "-show-book-window-prototype"

        @AppStorage("bookWindowPrototypeVariant") private var stored = BookWindowVariant.inspector.rawValue

        var body: some Scene {
            WindowGroup(Text(verbatim: "Veyrandi prototype")) {
                BookWindowPrototypeWindow(variant: BookWindowVariant(rawValue: stored) ?? .inspector)
                    .frame(minWidth: 900, minHeight: 560)
            }
            .defaultSize(width: 1180, height: 760)

            Window(Text(verbatim: "Variants"), id: BookWindowVariantPicker.windowID) {
                BookWindowVariantPicker(stored: $stored)
            }
            .windowResizability(.contentSize)
            .defaultPosition(.topTrailing)
        }
    }

    struct BookWindowVariantPicker: View {
        static let windowID = "book-window-variants"

        @Binding var stored: String

        var body: some View {
            Picker(selection: $stored) {
                ForEach(BookWindowVariant.allCases) { variant in
                    Text(verbatim: variant.title).tag(variant.rawValue)
                }
            } label: {
                Text(verbatim: "Variant")
            }
            .pickerStyle(.radioGroup)
            .padding(20)
            .onAppear {
                if BookWindowVariant(rawValue: stored) == nil { stored = BookWindowVariant.inspector.rawValue }
            }
        }
    }

    struct BookWindowPrototypeWindow: View {
        let variant: BookWindowVariant

        @State private var book = PrototypeBook.sample
        @Environment(\.openWindow) private var openWindow

        var body: some View {
            Group {
                switch variant {
                case .inspector: BookWindowVariantInspector(book: $book)
                case .sheet: BookWindowVariantSheet(book: $book)
                case .inlineRow: BookWindowVariantInlineRow(book: $book)
                }
            }
            .onAppear { openWindow(id: BookWindowVariantPicker.windowID) }
        }
    }
#endif
