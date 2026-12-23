#if os(iOS)
    extension NativeCountryScene {
        static let easternAfrica: [String: NativeCountryScene] = [
            "BI": NativeCountryScene(
                layers: [NativeBurundiScene.hills, NativeBurundiScene.royalHouse, NativeBurundiScene.shore],
                movingLayer: 2, traveller: NativeBurundiScene.lampBoat),
            "BW": NativeCountryScene(
                layers: [NativeBotswanaScene.delta, NativeBotswanaScene.island, NativeBotswanaScene.channel],
                movingLayer: 2, traveller: NativeBotswanaScene.elephants),
            "DJ": NativeCountryScene(
                layers: [NativeDjiboutiScene.steam, NativeDjiboutiScene.chimneys, NativeDjiboutiScene.saltLake],
                movingLayer: 1, traveller: NativeDjiboutiScene.flamingos),
            "ER": NativeCountryScene(
                layers: [NativeEritreaScene.cathedral, NativeEritreaScene.garage, NativeEritreaScene.avenue],
                movingLayer: 2, traveller: NativeEritreaScene.car),
            "ET": NativeCountryScene(
                layers: [NativeEthiopiaScene.highlands, NativeEthiopiaScene.pit, NativeEthiopiaScene.church],
                movingLayer: 1, traveller: NativeEthiopiaScene.vulture),
            "KE": NativeCountryScene(
                layers: [NativeKenyaScene.mountain, NativeKenyaScene.acacia, NativeKenyaScene.plain],
                movingLayer: 1, traveller: NativeKenyaScene.balloon),
            "KM": NativeCountryScene(
                layers: [NativeComorosScene.volcano, NativeComorosScene.mosque, NativeComorosScene.harbour],
                movingLayer: 2, traveller: NativeComorosScene.dhow),
            "LS": NativeCountryScene(
                layers: [NativeLesothoScene.mountains, NativeLesothoScene.hatRock, NativeLesothoScene.village],
                movingLayer: 2, traveller: NativeLesothoScene.pony),
            "MG": NativeCountryScene(
                layers: [NativeMadagascarScene.sunset, NativeMadagascarScene.avenue, NativeMadagascarScene.road],
                movingLayer: 2, traveller: NativeMadagascarScene.zebuCart),
            "MU": NativeCountryScene(
                layers: [NativeMauritiusScene.morne, NativeMauritiusScene.estate, NativeMauritiusScene.lagoon],
                movingLayer: 2, traveller: NativeMauritiusScene.pirogue),
            "MW": NativeCountryScene(
                layers: [NativeMalawiScene.sunrise, NativeMalawiScene.cathedral, NativeMalawiScene.lake],
                movingLayer: 2, traveller: NativeMalawiScene.steamer),
            "MZ": NativeCountryScene(
                layers: [NativeMozambiqueScene.garden, NativeMozambiqueScene.station, NativeMozambiqueScene.square],
                movingLayer: 2, traveller: NativeMozambiqueScene.txopela),
            "NA": NativeCountryScene(
                layers: [NativeNamibiaScene.dunes, NativeNamibiaScene.pan, NativeNamibiaScene.foreground],
                movingLayer: 2, traveller: NativeNamibiaScene.oryx),
            "RE": NativeCountryScene(
                layers: [NativeReunionScene.volcano, NativeReunionScene.house, NativeReunionScene.coast],
                movingLayer: 1, traveller: NativeReunionScene.tropicbird),
            "RW": NativeCountryScene(
                layers: [NativeRwandaScene.volcanoes, NativeRwandaScene.terraces, NativeRwandaScene.bamboo],
                movingLayer: 2, traveller: NativeRwandaScene.gorilla),
            "SC": NativeCountryScene(
                layers: [NativeSeychellesScene.lagoon, NativeSeychellesScene.boulders, NativeSeychellesScene.beach],
                movingLayer: 2, traveller: NativeSeychellesScene.tortoise),
            "SO": NativeCountryScene(
                layers: [NativeSomaliaScene.cape, NativeSomaliaScene.camp, NativeSomaliaScene.foreground],
                movingLayer: 2, traveller: NativeSomaliaScene.camels),
            "SS": NativeCountryScene(
                layers: [NativeSouthSudanScene.river, NativeSouthSudanScene.homestead, NativeSouthSudanScene.swamp],
                movingLayer: 2, traveller: NativeSouthSudanScene.cattle),
            "SZ": NativeCountryScene(
                layers: [NativeEswatiniScene.granite, NativeEswatiniScene.huts, NativeEswatiniScene.garden],
                movingLayer: 2, traveller: NativeEswatiniScene.rhino),
            "TZ": NativeCountryScene(
                layers: [NativeTanzaniaScene.kilimanjaro, NativeTanzaniaScene.kopje, NativeTanzaniaScene.grass],
                movingLayer: 2, traveller: NativeTanzaniaScene.herd),
            "UG": NativeCountryScene(
                layers: [NativeUgandaScene.gorge, NativeUgandaScene.falls, NativeUgandaScene.river],
                movingLayer: 1, traveller: NativeUgandaScene.crane),
            "YT": NativeCountryScene(
                layers: [NativeMayotteScene.choungui, NativeMayotteScene.bangas, NativeMayotteScene.reef],
                movingLayer: 2, traveller: NativeMayotteScene.whale),
            "ZA": NativeCountryScene(
                layers: [
                    NativeSouthAfricaScene.tableMountain, NativeSouthAfricaScene.huts, NativeSouthAfricaScene.sand,
                ],
                movingLayer: 2, traveller: NativeSouthAfricaScene.penguins),
            "ZM": NativeCountryScene(
                layers: [NativeZambiaScene.falls, NativeZambiaScene.bridge, NativeZambiaScene.rapids],
                movingLayer: 1, traveller: NativeZambiaScene.steamTrain),
            "ZW": NativeCountryScene(
                layers: [NativeZimbabweScene.kopje, NativeZimbabweScene.enclosure, NativeZimbabweScene.boulders],
                movingLayer: 2, traveller: NativeZimbabweScene.zebras),
        ]
    }
#endif
