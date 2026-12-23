#if os(iOS)
    extension NativeCountryScene {
        static let caribbean: [String: NativeCountryScene] = [
            "AG": NativeCountryScene(
                layers: [NativeAntiguaScene.hills, NativeAntiguaScene.dockyard, NativeAntiguaScene.quay],
                movingLayer: 2, traveller: NativeAntiguaScene.frigatebird),
            "AI": NativeCountryScene(
                layers: [NativeAnguillaScene.house, NativeAnguillaScene.cliff, NativeAnguillaScene.bay],
                movingLayer: 2, traveller: NativeAnguillaScene.sloop),
            "AW": NativeCountryScene(
                layers: [NativeArubaScene.hill, NativeArubaScene.lighthouse, NativeArubaScene.tree],
                movingLayer: 2, traveller: NativeArubaScene.troupial),
            "BB": NativeCountryScene(
                layers: [NativeBarbadosScene.coast, NativeBarbadosScene.cottage, NativeBarbadosScene.surf],
                movingLayer: 2, traveller: NativeBarbadosScene.flyingFish),
            "BL": NativeCountryScene(
                layers: [
                    NativeSaintBarthelemyScene.hills, NativeSaintBarthelemyScene.harbour,
                    NativeSaintBarthelemyScene.belfry,
                ],
                movingLayer: 1, traveller: NativeSaintBarthelemyScene.plane),
            "BM": NativeCountryScene(
                layers: [NativeBermudaScene.lighthouse, NativeBermudaScene.cottages, NativeBermudaScene.garden],
                movingLayer: 2, traveller: NativeBermudaScene.longtail),
            "BQ": NativeCountryScene(
                layers: [NativeBonaireScene.salt, NativeBonaireScene.shore, NativeBonaireScene.pans],
                movingLayer: 2, traveller: NativeBonaireScene.flamingos),
            "BS": NativeCountryScene(
                layers: [NativeBahamasScene.lighthouse, NativeBahamasScene.cottages, NativeBahamasScene.harbour],
                movingLayer: 2, traveller: NativeBahamasScene.pig),
            "CU": NativeCountryScene(
                layers: [NativeCubaScene.castle, NativeCubaScene.sea, NativeCubaScene.promenade],
                movingLayer: 2, traveller: NativeCubaScene.convertible),
            "CW": NativeCountryScene(
                layers: [NativeCuracaoScene.houses, NativeCuracaoScene.quay, NativeCuracaoScene.bridge],
                movingLayer: 2, traveller: NativeCuracaoScene.ferry),
            "DM": NativeCountryScene(
                layers: [NativeDominicaScene.gorge, NativeDominicaScene.falls, NativeDominicaScene.forest],
                movingLayer: 2, traveller: NativeDominicaScene.parrot),
            "DO": NativeCountryScene(
                layers: [
                    NativeDominicanRepublicScene.palms, NativeDominicanRepublicScene.palace,
                    NativeDominicanRepublicScene.plaza,
                ],
                movingLayer: 2, traveller: NativeDominicanRepublicScene.carriage),
            "GD": NativeCountryScene(
                layers: [NativeGrenadaScene.hill, NativeGrenadaScene.town, NativeGrenadaScene.harbour],
                movingLayer: 2, traveller: NativeGrenadaScene.schooner),
            "GP": NativeCountryScene(
                layers: [NativeGuadeloupeScene.volcano, NativeGuadeloupeScene.mill, NativeGuadeloupeScene.field],
                movingLayer: 2, traveller: NativeGuadeloupeScene.cart),
            "HT": NativeCountryScene(
                layers: [NativeHaitiScene.citadel, NativeHaitiScene.forest, NativeHaitiScene.road],
                movingLayer: 2, traveller: NativeHaitiScene.tapTap),
            "JM": NativeCountryScene(
                layers: [NativeJamaicaScene.mountains, NativeJamaicaScene.house, NativeJamaicaScene.garden],
                movingLayer: 2, traveller: NativeJamaicaScene.doctorBird),
            "KN": NativeCountryScene(
                layers: [NativeSaintKittsScene.peak, NativeSaintKittsScene.fortress, NativeSaintKittsScene.railway],
                movingLayer: 2, traveller: NativeSaintKittsScene.train),
            "KY": NativeCountryScene(
                layers: [NativeCaymanScene.trees, NativeCaymanScene.house, NativeCaymanScene.reef],
                movingLayer: 2, traveller: NativeCaymanScene.stingray),
            "LC": NativeCountryScene(
                layers: [NativeSaintLuciaScene.pitons, NativeSaintLuciaScene.town, NativeSaintLuciaScene.shore],
                movingLayer: 2, traveller: NativeSaintLuciaScene.yacht),
            "MF": NativeCountryScene(
                layers: [NativeSaintMartinScene.fort, NativeSaintMartinScene.houses, NativeSaintMartinScene.quay],
                movingLayer: 2, traveller: NativeSaintMartinScene.ferry),
            "MQ": NativeCountryScene(
                layers: [NativeMartiniqueScene.coast, NativeMartiniqueScene.rock, NativeMartiniqueScene.sea],
                movingLayer: 2, traveller: NativeMartiniqueScene.yole),
            "MS": NativeCountryScene(
                layers: [NativeMontserratScene.volcano, NativeMontserratScene.valley, NativeMontserratScene.cottages],
                movingLayer: 0, traveller: NativeMontserratScene.steam),
            "PR": NativeCountryScene(
                layers: [NativePuertoRicoScene.walls, NativePuertoRicoScene.bastion, NativePuertoRicoScene.shore],
                movingLayer: 2, traveller: NativePuertoRicoScene.kite),
            "SX": NativeCountryScene(
                layers: [
                    NativeSintMaartenScene.hills, NativeSintMaartenScene.courthouse, NativeSintMaartenScene.street,
                ],
                movingLayer: 2, traveller: NativeSintMaartenScene.pelican),
            "TC": NativeCountryScene(
                layers: [NativeTurksCaicosScene.lighthouse, NativeTurksCaicosScene.salt, NativeTurksCaicosScene.shore],
                movingLayer: 1, traveller: NativeTurksCaicosScene.whale),
            "TT": NativeCountryScene(
                layers: [NativeTrinidadScene.range, NativeTrinidadScene.mangrove, NativeTrinidadScene.swamp],
                movingLayer: 2, traveller: NativeTrinidadScene.ibises),
            "VC": NativeCountryScene(
                layers: [
                    NativeSaintVincentScene.volcano, NativeSaintVincentScene.arcades, NativeSaintVincentScene.harbour,
                ],
                movingLayer: 2, traveller: NativeSaintVincentScene.whaleboat),
            "VG": NativeCountryScene(
                layers: [NativeVirginGordaScene.bay, NativeVirginGordaScene.boulders, NativeVirginGordaScene.shore],
                movingLayer: 1, traveller: NativeVirginGordaScene.catamaran),
            "VI": NativeCountryScene(
                layers: [
                    NativeVirginIslandsScene.islands, NativeVirginIslandsScene.mill, NativeVirginIslandsScene.bay,
                ],
                movingLayer: 2, traveller: NativeVirginIslandsScene.seaplane),
        ]
    }
#endif
