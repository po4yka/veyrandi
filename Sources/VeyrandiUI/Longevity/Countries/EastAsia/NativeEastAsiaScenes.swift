#if os(iOS)
    extension NativeCountryScene {
        static let eastAsia: [String: NativeCountryScene] = [
            "BN": NativeCountryScene(
                layers: [NativeBruneiScene.forest, NativeBruneiScene.village, NativeBruneiScene.stilts],
                movingLayer: 2, traveller: NativeBruneiScene.taxi),
            "CN": NativeCountryScene(
                layers: [NativeChinaScene.ranges, NativeChinaScene.ridge, NativeChinaScene.pines],
                movingLayer: 0, traveller: NativeChinaScene.kite),
            "HK": NativeCountryScene(
                layers: [NativeHongKongScene.peak, NativeHongKongScene.houses, NativeHongKongScene.street],
                movingLayer: 2, traveller: NativeHongKongScene.tram),
            "ID": NativeCountryScene(
                layers: [NativeIndonesiaScene.volcano, NativeIndonesiaScene.temple, NativeIndonesiaScene.garden],
                movingLayer: 2, traveller: NativeIndonesiaScene.train),
            "JP": NativeCountryScene(
                layers: [NativeJapanScene.mountain, NativeJapanScene.pagoda, NativeJapanScene.blossom],
                movingLayer: 2, traveller: NativeJapanScene.express),
            "KH": NativeCountryScene(
                layers: [NativeCambodiaScene.palms, NativeCambodiaScene.temple, NativeCambodiaScene.moat],
                movingLayer: 2, traveller: NativeCambodiaScene.cart),
            "KP": NativeCountryScene(
                layers: [NativeNorthKoreaScene.peaks, NativeNorthKoreaScene.cliffs, NativeNorthKoreaScene.pavilion],
                movingLayer: 1, traveller: NativeNorthKoreaScene.cranes),
            "KR": NativeCountryScene(
                layers: [NativeSouthKoreaScene.mountains, NativeSouthKoreaScene.palace, NativeSouthKoreaScene.court],
                movingLayer: 1, traveller: NativeSouthKoreaScene.magpie),
            "LA": NativeCountryScene(
                layers: [NativeLaosScene.hills, NativeLaosScene.stupa, NativeLaosScene.garden],
                movingLayer: 2, traveller: NativeLaosScene.elephant),
            "MM": NativeCountryScene(
                layers: [NativeMyanmarScene.plain, NativeMyanmarScene.temple, NativeMyanmarScene.trees],
                movingLayer: 1, traveller: NativeMyanmarScene.balloons),
            "MN": NativeCountryScene(
                layers: [NativeMongoliaScene.rock, NativeMongoliaScene.steppe, NativeMongoliaScene.camp],
                movingLayer: 2, traveller: NativeMongoliaScene.camel),
            "MO": NativeCountryScene(
                layers: [NativeMacaoScene.hill, NativeMacaoScene.facade, NativeMacaoScene.harbor],
                movingLayer: 2, traveller: NativeMacaoScene.sampan),
            "MY": NativeCountryScene(
                layers: [NativeMalaysiaScene.park, NativeMalaysiaScene.palace, NativeMalaysiaScene.clock],
                movingLayer: 2, traveller: NativeMalaysiaScene.kite),
            "PH": NativeCountryScene(
                layers: [NativePhilippinesScene.peaks, NativePhilippinesScene.terraces, NativePhilippinesScene.huts],
                movingLayer: 2, traveller: NativePhilippinesScene.jeepney),
            "SG": NativeCountryScene(
                layers: [NativeSingaporeScene.garden, NativeSingaporeScene.houses, NativeSingaporeScene.quay],
                movingLayer: 2, traveller: NativeSingaporeScene.bumboat),
            "TH": NativeCountryScene(
                layers: [NativeThailandScene.skyline, NativeThailandScene.temple, NativeThailandScene.river],
                movingLayer: 2, traveller: NativeThailandScene.longtail),
            "TL": NativeCountryScene(
                layers: [NativeTimorScene.mountains, NativeTimorScene.houses, NativeTimorScene.beach],
                movingLayer: 2, traveller: NativeTimorScene.crocodile),
            "TW": NativeCountryScene(
                layers: [NativeTaiwanScene.coast, NativeTaiwanScene.hillside, NativeTaiwanScene.teahouses],
                movingLayer: 1, traveller: NativeTaiwanScene.lantern),
            "VN": NativeCountryScene(
                layers: [NativeVietnamScene.islands, NativeVietnamScene.karsts, NativeVietnamScene.bay],
                movingLayer: 2, traveller: NativeVietnamScene.junk),
        ]
    }
#endif
