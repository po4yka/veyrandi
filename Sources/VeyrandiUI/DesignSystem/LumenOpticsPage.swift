#if os(iOS)
    public import SwiftUI

    extension EnvironmentValues {
        @Entry public var lumenOpticsMotion: (any LumenOpticsMotion)?
    }

    struct LumenOpticsPlace: Equatable, Sendable {
        var top = 0.0
        var inset = SIMD2<Double>.zero
    }

    struct LumenOpticsPage: ViewModifier {
        let mood: LumenMood
        let isActive: Bool
        let isShown: Bool
        let animated: Bool
        let lowPower: Bool
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.displayScale) private var displayScale
        @Environment(\.nativePalette) private var palette
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.isPresented) private var isPresented
        @Environment(\.lumenOpticsMotion) private var motion
        @Environment(\.nativeDevicePreferences) private var preferences
        @State private var place = LumenOpticsPlace()
        @State private var loop = LumenLoop()
        @State private var responses = LumenOpticsResponses(motion: nil)

        func body(content: Content) -> some View {
            let light = isActive ? light : nil
            content
                .environment(\.lumenOpticsLight, light)
                .environment(\.lumenOpticsResponses, light == nil ? nil : responses)
                .background {
                    if let light, isShown {
                        ZStack {
                            Color(light.page).ignoresSafeArea()
                            LumenOpticsBackdrop(light: light).id(mood).transition(.opacity).zIndex(1)
                        }
                        .animation(hidden ? nil : reduceMotion ? Motion.fade : Motion.lumen, value: mood)
                        .environment(\.lumenOpticsResponses, responses)
                        .allowedDynamicRange(light.bright == nil ? nil : .constrainedHigh)
                        .accessibilityHidden(true)
                    }
                }
                .onGeometryChange(for: LumenOpticsPlace.self) { proxy in
                    let frame = proxy.frame(in: .global)
                    let insets = proxy.safeAreaInsets
                    return LumenOpticsPlace(
                        top: insets.top, inset: SIMD2(insets.leading - frame.minX, insets.top - frame.minY))
                } action: { value in
                    place = value
                }
                .onChange(of: animated, initial: true) { loop.set(running: animated, at: .now) }
                .onChange(of: [isActive && animated, preferences.tiltAndTouchEffects], initial: true) { _, now in
                    responses.motion = motion
                    responses.isOn = now[1]
                    if now[0] { responses.start() } else { responses.stop() }
                    #if DEBUG
                        if now == [true, true], let tilt = LumenLaunchArgument.double("overview-probe-tilt") {
                            responses.hold(SIMD2(tilt, 0))
                        }
                    #endif
                }
                .onDisappear { responses.stop() }
        }

        private var light: LumenOpticsLight {
            var values = EnvironmentValues()
            values.colorScheme = colorScheme
            let recipe = LumenOpticsRecipe(
                mood: mood, lines: false, day: .both, dark: colorScheme == .dark, tuning: [:], hasRange: !lowPower,
                palette: palette, environment: values)
            var light = recipe.light(place: place, scale: displayScale, still: reduceMotion, paused: !animated)
            light.loop = loop
            light.presented = isPresented
            return light
        }
    }
#endif
