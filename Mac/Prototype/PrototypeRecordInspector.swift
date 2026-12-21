#if DEBUG
    import SwiftUI
    import VeyrandiPresentation

    struct PrototypeRecordInspector: View {
        @Binding var book: PrototypeBook
        let selection: Set<PrototypeRecord.ID>
        let editing: Bool
        let hidden: Bool
        let onEdit: () -> Void
        let onCancel: () -> Void
        let onSave: () -> Void
        let onTrash: () -> Void
        @FocusState private var amountFocused: Bool

        private var index: Int? {
            guard selection.count == 1, let id = selection.first else { return nil }
            return book.records.firstIndex { $0.id == id }
        }

        var body: some View {
            ScrollView {
                if let index {
                    VStack(alignment: .leading, spacing: Lumen.cardGap) {
                        if editing { form($book.records[index]) } else { detail(book.records[index]) }
                    }
                    .padding(12)
                } else if selection.count > 1 {
                    VStack(alignment: .leading, spacing: Lumen.cardGap) { summary }.padding(12)
                }
            }
            .scrollContentBackground(.hidden)
            .background { MacLight().ignoresSafeArea() }
        }

        @ViewBuilder private var summary: some View {
            let records = book.records.filter { selection.contains($0.id) }
            let totals = Dictionary(grouping: records, by: \.currency)
                .mapValues { $0.reduce(Decimal.zero) { $0 + $1.amount } }
            VStack(alignment: .leading, spacing: 8) {
                Text(PrototypeWords.records(records.count)).font(Font.allo(.footnote)).foregroundStyle(
                    Lumen.secondaryInk)
                ForEach(totals.keys.sorted(), id: \.self) { currency in
                    Text(PrototypeFigures.styled(totals[currency] ?? 0, currency, size: 26, hidden: hidden))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .macVeil()
            Button(PrototypeWords.moveToTrash, role: .destructive, action: onTrash)
        }

        @ViewBuilder private func detail(_ record: PrototypeRecord) -> some View {
            HStack(alignment: .top, spacing: 12) {
                PrototypeCategoryMark(category: record.category, size: 44)
                VStack(alignment: .leading, spacing: 4) {
                    Text(record.payee.isEmpty ? record.kind.title : record.payee).font(
                        Font.allo(.body, weight: .medium))
                    Text(
                        verbatim:
                            "\(record.account) · \(record.day.formatted(.dateTime.year().month(.abbreviated).day()))"
                    )
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    Text(PrototypeFigures.styled(record.amount, record.currency, size: 26, hidden: hidden))
                        .padding(.top, 8)
                }
                Spacer(minLength: 0)
            }
            .macVeil()
            VStack(spacing: 0) {
                row(PrototypeWords.category, record.category.isEmpty ? PrototypeWords.none : record.category)
                Divider()
                row(PrototypeWords.account, record.account)
                Divider()
                row(PrototypeWords.recordType, record.kind.title)
                Divider()
                row(PrototypeWords.note, record.note.isEmpty ? PrototypeWords.noNote : record.note)
            }
            .macVeil(padding: 4)
            HStack {
                Button(PrototypeWords.moveToTrash, role: .destructive, action: onTrash)
                Spacer()
                Button(PrototypeWords.edit, action: onEdit)
            }
        }

        private func magnitude(_ record: Binding<PrototypeRecord>) -> Binding<Decimal> {
            Binding {
                abs(record.wrappedValue.amount)
            } set: { value in
                let kind = record.wrappedValue.kind
                record.wrappedValue.amount = kind == .income || kind == .refund ? abs(value) : -abs(value)
            }
        }

        private func row(_ label: String, _ value: String) -> some View {
            HStack {
                Text(label)
                Spacer()
                Text(value).foregroundStyle(Lumen.secondaryInk).textSelection(.enabled)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }

        @ViewBuilder private func form(_ record: Binding<PrototypeRecord>) -> some View {
            VStack(alignment: .leading, spacing: 12) {
                Picker(PrototypeWords.recordType, selection: record.kind) {
                    ForEach(PrototypeRecord.Kind.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                LabeledContent(PrototypeWords.amount) {
                    TextField(
                        PrototypeWords.zero, value: magnitude(record),
                        format: .number.precision(.fractionLength(2)).locale(PrototypeLook.locale)
                    )
                    .textFieldStyle(.plain)
                    .multilineTextAlignment(.trailing)
                    .font(Lumen.figureFont(22, weight: .semibold, relativeTo: .title2))
                    .focused($amountFocused)
                }
                Divider()
                PrototypeChips(items: book.categories, selection: record.category)
                Divider()
                LabeledContent(PrototypeWords.payee) {
                    TextField(PrototypeWords.notSet, text: record.payee)
                        .textFieldStyle(.plain).multilineTextAlignment(.trailing)
                }
                Divider()
                Picker(PrototypeWords.account, selection: record.account) {
                    ForEach(book.accounts) { Text($0.name).tag($0.name) }
                }
                Divider()
                DatePicker(PrototypeWords.date, selection: record.day, displayedComponents: .date)
            }
            .macVeil()
            .onAppear { amountFocused = true }
            HStack {
                Button(PrototypeWords.cancel, action: onCancel).keyboardShortcut(.cancelAction)
                Spacer()
                Button(PrototypeWords.save, action: onSave)
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
            }
        }
    }

    struct PrototypeChips: View {
        let items: [String]
        @Binding var selection: String

        var body: some View {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 8)], alignment: .leading, spacing: 8) {
                ForEach(items, id: \.self) { item in
                    let chosen = item == selection
                    Button {
                        selection = item
                    } label: {
                        Text(item).font(Font.allo(.subheadline)).lineLimit(1).frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                            .background(
                                chosen ? PrototypeLook.tint.opacity(0.28) : Color.primary.opacity(0.08), in: .capsule
                            )
                            .overlay { if chosen { Capsule().strokeBorder(PrototypeLook.tint, lineWidth: 1.5) } }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(chosen ? .isSelected : [])
                }
            }
        }
    }
#endif
