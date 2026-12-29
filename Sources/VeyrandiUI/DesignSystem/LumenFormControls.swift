#if os(iOS)
    import SwiftUI

    private struct LumenSheetTitle: ViewModifier {
        private struct Fit: Hashable {
            var text: String
            var width: CGFloat
            var size: DynamicTypeSize
        }

        let title: (Localizer) -> String
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.verticalSizeClass) private var heightClass
        @State private var width: CGFloat = 0
        @State private var fits: Bool?

        func body(content: Content) -> some View {
            let text = title(Localizer(locale: locale))
            let ownRow = fits == false || (textSize.isAccessibilitySize && heightClass != .compact)
            content
                .navigationTitle(Text(verbatim: text))
                .toolbarTitleDisplayMode(.inline)
                .toolbar(removing: ownRow ? .title : nil)
                .toolbar {
                    if fits == nil, !ownRow {
                        ToolbarItem(placement: .principal) { measure(text) }
                    }
                }
                .safeAreaBar(edge: .top, spacing: 0) {
                    if ownRow { row(text) }
                }
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.width
                } action: {
                    width = $0
                }
                .onChange(of: Fit(text: text, width: width, size: textSize)) { fits = nil }
        }

        private func measure(_ text: String) -> some View {
            ViewThatFits(in: .horizontal) {
                Text(verbatim: text).fixedSize().onAppear { fits = true }
                Text(verbatim: text).lineLimit(1).onAppear { fits = false }
            }
            .font(.headline)
        }

        private func row(_ text: String) -> some View {
            LumenWords(verbatim: text)
                .font(.headline)
                .dynamicTypeSize(...DynamicTypeSize.accessibility3)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("native.sheet.title")
        }
    }

    private struct LumenSegmentedPicker: ViewModifier {
        @Environment(\.dynamicTypeSize) private var textSize

        func body(content: Content) -> some View {
            if textSize.isAccessibilitySize {
                content.pickerStyle(.inline)
            } else {
                content.pickerStyle(.segmented)
            }
        }
    }

    struct LumenPicker<Selection: Hashable, Options: View, Title: View>: View {
        @Binding var selection: Selection
        @ViewBuilder let content: Options
        @ViewBuilder let label: Title
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            if textSize.isAccessibilitySize {
                Group(subviews: content) { options in
                    if let value = options.first(where: {
                        $0.containerValues.tag(for: Selection.self) == selection
                    }) {
                        VStack(alignment: .leading, spacing: 4) {
                            label.fixedSize(horizontal: false, vertical: true)
                                .accessibilityRepresentation { EmptyView() }
                            menu(whole(value))
                        }
                    } else {
                        picker
                    }
                }
            } else {
                picker
            }
        }

        private var picker: some View {
            Picker(selection: $selection) {
                content
            } label: {
                label
            }
        }

        private func whole(_ value: Subview) -> some View {
            value.multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
        }

        private func menu(_ value: some View) -> some View {
            HStack(spacing: 8) {
                value
                Image(systemName: "chevron.up.chevron.down").imageScale(.small)
            }
            .padding(.trailing, 12)
            .hidden()
            .accessibilityRepresentation { EmptyView() }
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay {
                GeometryReader { row in
                    Picker(selection: $selection) {
                        content
                    } label: {
                        label
                    } currentValueLabel: {
                        HStack { value }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(minHeight: row.size.height)
                    .accessibilityActivationPoint(.center)
                }
                .padding(.leading, -11)
            }
        }
    }

    extension View {
        func lumenSheetTitle(_ key: String.LocalizationValue) -> some View {
            modifier(LumenSheetTitle { $0(key) })
        }

        func lumenSheetTitle(verbatim text: String) -> some View {
            modifier(LumenSheetTitle { _ in text })
        }

        func lumenKeyboardDone(
            _ typing: Bool, identifier: String, done: @escaping () -> Void
        ) -> some View {
            safeAreaInset(edge: .bottom, alignment: .trailing, spacing: 0) {
                if typing {
                    Button(action: done) { Text.shell("Done") }
                        .buttonStyle(.glass)
                        .accessibilityIdentifier(identifier)
                        .padding(.horizontal, 16).padding(.vertical, 8)
                }
            }
        }

        func lumenSegmentedPicker() -> some View {
            modifier(LumenSegmentedPicker())
        }
    }
#endif
