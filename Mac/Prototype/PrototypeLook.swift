#if DEBUG
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    enum PrototypeWords {
        static let title = "Transactions"
        static let subtitle = "December 2026"
        static let previousMonth = "Previous month"
        static let nextMonth = "Next month"
        static let add = "Add"
        static let showAmounts = "Show amounts"
        static let hideAmounts = "Hide amounts"
        static let inspector = "Inspector"
        static let review = "Review"
        static let record = "Record"
        static let account = "Account"
        static let date = "Date"
        static let amount = "Amount"
        static let newest = "Newest first"
        static let oldest = "Oldest first"
        static let showNewest = "Show the newest days first"
        static let showOldest = "Show the oldest days first"
        static let today = "Today"
        static let edit = "Edit"
        static let moveToTrash = "Move to Trash"
        static let trashOne = "Move this record to the Trash?"
        static let trashUndo = "You can undo this with Edit > Undo."
        static let editRecord = "Edit Record"
        static let addRecord = "Add Record"
        static let difference = "Difference"
        static let income = "Income"
        static let expense = "Expense"
        static let dailyExpense = "Daily expense"
        static let showAllDays = "Show all days"
        static let day = "Day"
        static let average = "Average"
        static let category = "Category"
        static let recordType = "Record type"
        static let note = "Note"
        static let none = "None"
        static let noNote = "No note"
        static let payee = "Payee"
        static let notSet = "Not set"
        static let zero = "0.00"
        static let cancel = "Cancel"
        static let save = "Save"
        static let hiddenAmount = "••••"

        static func trashMany(_ count: Int) -> String { "Move \(count) records to the Trash?" }
        static func records(_ count: Int) -> String { "\(count) records" }
        static func aDay(_ amount: String) -> String { "\(amount) a day" }
        static func period(to day: Int) -> String { "\(difference) · Dec 1–\(day)" }
    }

    enum PrototypeLook {
        static let tint = Color("ShellTint", bundle: .presentation)
        static let locale = Locale(identifier: "en_US")
        static let bookCurrency = "EUR"
    }

    struct PrototypeLight: View {
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

        private static let seed = CGPoint(x: .random(in: 0...64), y: .random(in: 0...64))

        var body: some View {
            let calm = min(contrast == .increased ? 0.4 : 1, reduceTransparency ? 0.4 : 1)
            let strength = calm * (colorScheme == .dark ? 0.4 : 1)
            ZStack {
                Lumen.page
                GeometryReader { proxy in
                    let frame = proxy.frame(in: .global)
                    LumenLightField(
                        mood: .neutral, seed: Self.seed, time: 0, top: 52, reach: 420, crown: strength,
                        base: 0.7 * strength
                    )
                    .frame(width: max(frame.maxX, 1), height: max(frame.maxY, 1))
                    .offset(x: -frame.minX, y: -frame.minY)
                }
                .clipped()
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    extension View {
        func prototypeVeil(padding: CGFloat = Lumen.cardPadding) -> some View {
            self.padding(padding)
                .background { LumenVeilFill() }
                .overlay { LumenVeilEdge() }
        }
    }

    @MainActor enum PrototypeFigures {
        static func plain(_ amount: Decimal, _ currency: String, signed: Bool, hidden: Bool) -> String {
            if hidden { return PrototypeWords.hiddenAmount }
            let style = Decimal.FormatStyle.Currency(code: currency, locale: PrototypeLook.locale)
                .sign(strategy: signed ? .always(showZero: false) : .automatic)
            return amount.formatted(style).replacingOccurrences(of: "-", with: "\u{2212}")
        }

        static func styled(
            _ amount: Decimal, _ currency: String, size: CGFloat, weight: Font.Weight = .semibold, hidden: Bool
        ) -> AttributedString {
            let style = Decimal.FormatStyle.Currency(code: currency, locale: PrototypeLook.locale)
                .sign(strategy: .always(showZero: false))
            let formatted = (hidden ? Decimal.zero : amount).formatted(style.attributed)
            let whole = Lumen.figureFont(size, weight: weight, relativeTo: .title)
            let minor = Lumen.figureFont((size * Lumen.minorScale).rounded(), weight: .medium, relativeTo: .title)
            var result = AttributedString()
            var placedDots = false
            for run in formatted.runs {
                var piece = AttributedString(String(formatted[run.range].characters))
                let isSymbol = run.numberPart == nil && run.numberSymbol == nil
                let isWhole =
                    run.numberPart == .integer || run.numberSymbol == .groupingSeparator || run.numberSymbol == .sign
                if hidden {
                    guard isSymbol || !placedDots else { continue }
                    if !isSymbol {
                        placedDots = true
                        piece = AttributedString(PrototypeWords.hiddenAmount)
                    }
                }
                if run.numberSymbol == .sign {
                    piece = AttributedString(String(piece.characters).replacingOccurrences(of: "-", with: "\u{2212}"))
                }
                piece.font = isWhole ? whole : minor
                piece.foregroundColor = isWhole ? Color.primary : Lumen.secondaryInk
                result += piece
            }
            return result
        }
    }

    struct PrototypeCategoryMark: View {
        let category: String
        var size: CGFloat = 30
        @Environment(\.colorScheme) private var colorScheme

        private var color: Color {
            switch category {
            case "Food": Lumen.category(.eating)
            case "Groceries": Lumen.category(.groceries)
            case "Transport": Lumen.category(.transport)
            case "Subscriptions": Lumen.category(.subscriptions)
            case "Health": Lumen.category(.health)
            case "Books": Lumen.category(.travel)
            case "Utilities": Lumen.category(.housing)
            case "Salary": Lumen.income
            default: Lumen.category(nil)
            }
        }

        private var symbol: String {
            switch category {
            case "Food": "fork.knife"
            case "Groceries": "basket"
            case "Transport": "tram"
            case "Subscriptions": "arrow.triangle.2.circlepath"
            case "Health": "cross.case"
            case "Books": "book"
            case "Utilities": "house"
            case "Salary": "banknote"
            default: "arrow.left.arrow.right"
            }
        }

        var body: some View {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(Lumen.tile(color, in: colorScheme))
                .frame(width: size, height: size)
                .overlay {
                    Image(systemName: symbol).font(.system(size: size * 0.47, weight: .medium)).foregroundStyle(color)
                }
                .accessibilityHidden(true)
        }
    }

    struct PrototypeSecondaryInk: ViewModifier {
        @Environment(\.backgroundProminence) private var prominence

        func body(content: Content) -> some View {
            content.foregroundStyle(
                prominence == .increased ? AnyShapeStyle(.secondary) : AnyShapeStyle(Lumen.secondaryInk))
        }
    }

    enum PrototypePeriod {
        static let calendar: Calendar = {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .gmt
            return calendar
        }()
        static let today = calendar.component(.day, from: PrototypeBook.today)
        static let start = PrototypeBook.today.addingTimeInterval(-86400 * Double(today - 1))
        static let length = 31

        static func day(_ date: Date) -> Int { calendar.component(.day, from: date) }
        static func date(_ day: Int) -> Date { start.addingTimeInterval(86400 * Double(day - 1)) }
    }
#endif
