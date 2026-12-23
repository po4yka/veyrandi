#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRuleRow: View {
        let rule: ClassificationRule
        let summary: NativeRuleSummary
        let open: Bool
        let plays: Bool
        let played: () -> Void
        let toggle: () -> Void
        let edit: () -> Void
        @Environment(\.locale) private var locale
        @State private var passes = 0

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                Button(action: toggle) {
                    HStack(spacing: 12) {
                        NativeRuleFace(summary: summary, passes: passes, captions: !open)
                        Image(systemName: "chevron.forward").font(Font.allo(.footnote))
                            .foregroundStyle(Lumen.secondaryInk).rotationEffect(.degrees(open ? 90 : 0))
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.lumenRowPress)
                .accessibilityLabel(Text(verbatim: summary.spoken(Localizer(locale: locale))))
                .accessibilityAddTraits(open ? .isSelected : [])
                .accessibilityIdentifier("native.rules.item.\(rule.id.rawValue.uuidString)")
                if open { details.transition(.opacity) }
            }
            .padding(.vertical, 4)
            .onChange(of: plays, initial: true) {
                guard plays else { return }
                passes += 1
                played()
            }
        }

        private var details: some View {
            VStack(alignment: .leading, spacing: 12) {
                if rule.conditions.isEmpty {
                    Text.shell("With no conditions, this rule matches every new record.")
                }
                NativeRuleCommandContent(value: rule)
                Button(action: edit) { Text.shell("Edit") }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.rules.edit").nativeWriteControl()
            }
        }
    }

    struct NativeRuleFace: View {
        let summary: NativeRuleSummary
        let passes: Int
        let captions: Bool
        @Environment(\.dynamicTypeSize) private var textSize

        private var conditions: [String] { summary.conditions.map(\.value) }
        private var outcomes: [String] { summary.outcomes.map(\.value) }

        var body: some View {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 12) {
                    if let mark = summary.marks.first { line(conditions) { NativeRuleTile(mark: mark) } }
                    if let outcome = summary.outcomes.first {
                        line(outcomes) { NativeRuleDisc(outcome: outcome, fill: summary.active ? 1 : 0) }
                    }
                    archived
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    NativeRuleThread(
                        marks: summary.marks, outcome: summary.outcomes.first, active: summary.active, passes: passes)
                    if captions {
                        HStack(alignment: .top, spacing: 16) {
                            VStack(alignment: .leading, spacing: 4) {
                                caption(conditions); archived
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            VStack(alignment: .trailing, spacing: 4) { caption(outcomes) }
                                .multilineTextAlignment(.trailing).frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .transition(.opacity)
                    }
                }
            }
        }

        private func line(_ values: [String], @ViewBuilder mark: () -> some View) -> some View {
            HStack(alignment: .top, spacing: 12) {
                mark()
                VStack(alignment: .leading, spacing: 4) { caption(values) }
            }
        }

        @ViewBuilder private func caption(_ values: [String]) -> some View {
            if let first = values.first {
                Text(verbatim: first).foregroundStyle(Color.primary)
                if values.count > 1 {
                    Text(verbatim: values.dropFirst().joined(separator: " · "))
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
            }
        }

        @ViewBuilder private var archived: some View {
            if !summary.active {
                Text.shell("Archived").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            }
        }
    }

    struct NativeRuleSlot: View {
        let add: () -> Void
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    if !textSize.isAccessibilitySize {
                        NativeRuleThread(marks: [.symbol("storefront")], outcome: nil)
                    }
                    HStack(alignment: .top, spacing: 16) {
                        Text.shell("Payee")
                        Spacer(minLength: 0)
                        Text.shell("Category")
                    }
                    .foregroundStyle(Lumen.secondaryInk)
                    .accessibilityHidden(true)
                }
                Text.shell("A rule changes new drafts. Saved records keep their classification.")
                    .foregroundStyle(Color.primary)
                Button(action: add) { Text.shell("Add a rule") }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.rules.new").nativeWriteControl()
            }
            .padding(.vertical, 4)
        }
    }
#endif
