#if os(iOS)
    extension NativeCountryScene {
        static let westernAfrica: [String: NativeCountryScene] = [
            "AO": NativeCountryScene(
                layers: [NativeAngolaScene.falls, NativeAngolaScene.pool, NativeAngolaScene.bank], movingLayer: 2,
                traveller: NativeAngolaScene.sable),
            "BF": NativeCountryScene(
                layers: [NativeBurkinaFasoScene.baobab, NativeBurkinaFasoScene.houses, NativeBurkinaFasoScene.yard],
                movingLayer: 2, traveller: NativeBurkinaFasoScene.cart),
            "BJ": NativeCountryScene(
                layers: [NativeBeninScene.lake, NativeBeninScene.village, NativeBeninScene.shallows], movingLayer: 2,
                traveller: NativeBeninScene.pirogue),
            "CD": NativeCountryScene(
                layers: [
                    NativeCongoKinshasaScene.volcano, NativeCongoKinshasaScene.forest, NativeCongoKinshasaScene.bananas,
                ], movingLayer: 2, traveller: NativeCongoKinshasaScene.okapi),
            "CF": NativeCountryScene(
                layers: [
                    NativeCentralAfricanRepublicScene.forest, NativeCentralAfricanRepublicScene.clearing,
                    NativeCentralAfricanRepublicScene.sedge,
                ], movingLayer: 2, traveller: NativeCentralAfricanRepublicScene.elephant),
            "CG": NativeCountryScene(
                layers: [
                    NativeCongoBrazzavilleScene.plateau, NativeCongoBrazzavilleScene.cliffs,
                    NativeCongoBrazzavilleScene.jungle,
                ], movingLayer: 1, traveller: NativeCongoBrazzavilleScene.parrots),
            "CI": NativeCountryScene(
                layers: [NativeIvoryCoastScene.tooth, NativeIvoryCoastScene.bridge, NativeIvoryCoastScene.trees],
                movingLayer: 1,
                traveller: NativeIvoryCoastScene.monkey),
            "CM": NativeCountryScene(
                layers: [NativeCameroonScene.peaks, NativeCameroonScene.village, NativeCameroonScene.field],
                movingLayer: 2,
                traveller: NativeCameroonScene.zebu),
            "CV": NativeCountryScene(
                layers: [NativeCapeVerdeScene.volcano, NativeCapeVerdeScene.town, NativeCapeVerdeScene.sea],
                movingLayer: 2,
                traveller: NativeCapeVerdeScene.turtle),
            "GA": NativeCountryScene(
                layers: [NativeGabonScene.hills, NativeGabonScene.river, NativeGabonScene.railway], movingLayer: 2,
                traveller: NativeGabonScene.train),
            "GH": NativeCountryScene(
                layers: [NativeGhanaScene.town, NativeGhanaScene.lighthouse, NativeGhanaScene.beach], movingLayer: 2,
                traveller: NativeGhanaScene.canoe),
            "GM": NativeCountryScene(
                layers: [NativeGambiaScene.savanna, NativeGambiaScene.circle, NativeGambiaScene.front], movingLayer: 1,
                traveller: NativeGambiaScene.beeEaters),
            "GN": NativeCountryScene(
                layers: [NativeGuineaScene.plateau, NativeGuineaScene.valley, NativeGuineaScene.houses], movingLayer: 2,
                traveller: NativeGuineaScene.taxi),
            "GQ": NativeCountryScene(
                layers: [
                    NativeEquatorialGuineaScene.peak, NativeEquatorialGuineaScene.cathedral,
                    NativeEquatorialGuineaScene.harbour,
                ], movingLayer: 2,
                traveller: NativeEquatorialGuineaScene.boat),
            "GW": NativeCountryScene(
                layers: [
                    NativeGuineaBissauScene.island, NativeGuineaBissauScene.hut, NativeGuineaBissauScene.mangroves,
                ], movingLayer: 2,
                traveller: NativeGuineaBissauScene.dolphin),
            "LR": NativeCountryScene(
                layers: [NativeLiberiaScene.cape, NativeLiberiaScene.house, NativeLiberiaScene.garden], movingLayer: 2,
                traveller: NativeLiberiaScene.hippo),
            "ML": NativeCountryScene(
                layers: [NativeMaliScene.town, NativeMaliScene.mosque, NativeMaliScene.river], movingLayer: 2,
                traveller: NativeMaliScene.pinasse),
            "MR": NativeCountryScene(
                layers: [NativeMauritaniaScene.monolith, NativeMauritaniaScene.dunes, NativeMauritaniaScene.track],
                movingLayer: 2,
                traveller: NativeMauritaniaScene.oreTrain),
            "NE": NativeCountryScene(
                layers: [NativeNigerScene.mountains, NativeNigerScene.mosque, NativeNigerScene.square], movingLayer: 2,
                traveller: NativeNigerScene.caravan),
            "NG": NativeCountryScene(
                layers: [NativeNigeriaScene.rock, NativeNigeriaScene.bush, NativeNigeriaScene.road], movingLayer: 2,
                traveller: NativeNigeriaScene.danfo),
            "SH": NativeCountryScene(
                layers: [NativeSaintHelenaScene.ladder, NativeSaintHelenaScene.town, NativeSaintHelenaScene.lawn],
                movingLayer: 2,
                traveller: NativeSaintHelenaScene.tortoise),
            "SL": NativeCountryScene(
                layers: [
                    NativeSierraLeoneScene.hills, NativeSierraLeoneScene.cottonTree, NativeSierraLeoneScene.houses,
                ], movingLayer: 2,
                traveller: NativeSierraLeoneScene.keke),
            "SN": NativeCountryScene(
                layers: [NativeSenegalScene.town, NativeSenegalScene.bridge, NativeSenegalScene.quay], movingLayer: 1,
                traveller: NativeSenegalScene.pelicans),
            "ST": NativeCountryScene(
                layers: [NativeSaoTomeScene.needle, NativeSaoTomeScene.rainforest, NativeSaoTomeScene.shore],
                movingLayer: 2,
                traveller: NativeSaoTomeScene.canoe),
            "TD": NativeCountryScene(
                layers: [NativeChadScene.desert, NativeChadScene.arch, NativeChadScene.sand], movingLayer: 2,
                traveller: NativeChadScene.oryx),
            "TG": NativeCountryScene(
                layers: [NativeTogoScene.hills, NativeTogoScene.tower, NativeTogoScene.yard], movingLayer: 2,
                traveller: NativeTogoScene.guineaFowl),
        ]
    }
#endif
