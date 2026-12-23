#if os(iOS)
    extension NativeCountryScene {
        static let easternEurope: [String: NativeCountryScene] = [
            "AL": NativeCountryScene(
                layers: [NativeAlbaniaScene.hill, NativeAlbaniaScene.houses, NativeAlbaniaScene.bridge], movingLayer: 2,
                traveller: NativeAlbaniaScene.van),
            "AM": NativeCountryScene(
                layers: [NativeArmeniaScene.ararat, NativeArmeniaScene.monastery, NativeArmeniaScene.vineyard],
                movingLayer: 0, traveller: NativeArmeniaScene.cranes),
            "AZ": NativeCountryScene(
                layers: [NativeAzerbaijanScene.city, NativeAzerbaijanScene.tower, NativeAzerbaijanScene.bay],
                movingLayer: 2, traveller: NativeAzerbaijanScene.ferry),
            "BA": NativeCountryScene(
                layers: [NativeBosniaScene.hills, NativeBosniaScene.bridge, NativeBosniaScene.banks], movingLayer: 2,
                traveller: NativeBosniaScene.boat),
            "BG": NativeCountryScene(
                layers: [NativeBulgariaScene.mountains, NativeBulgariaScene.cloister, NativeBulgariaScene.church],
                movingLayer: 0, traveller: NativeBulgariaScene.swallows),
            "BY": NativeCountryScene(
                layers: [NativeBelarusScene.park, NativeBelarusScene.castle, NativeBelarusScene.pond], movingLayer: 0,
                traveller: NativeBelarusScene.stork),
            "CY": NativeCountryScene(
                layers: [NativeCyprusScene.headland, NativeCyprusScene.rock, NativeCyprusScene.beach], movingLayer: 0,
                traveller: NativeCyprusScene.flamingos),
            "CZ": NativeCountryScene(
                layers: [NativeCzechiaScene.castle, NativeCzechiaScene.town, NativeCzechiaScene.bridge], movingLayer: 2,
                traveller: NativeCzechiaScene.swans),
            "EE": NativeCountryScene(
                layers: [NativeEstoniaScene.church, NativeEstoniaScene.walls, NativeEstoniaScene.harbor],
                movingLayer: 2, traveller: NativeEstoniaScene.cog),
            "GR": NativeCountryScene(
                layers: [NativeGreeceScene.hills, NativeGreeceScene.temple, NativeGreeceScene.plaka], movingLayer: 0,
                traveller: NativeGreeceScene.owl),
            "HR": NativeCountryScene(
                layers: [NativeCroatiaScene.mountain, NativeCroatiaScene.town, NativeCroatiaScene.walls],
                movingLayer: 2, traveller: NativeCroatiaScene.sail),
            "HU": NativeCountryScene(
                layers: [NativeHungaryScene.city, NativeHungaryScene.parliament, NativeHungaryScene.quay],
                movingLayer: 2, traveller: NativeHungaryScene.tram),
            "KG": NativeCountryScene(
                layers: [NativeKyrgyzstanScene.range, NativeKyrgyzstanScene.pasture, NativeKyrgyzstanScene.yurts],
                movingLayer: 2, traveller: NativeKyrgyzstanScene.horses),
            "KZ": NativeCountryScene(
                layers: [NativeKazakhstanScene.range, NativeKazakhstanScene.canyon, NativeKazakhstanScene.river],
                movingLayer: 0, traveller: NativeKazakhstanScene.eagle),
            "LT": NativeCountryScene(
                layers: [NativeLithuaniaScene.donjon, NativeLithuaniaScene.castle, NativeLithuaniaScene.lake],
                movingLayer: 2, traveller: NativeLithuaniaScene.yacht),
            "LV": NativeCountryScene(
                layers: [NativeLatviaScene.steeple, NativeLatviaScene.guild, NativeLatviaScene.square], movingLayer: 2,
                traveller: NativeLatviaScene.tram),
            "MD": NativeCountryScene(
                layers: [NativeMoldovaScene.valley, NativeMoldovaScene.ridge, NativeMoldovaScene.vineyard],
                movingLayer: 2, traveller: NativeMoldovaScene.cart),
            "ME": NativeCountryScene(
                layers: [NativeMontenegroScene.range, NativeMontenegroScene.bridge, NativeMontenegroScene.canyon],
                movingLayer: 1, traveller: NativeMontenegroScene.car),
            "MK": NativeCountryScene(
                layers: [NativeMacedoniaScene.shore, NativeMacedoniaScene.church, NativeMacedoniaScene.lake],
                movingLayer: 0, traveller: NativeMacedoniaScene.pelican),
            "PL": NativeCountryScene(
                layers: [NativePolandScene.skyline, NativePolandScene.houses, NativePolandScene.crane], movingLayer: 2,
                traveller: NativePolandScene.cargo),
            "RO": NativeCountryScene(
                layers: [NativeRomaniaScene.mountains, NativeRomaniaScene.castle, NativeRomaniaScene.forest],
                movingLayer: 2, traveller: NativeRomaniaScene.steam),
            "RS": NativeCountryScene(
                layers: [NativeSerbiaScene.gorge, NativeSerbiaScene.fortress, NativeSerbiaScene.river], movingLayer: 2,
                traveller: NativeSerbiaScene.barge),
            "SI": NativeCountryScene(
                layers: [NativeSloveniaScene.alps, NativeSloveniaScene.castle, NativeSloveniaScene.island],
                movingLayer: 2, traveller: NativeSloveniaScene.pletna),
            "SK": NativeCountryScene(
                layers: [NativeSlovakiaScene.tatras, NativeSlovakiaScene.village, NativeSlovakiaScene.track],
                movingLayer: 2, traveller: NativeSlovakiaScene.train),
            "TJ": NativeCountryScene(
                layers: [NativeTajikistanScene.pamir, NativeTajikistanScene.gate, NativeTajikistanScene.road],
                movingLayer: 2, traveller: NativeTajikistanScene.truck),
            "TM": NativeCountryScene(
                layers: [
                    NativeTurkmenistanScene.desert, NativeTurkmenistanScene.minaret, NativeTurkmenistanScene.dunes,
                ], movingLayer: 2, traveller: NativeTurkmenistanScene.camels),
            "TR": NativeCountryScene(
                layers: [NativeTurkeyScene.castle, NativeTurkeyScene.chimneys, NativeTurkeyScene.valley],
                movingLayer: 0, traveller: NativeTurkeyScene.balloons),
            "UA": NativeCountryScene(
                layers: [NativeUkraineScene.bank, NativeUkraineScene.church, NativeUkraineScene.hill], movingLayer: 2,
                traveller: NativeUkraineScene.funicular),
            "UZ": NativeCountryScene(
                layers: [NativeUzbekistanScene.domes, NativeUzbekistanScene.madrasah, NativeUzbekistanScene.terrace],
                movingLayer: 2, traveller: NativeUzbekistanScene.arba),
            "XK": NativeCountryScene(
                layers: [NativeKosovoScene.range, NativeKosovoScene.meadow, NativeKosovoScene.yard], movingLayer: 2,
                traveller: NativeKosovoScene.sheep),
        ]
    }
#endif
