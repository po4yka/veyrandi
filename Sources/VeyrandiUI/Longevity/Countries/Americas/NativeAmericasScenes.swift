#if os(iOS)
    extension NativeCountryScene {
        static let americas: [String: NativeCountryScene] = [
            "AR": NativeCountryScene(
                layers: [NativeArgentinaScene.massif, NativeArgentinaScene.glacier, NativeArgentinaScene.lake],
                movingLayer: 0, traveller: NativeArgentinaScene.condor),
            "BO": NativeCountryScene(
                layers: [NativeBoliviaScene.cordillera, NativeBoliviaScene.island, NativeBoliviaScene.lake],
                movingLayer: 2, traveller: NativeBoliviaScene.reedBoat),
            "BR": NativeCountryScene(
                layers: [NativeBrazilScene.bay, NativeBrazilScene.sugarloaf, NativeBrazilScene.promenade],
                movingLayer: 1, traveller: NativeBrazilScene.cableCar),
            "BZ": NativeCountryScene(
                layers: [NativeBelizeScene.sea, NativeBelizeScene.hole, NativeBelizeScene.caye],
                movingLayer: 2, traveller: NativeBelizeScene.sloop),
            "CA": NativeCountryScene(
                layers: [NativeCanadaScene.chateau, NativeCanadaScene.cape, NativeCanadaScene.lowerTown],
                movingLayer: 1, traveller: NativeCanadaScene.geese),
            "CL": NativeCountryScene(
                layers: [NativeChileScene.andes, NativeChileScene.houses, NativeChileScene.harbor],
                movingLayer: 2, traveller: NativeChileScene.funicular),
            "CO": NativeCountryScene(
                layers: [NativeColombiaScene.ridges, NativeColombiaScene.palms, NativeColombiaScene.farm],
                movingLayer: 2, traveller: NativeColombiaScene.jeep),
            "CR": NativeCountryScene(
                layers: [NativeCostaRicaScene.volcano, NativeCostaRicaScene.forest, NativeCostaRicaScene.leaves],
                movingLayer: 1, traveller: NativeCostaRicaScene.morpho),
            "EC": NativeCountryScene(
                layers: [NativeEcuadorScene.ocean, NativeEcuadorScene.pinnacle, NativeEcuadorScene.lava],
                movingLayer: 2, traveller: NativeEcuadorScene.tortoise),
            "FK": NativeCountryScene(
                layers: [NativeFalklandsScene.hills, NativeFalklandsScene.settlement, NativeFalklandsScene.shore],
                movingLayer: 2, traveller: NativeFalklandsScene.penguins),
            "GF": NativeCountryScene(
                layers: [NativeGuianaScene.forest, NativeGuianaScene.kapok, NativeGuianaScene.river],
                movingLayer: 2, traveller: NativeGuianaScene.pirogue),
            "GT": NativeCountryScene(
                layers: [NativeGuatemalaScene.volcano, NativeGuatemalaScene.arch, NativeGuatemalaScene.street],
                movingLayer: 2, traveller: NativeGuatemalaScene.bus),
            "GY": NativeCountryScene(
                layers: [NativeGuyanaScene.trees, NativeGuyanaScene.market, NativeGuyanaScene.wharf],
                movingLayer: 2, traveller: NativeGuyanaScene.riverTaxi),
            "HN": NativeCountryScene(
                layers: [NativeHondurasScene.hills, NativeHondurasScene.acropolis, NativeHondurasScene.court],
                movingLayer: 1, traveller: NativeHondurasScene.macaws),
            "MX": NativeCountryScene(
                layers: [NativeMexicoScene.hill, NativeMexicoScene.pyramid, NativeMexicoScene.garden],
                movingLayer: 1, traveller: NativeMexicoScene.balloon),
            "NI": NativeCountryScene(
                layers: [NativeNicaraguaScene.ometepe, NativeNicaraguaScene.village, NativeNicaraguaScene.lake],
                movingLayer: 2, traveller: NativeNicaraguaScene.ferry),
            "PA": NativeCountryScene(
                layers: [NativePanamaScene.hills, NativePanamaScene.lock, NativePanamaScene.gates],
                movingLayer: 2, traveller: NativePanamaScene.ship),
            "PE": NativeCountryScene(
                layers: [NativePeruScene.peaks, NativePeruScene.citadel, NativePeruScene.terraces],
                movingLayer: 2, traveller: NativePeruScene.llama),
            "PM": NativeCountryScene(
                layers: [NativeSaintPierreScene.hills, NativeSaintPierreScene.town, NativeSaintPierreScene.port],
                movingLayer: 2, traveller: NativeSaintPierreScene.dory),
            "PY": NativeCountryScene(
                layers: [NativeParaguayScene.plain, NativeParaguayScene.mission, NativeParaguayScene.lapacho],
                movingLayer: 2, traveller: NativeParaguayScene.oxCart),
            "SR": NativeCountryScene(
                layers: [NativeSurinameScene.cathedral, NativeSurinameScene.houses, NativeSurinameScene.green],
                movingLayer: 1, traveller: NativeSurinameScene.ibises),
            "SV": NativeCountryScene(
                layers: [NativeSalvadorScene.coast, NativeSalvadorScene.stack, NativeSalvadorScene.surf],
                movingLayer: 1, traveller: NativeSalvadorScene.pelicans),
            "UY": NativeCountryScene(
                layers: [NativeUruguayScene.city, NativeUruguayScene.palace, NativeUruguayScene.plaza],
                movingLayer: 2, traveller: NativeUruguayScene.cachila),
            "VE": NativeCountryScene(
                layers: [NativeVenezuelaScene.tepui, NativeVenezuelaScene.falls, NativeVenezuelaScene.river],
                movingLayer: 1, traveller: NativeVenezuelaScene.plane),
        ]
    }
#endif
