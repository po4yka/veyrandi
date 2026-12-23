#if os(iOS)
    extension NativeCountryScene {
        static let all: [String: NativeCountryScene] = [
            first, westernEurope, easternEurope, middleEast, eastAsia, oceania,
            westernAfrica, easternAfrica, caribbean, americas,
        ].reduce(into: [:]) { $0.merge($1) { scene, _ in scene } }

        static func of(_ country: String) -> NativeCountryScene { all[country] ?? neutral }
    }
#endif
