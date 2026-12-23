#if os(iOS)
    extension NativeCountryScene {
        static let middleEast: [String: NativeCountryScene] = [
            "AE": NativeCountryScene(
                layers: [NativeEmiratesScene.quarter, NativeEmiratesScene.towers, NativeEmiratesScene.creek],
                movingLayer: 2, traveller: NativeEmiratesScene.abra),
            "AF": NativeCountryScene(
                layers: [NativeAfghanistanScene.valley, NativeAfghanistanScene.minaret, NativeAfghanistanScene.river],
                movingLayer: 1, traveller: NativeAfghanistanScene.kite),
            "BD": NativeCountryScene(
                layers: [NativeBangladeshScene.garden, NativeBangladeshScene.palace, NativeBangladeshScene.ghat],
                movingLayer: 2, traveller: NativeBangladeshScene.nouka),
            "BH": NativeCountryScene(
                layers: [NativeBahrainScene.desert, NativeBahrainScene.tree, NativeBahrainScene.mound],
                movingLayer: 2, traveller: NativeBahrainScene.gazelle),
            "BT": NativeCountryScene(
                layers: [NativeBhutanScene.cliff, NativeBhutanScene.monastery, NativeBhutanScene.forest],
                movingLayer: 1, traveller: NativeBhutanScene.crane),
            "DZ": NativeCountryScene(
                layers: [NativeAlgeriaScene.plateau, NativeAlgeriaScene.town, NativeAlgeriaScene.oasis],
                movingLayer: 2, traveller: NativeAlgeriaScene.fennec),
            "EG": NativeCountryScene(
                layers: [NativeEgyptScene.pyramids, NativeEgyptScene.sphinx, NativeEgyptScene.nile],
                movingLayer: 2, traveller: NativeEgyptScene.felucca),
            "EH": NativeCountryScene(
                layers: [NativeWesternSaharaScene.coast, NativeWesternSaharaScene.tent, NativeWesternSaharaScene.sand],
                movingLayer: 2, traveller: NativeWesternSaharaScene.flamingos),
            "IL": NativeCountryScene(
                layers: [NativeIsraelScene.sea, NativeIsraelScene.aqueduct, NativeIsraelScene.beach],
                movingLayer: 1, traveller: NativeIsraelScene.hoopoe),
            "IN": NativeCountryScene(
                layers: [NativeIndiaScene.gardens, NativeIndiaScene.tomb, NativeIndiaScene.river],
                movingLayer: 2, traveller: NativeIndiaScene.peacock),
            "IQ": NativeCountryScene(
                layers: [NativeIraqScene.walls, NativeIraqScene.spiral, NativeIraqScene.tigris],
                movingLayer: 2, traveller: NativeIraqScene.mashoof),
            "IR": NativeCountryScene(
                layers: [NativeIranScene.mountain, NativeIranScene.hall, NativeIranScene.terrace],
                movingLayer: 2, traveller: NativeIranScene.cheetah),
            "JO": NativeCountryScene(
                layers: [NativeJordanScene.cliff, NativeJordanScene.treasury, NativeJordanScene.sand],
                movingLayer: 2, traveller: NativeJordanScene.camel),
            "KW": NativeCountryScene(
                layers: [NativeKuwaitScene.coast, NativeKuwaitScene.boum, NativeKuwaitScene.sea],
                movingLayer: 1, traveller: NativeKuwaitScene.gulls),
            "LB": NativeCountryScene(
                layers: [NativeLebanonScene.mountain, NativeLebanonScene.rocks, NativeLebanonScene.sea],
                movingLayer: 2, traveller: NativeLebanonScene.boat),
            "LK": NativeCountryScene(
                layers: [NativeSriLankaScene.jungle, NativeSriLankaScene.rock, NativeSriLankaScene.trees],
                movingLayer: 2, traveller: NativeSriLankaScene.elephant),
            "LY": NativeCountryScene(
                layers: [NativeLibyaScene.coast, NativeLibyaScene.arch, NativeLibyaScene.ruins],
                movingLayer: 2, traveller: NativeLibyaScene.horse),
            "MA": NativeCountryScene(
                layers: [NativeMoroccoScene.atlas, NativeMoroccoScene.ksar, NativeMoroccoScene.river],
                movingLayer: 2, traveller: NativeMoroccoScene.donkey),
            "MV": NativeCountryScene(
                layers: [NativeMaldivesScene.island, NativeMaldivesScene.lagoon, NativeMaldivesScene.reef],
                movingLayer: 2, traveller: NativeMaldivesScene.manta),
            "NP": NativeCountryScene(
                layers: [NativeNepalScene.mountain, NativeNepalScene.stupa, NativeNepalScene.trail],
                movingLayer: 2, traveller: NativeNepalScene.yak),
            "OM": NativeCountryScene(
                layers: [NativeOmanScene.mountains, NativeOmanScene.fort, NativeOmanScene.harbour],
                movingLayer: 2, traveller: NativeOmanScene.dolphins),
            "PK": NativeCountryScene(
                layers: [NativePakistanScene.cones, NativePakistanScene.valley, NativePakistanScene.road],
                movingLayer: 2, traveller: NativePakistanScene.truck),
            "PS": NativeCountryScene(
                layers: [NativePalestineScene.hills, NativePalestineScene.village, NativePalestineScene.grove],
                movingLayer: 2, traveller: NativePalestineScene.sunbird),
            "QA": NativeCountryScene(
                layers: [NativeQatarScene.desert, NativeQatarScene.fort, NativeQatarScene.sand],
                movingLayer: 2, traveller: NativeQatarScene.oryx),
            "SA": NativeCountryScene(
                layers: [NativeSaudiArabiaScene.mesas, NativeSaudiArabiaScene.elephant, NativeSaudiArabiaScene.sand],
                movingLayer: 1, traveller: NativeSaudiArabiaScene.balloon),
            "SD": NativeCountryScene(
                layers: [NativeSudanScene.dunes, NativeSudanScene.pyramids, NativeSudanScene.sand],
                movingLayer: 2, traveller: NativeSudanScene.caravan),
            "SY": NativeCountryScene(
                layers: [NativeSyriaScene.town, NativeSyriaScene.aqueduct, NativeSyriaScene.river],
                movingLayer: 2, traveller: NativeSyriaScene.wheels),
            "TN": NativeCountryScene(
                layers: [NativeTunisiaScene.headland, NativeTunisiaScene.houses, NativeTunisiaScene.bay],
                movingLayer: 2, traveller: NativeTunisiaScene.boat),
            "YE": NativeCountryScene(
                layers: [NativeYemenScene.valley, NativeYemenScene.palace, NativeYemenScene.garden],
                movingLayer: 2, traveller: NativeYemenScene.goats),
        ]
    }
#endif
