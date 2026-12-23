#if os(iOS)
    extension NativeCountryScene {
        static let oceania: [String: NativeCountryScene] = [
            "AU": NativeCountryScene(
                layers: [NativeAustraliaScene.shore, NativeAustraliaScene.bridge, NativeAustraliaScene.harbour],
                movingLayer: 1, traveller: NativeAustraliaScene.ferry),
            "NZ": NativeCountryScene(
                layers: [NativeNewZealandScene.peak, NativeNewZealandScene.fiord, NativeNewZealandScene.bank],
                movingLayer: 1, traveller: NativeNewZealandScene.kea),
            "PG": NativeCountryScene(
                layers: [
                    NativePapuaNewGuineaScene.forest, NativePapuaNewGuineaScene.house, NativePapuaNewGuineaScene.river,
                ], movingLayer: 1, traveller: NativePapuaNewGuineaScene.bird),
            "FJ": NativeCountryScene(
                layers: [NativeFijiScene.hills, NativeFijiScene.bure, NativeFijiScene.village], movingLayer: 0,
                traveller: NativeFijiScene.drua),
            "SB": NativeCountryScene(
                layers: [
                    NativeSolomonIslandsScene.island, NativeSolomonIslandsScene.houses,
                    NativeSolomonIslandsScene.lagoon,
                ], movingLayer: 0, traveller: NativeSolomonIslandsScene.dolphins),
            "VU": NativeCountryScene(
                layers: [NativeVanuatuScene.volcano, NativeVanuatuScene.plain, NativeVanuatuScene.banyan],
                movingLayer: 0, traveller: NativeVanuatuScene.plume),
            "NC": NativeCountryScene(
                layers: [NativeNewCaledoniaScene.pines, NativeNewCaledoniaScene.house, NativeNewCaledoniaScene.lawn],
                movingLayer: 2, traveller: NativeNewCaledoniaScene.kagu),
            "WS": NativeCountryScene(
                layers: [NativeSamoaScene.grove, NativeSamoaScene.fale, NativeSamoaScene.road], movingLayer: 2,
                traveller: NativeSamoaScene.bus),
            "TO": NativeCountryScene(
                layers: [NativeTongaScene.grove, NativeTongaScene.trilithon, NativeTongaScene.lawn], movingLayer: 0,
                traveller: NativeTongaScene.foxes),
            "AS": NativeCountryScene(
                layers: [
                    NativeAmericanSamoaScene.headland, NativeAmericanSamoaScene.stacks, NativeAmericanSamoaScene.shore,
                ], movingLayer: 1, traveller: NativeAmericanSamoaScene.tropicbird),
            "CK": NativeCountryScene(
                layers: [NativeCookIslandsScene.needle, NativeCookIslandsScene.church, NativeCookIslandsScene.shore],
                movingLayer: 1, traveller: NativeCookIslandsScene.vaka),
            "PF": NativeCountryScene(
                layers: [
                    NativeFrenchPolynesiaScene.mountain, NativeFrenchPolynesiaScene.lagoon,
                    NativeFrenchPolynesiaScene.motu,
                ], movingLayer: 1, traveller: NativeFrenchPolynesiaScene.canoe),
            "NU": NativeCountryScene(
                layers: [NativeNiueScene.horizon, NativeNiueScene.arch, NativeNiueScene.reef], movingLayer: 0,
                traveller: NativeNiueScene.whale),
            "WF": NativeCountryScene(
                layers: [
                    NativeWallisFutunaScene.upland, NativeWallisFutunaScene.crater, NativeWallisFutunaScene.forest,
                ], movingLayer: 2, traveller: NativeWallisFutunaScene.pigeons),
            "TK": NativeCountryScene(
                layers: [NativeTokelauScene.sky, NativeTokelauScene.atoll, NativeTokelauScene.village],
                movingLayer: 0, traveller: NativeTokelauScene.ship),
            "TV": NativeCountryScene(
                layers: [NativeTuvaluScene.palms, NativeTuvaluScene.church, NativeTuvaluScene.lagoon],
                movingLayer: 2, traveller: NativeTuvaluScene.fishes),
            "KI": NativeCountryScene(
                layers: [NativeKiribatiScene.palms, NativeKiribatiScene.maneaba, NativeKiribatiScene.beach],
                movingLayer: 0, traveller: NativeKiribatiScene.frigatebird),
            "MH": NativeCountryScene(
                layers: [
                    NativeMarshallIslandsScene.islets, NativeMarshallIslandsScene.house,
                    NativeMarshallIslandsScene.beach,
                ], movingLayer: 1, traveller: NativeMarshallIslandsScene.walap),
            "NR": NativeCountryScene(
                layers: [NativeNauruScene.coast, NativeNauruScene.cantilever, NativeNauruScene.wall], movingLayer: 2,
                traveller: NativeNauruScene.train),
            "FM": NativeCountryScene(
                layers: [NativeMicronesiaScene.hills, NativeMicronesiaScene.ruins, NativeMicronesiaScene.canal],
                movingLayer: 2, traveller: NativeMicronesiaScene.heron),
            "PW": NativeCountryScene(
                layers: [NativePalauScene.islands, NativePalauScene.rocks, NativePalauScene.reef], movingLayer: 0,
                traveller: NativePalauScene.turtle),
            "GU": NativeCountryScene(
                layers: [NativeGuamScene.bay, NativeGuamScene.fort, NativeGuamScene.road], movingLayer: 2,
                traveller: NativeGuamScene.carabao),
            "MP": NativeCountryScene(
                layers: [
                    NativeNorthernMarianasScene.shore, NativeNorthernMarianasScene.stones,
                    NativeNorthernMarianasScene.lawn,
                ], movingLayer: 0, traveller: NativeNorthernMarianasScene.crab),
        ]
    }
#endif
