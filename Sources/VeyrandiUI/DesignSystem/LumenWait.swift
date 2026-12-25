#if os(iOS)
    import SwiftUI

    struct LumenSpinner: View {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            Group {
                if reduceMotion {
                    Image(systemName: "progress.indicator").foregroundStyle(.secondary)
                } else {
                    ProgressView()
                }
            }
            .accessibilityLabel(Text.shell("wait.spoken"))
        }
    }

    private struct LumenHoldModifier: ViewModifier {
        @State private var shown = false

        func body(content: Content) -> some View {
            content
                .opacity(shown ? 1 : 0)
                .accessibilityHidden(!shown)
                .task { shown = await LumenHeroMotion.held() }
        }
    }

    extension EnvironmentValues {
        @Entry var lumenCapsule = false
    }

    private struct LumenWorkingModifier: ViewModifier {
        let working: Bool
        @Environment(\.lumenCapsule) private var capsule
        @State private var slow = false

        func body(content: Content) -> some View {
            if capsule {
                content.foregroundStyle(slow ? AnyShapeStyle(.clear) : AnyShapeStyle(.foreground))
                    .overlay { if slow { LumenSpinner() } }.lumenSlow(working, $slow)
            } else {
                HStack(spacing: 8) {
                    content.frame(maxWidth: .infinity, alignment: .leading)
                    Color.clear.frame(width: 20, height: 20)
                        .overlay { if working { LumenSpinner().lumenHold() } }
                }
            }
        }
    }

    struct LumenWaitRows: View {
        var count = 3
        @State private var shown = false

        var body: some View {
            ForEach(0..<count, id: \.self) { index in
                if shown {
                    row(index).accessibilityHidden(index > 0)
                } else {
                    row(index).opacity(0).accessibilityHidden(true).lumenOpenRows()
                        .task { if index == 0 { shown = await LumenHeroMotion.held() } }
                }
            }
        }

        private func row(_ index: Int) -> some View {
            LabeledContent {
                Text(verbatim: "000 000")
            } label: {
                Text(verbatim: index.isMultiple(of: 2) ? "Placeholder" : "Placeholder row")
            }
            .lumenPlaceholder()
        }
    }

    struct LumenRunStatus: View {
        let label: LocalizedStringResource
        let sweeps: Bool
        let onCancel: (() -> Void)?
        @Environment(\.locale) private var locale

        var body: some View {
            var localized = label
            localized.locale = locale
            return OrbStatusLayout(accessibilitySize: false) {
                Text(localized).font(Font.allo(.body)).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("orb.status")
                if let onCancel {
                    Button(action: onCancel) {
                        Text("Cancel", bundle: Bundle.veyrandiUI)
                    }
                    .buttonStyle(.bordered).controlSize(.large)
                    .accessibilityIdentifier("orb.cancel")
                }
            }
            .scanSweep(active: sweeps)
        }
    }

    struct LumenWaitStatus: View {
        let label: String.LocalizationValue
        var sweeps = false
        var onCancel: (() -> Void)?

        var body: some View {
            LumenRunStatus(
                label: LocalizedStringResource(label, bundle: .atURL(Bundle.veyrandiUI.bundleURL)), sweeps: sweeps,
                onCancel: onCancel
            )
            .lumenHold()
            .lumenOpenRows()
        }
    }

    struct LumenWaitBlock: View {
        var chart: CGFloat = 0

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                Text(verbatim: "Placeholder").font(Font.allo(.subheadline))
                Text(verbatim: "000 000").font(Lumen.figureFont(34, weight: .semibold, relativeTo: .largeTitle))
                Text(verbatim: "Placeholder placeholder").font(Font.allo(.subheadline))
                if chart > 0 {
                    RoundedRectangle(cornerRadius: Lumen.innerRadius, style: .continuous).fill(.quaternary)
                        .frame(height: chart).opacity(0.4)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .lumenPlaceholder()
            .lumenHold()
        }
    }

    struct LumenWorkButton<Label: View>: View {
        var role: ButtonRole?
        let action: () async -> Void
        @ViewBuilder let label: Label
        @State private var working = false

        var body: some View {
            Button(role: role) {
                guard !working else { return }
                working = true
                Task {
                    await action()
                    working = false
                }
            } label: {
                label.lumenWorking(working)
            }
        }
    }

    extension LumenHeroMotion {
        static func held() async -> Bool {
            do {
                try await Task.sleep(for: hold)
                return true
            } catch {
                return false
            }
        }
    }

    extension View {
        func lumenHold() -> some View { modifier(LumenHoldModifier()) }

        func lumenPlaceholder() -> some View {
            redacted(reason: .placeholder).accessibilityRepresentation { LumenSpinner() }
        }

        func lumenSlow(_ waiting: Bool, _ slow: Binding<Bool>) -> some View {
            task(id: waiting) {
                slow.wrappedValue = false
                if waiting { slow.wrappedValue = await LumenHeroMotion.held() }
            }
        }

        func lumenKept(_ waiting: Bool, slow: Bool) -> some View {
            lumenPending(waiting && slow).allowsHitTesting(!waiting).accessibilityHidden(waiting)
        }

        func lumenSpoken(_ slow: Bool) -> some View {
            overlay { if slow { Color.clear.accessibilityRepresentation { LumenSpinner() } } }
        }

        func lumenWorking(_ working: Bool) -> some View { modifier(LumenWorkingModifier(working: working)) }
    }
#endif
