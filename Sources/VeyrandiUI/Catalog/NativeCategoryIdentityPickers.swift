#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCategoryIdentityPickers: View {
        @Binding var icon: CategoryIcon
        @Binding var color: CategoryColor?

        var body: some View {
            link("Icon", to: icon) {
                NativeCategoryIconMark(icon: icon)
            } choices: {
                iconRow(.tag)
                ForEach(CategoryIconGroup.all) { group in
                    Section {
                        ForEach(group.icons, id: \.self, content: iconRow)
                    } header: {
                        LumenWords(String.LocalizationValue(group.title))
                    }
                }
            }
            .accessibilityIdentifier("native.catalog.icon")
            link("Color", to: color) {
                if let color { NativeCategoryColorMark(color: color) }
            } choices: {
                ForEach(CategoryColor.allCases, id: \.self) { choice in
                    NativeCategoryIdentityChoice(value: choice, selection: $color) {
                        NativeCategoryColorMark(color: choice)
                    }
                }
            }
            .accessibilityIdentifier("native.catalog.color")
        }

        private func iconRow(_ choice: CategoryIcon) -> some View {
            NativeCategoryIdentityChoice(value: choice, selection: Binding($icon)) {
                NativeCategoryIconMark(icon: choice)
            }
        }

        private func link(
            _ title: LocalizedStringKey, to selection: (some Hashable)?, @ViewBuilder mark: () -> some View,
            @ViewBuilder choices: @escaping () -> some View
        ) -> some View {
            NavigationLink {
                ScrollViewReader { proxy in
                    LumenList(content: choices).onAppear {
                        if let selection { proxy.scrollTo(selection, anchor: .center) }
                    }
                }
                .navigationTitle(Text.shell(title))
                .toolbarTitleDisplayMode(.inline)
            } label: {
                LabeledContent(content: mark) { Text.shell(title) }.labelStyle(.titleAndIcon)
            }
        }
    }

    private struct NativeCategoryIdentityChoice<Value: Hashable, Mark: View>: View {
        let value: Value
        @Binding var selection: Value?
        @ViewBuilder let mark: Mark
        @Environment(\.dismiss) private var dismiss

        var body: some View {
            Button {
                selection = value; dismiss()
            } label: {
                HStack {
                    mark
                    Spacer()
                    if selection == value {
                        Image(systemName: "checkmark").foregroundStyle(.tint).accessibilityHidden(true)
                    }
                }
            }
            .foregroundStyle(.primary)
            .accessibilityAddTraits(selection == value ? .isSelected : [])
            .lumenRowID(value)
        }
    }

    private struct NativeCategoryIconMark: View {
        let icon: CategoryIcon
        @Environment(\.colorSchemeContrast) private var contrast

        var body: some View {
            Label {
                LumenWords(String.LocalizationValue(icon.nativeTitle))
            } icon: {
                Image(icon.rawValue, bundle: .presentation)
                    .symbolRenderingMode(contrast == .standard ? .hierarchical : .monochrome)
                    .foregroundStyle(Color.primary)
            }
        }
    }

    private struct NativeCategoryColorMark: View {
        let color: CategoryColor

        var body: some View {
            Label {
                LumenWords(String.LocalizationValue(color.nativeTitle))
            } icon: {
                Image(systemName: "circle.fill").foregroundStyle(OverviewColors.category(color))
            }
        }
    }
#endif
