#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    /// The Transactions items of the More menu. Transactions sets them, so each item acts on its list.
    struct NativeTransactionsMenu {
        let selecting: Bool
        let select: () -> Void
        let filters: () -> Void
        let importStatement: () -> Void
        /// The shown records; nil while amounts are hidden or the list is empty.
        let export: (records: [LedgerEvent], book: LedgerBook)?
    }

    /// The Capital items of the More menu. Capital sets them, so each item opens its form on Capital.
    struct NativeCapitalMenu {
        let canCreate: Bool
        let canSaveSnapshot: Bool
        let canReorder: Bool
        let investment: () -> Void
        let noncash: (NoncashDirection) -> Void
        let debt: () -> Void
        let snapshot: () -> Void
        let growth: () -> Void
        let addAccount: () -> Void
        let reorder: () -> Void
    }

    extension EnvironmentValues {
        @Entry var transactionsMenu: NativeTransactionsMenu?
        @Entry var capitalMenu: NativeCapitalMenu?
    }

    struct NativeTransactionsMenuItems: View {
        let menu: NativeTransactionsMenu
        @Environment(\.locale) private var locale

        var body: some View {
            if !menu.selecting {
                rootMenuItem("Select", symbol: "checkmark.circle", id: "native.transactions.select", menu.select)
                    .nativeWriteControl()
            }
            rootMenuItem(
                "Filters", symbol: "line.3.horizontal.decrease", id: "native.transactions.filters", menu.filters)
            rootMenuItem(
                "Import statement", symbol: "square.and.arrow.down", id: "native.transactions.import",
                menu.importStatement
            )
            .nativeWriteControl()
            if let export = menu.export {
                ShareLink(
                    item: NativeCSVDocument(
                        fileName: Localizer(locale: locale)("Records"), records: export.records, book: export.book),
                    preview: SharePreview(Localizer(locale: locale)("Records"))
                ) {
                    Label {
                        Text.shell("Export these records")
                    } icon: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
                .accessibilityIdentifier("native.transactions.export")
            }
        }
    }

    struct NativeCapitalMenuItems: View {
        let menu: NativeCapitalMenu

        var body: some View {
            rootMenuItem(
                "New investment holding", symbol: "chart.line.uptrend.xyaxis", id: "native.investment.new",
                menu.investment
            )
            .disabled(!menu.canCreate).nativeWriteControl()
            rootMenuItem("New asset", symbol: "shippingbox", id: "native.noncash.new.asset") {
                menu.noncash(.asset)
            }
            .disabled(!menu.canCreate).nativeWriteControl()
            rootMenuItem("New debt", symbol: "creditcard", id: "native.debt.new", menu.debt)
                .disabled(!menu.canCreate).nativeWriteControl()
            rootMenuItem("New liability", symbol: "minus.circle", id: "native.noncash.new.liability") {
                menu.noncash(.liability)
            }
            .disabled(!menu.canCreate).nativeWriteControl()
            rootMenuItem("Save snapshot", symbol: "camera", id: "native.capital.snapshot.save", menu.snapshot)
                .disabled(!menu.canSaveSnapshot).nativeWriteControl()
            rootMenuItem(
                "Growth scenario", symbol: "chart.xyaxis.line", id: "native.growth.open", menu.growth)
            rootMenuItem("Add account", symbol: "plus.circle", id: "native.accounts.add", menu.addAccount)
                .nativeWriteControl()
            if menu.canReorder {
                rootMenuItem(
                    "Reorder accounts", symbol: "arrow.up.arrow.down", id: "native.accounts.reorder", menu.reorder
                )
                .nativeWriteControl()
            }
        }
    }

    /// One command of a root More menu. It returns the Button itself, so a Menu keeps its identifier;
    /// a wrapping View would drop it.
    @MainActor func rootMenuItem(
        _ title: LocalizedStringKey, symbol: String, id: String, _ action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label {
                Text.shell(title)
            } icon: {
                Image(systemName: symbol)
            }
        }
        .accessibilityIdentifier(id)
    }
#endif
