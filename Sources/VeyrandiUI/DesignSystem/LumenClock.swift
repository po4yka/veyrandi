#if os(iOS)
    import SwiftUI

    @MainActor @Observable
    final class LumenClock {
        private(set) var date = Date.now
        @ObservationIgnored private(set) var still = Date.now
        var driven = false

        static let frame = 1.0 / 30.0

        func set(_ date: Date) {
            still = date
            self.date = date
        }
    }

    extension EnvironmentValues {
        @Entry var lumenClock: LumenClock?
    }

    struct LumenClockSource<Content: View>: View {
        let clock: LumenClock?
        let paused: Bool
        @ViewBuilder let content: (Date) -> Content

        var body: some View {
            TimelineView(.animation(minimumInterval: LumenClock.frame, paused: paused)) { context in
                content(context.date)
                    .onChange(of: context.date) { _, date in clock?.set(date) }
            }
        }
    }

    struct LumenClockView<Content: View>: View {
        let paused: Bool
        @ViewBuilder let content: (Date) -> Content
        @Environment(\.lumenClock) private var page

        var body: some View {
            if let page {
                Follower(clock: page, paused: paused, content: content)
            } else {
                Alone(paused: paused, content: content)
            }
        }

        private struct Alone: View {
            let paused: Bool
            let content: (Date) -> Content

            var body: some View {
                TimelineView(.animation(minimumInterval: LumenClock.frame, paused: paused)) { context in
                    content(context.date)
                }
            }
        }

        private struct Follower: View {
            let clock: LumenClock
            let paused: Bool
            let content: (Date) -> Content

            var body: some View {
                Reader(clock: clock, paused: paused, content: content)
                    .background {
                        LumenClockSource(clock: clock, paused: paused || clock.driven) { _ in Color.clear }
                    }
            }
        }

        private struct Reader: View {
            let clock: LumenClock
            let paused: Bool
            let content: (Date) -> Content

            var body: some View {
                content(paused ? clock.still : clock.date)
            }
        }
    }
#endif
