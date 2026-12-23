#if os(iOS)
    extension NativeCountryScene {
        static let westernEurope: [String: NativeCountryScene] = [
            "GB": NativeCountryScene(
                layers: [
                    NativeUnitedKingdomScene.palace, NativeUnitedKingdomScene.tower, NativeUnitedKingdomScene.bridge,
                ],
                movingLayer: 2, traveller: NativeUnitedKingdomScene.bus),
            "IE": NativeCountryScene(
                layers: [NativeIrelandScene.headlands, NativeIrelandScene.cliff, NativeIrelandScene.sea],
                movingLayer: 2, traveller: NativeIrelandScene.hooker),
            "IM": NativeCountryScene(
                layers: [NativeIsleOfManScene.hills, NativeIsleOfManScene.wheel, NativeIsleOfManScene.glen],
                movingLayer: 2, traveller: NativeIsleOfManScene.train),
            "GG": NativeCountryScene(
                layers: [NativeGuernseyScene.sea, NativeGuernseyScene.fort, NativeGuernseyScene.meadow],
                movingLayer: 2, traveller: NativeGuernseyScene.cow),
            "JE": NativeCountryScene(
                layers: [NativeJerseyScene.sunset, NativeJerseyScene.lighthouse, NativeJerseyScene.causeway],
                movingLayer: 2, traveller: NativeJerseyScene.yacht),
            "GI": NativeCountryScene(
                layers: [NativeGibraltarScene.rock, NativeGibraltarScene.town, NativeGibraltarScene.strait],
                movingLayer: 2, traveller: NativeGibraltarScene.dolphins),
            "NO": NativeCountryScene(
                layers: [NativeNorwayScene.fjord, NativeNorwayScene.church, NativeNorwayScene.shore],
                movingLayer: 2, traveller: NativeNorwayScene.longship),
            "SE": NativeCountryScene(
                layers: [NativeSwedenScene.gate, NativeSwedenScene.cottage, NativeSwedenScene.meadow],
                movingLayer: 2, traveller: NativeSwedenScene.moose),
            "FI": NativeCountryScene(
                layers: [NativeFinlandScene.square, NativeFinlandScene.cathedral, NativeFinlandScene.street],
                movingLayer: 2, traveller: NativeFinlandScene.tram),
            "IS": NativeCountryScene(
                layers: [NativeIcelandScene.mountain, NativeIcelandScene.falls, NativeIcelandScene.moss],
                movingLayer: 2, traveller: NativeIcelandScene.horse),
            "FO": NativeCountryScene(
                layers: [NativeFaroeScene.stacks, NativeFaroeScene.village, NativeFaroeScene.grass],
                movingLayer: 1, traveller: NativeFaroeScene.puffin),
            "GL": NativeCountryScene(
                layers: [NativeGreenlandScene.mountain, NativeGreenlandScene.icebergs, NativeGreenlandScene.village],
                movingLayer: 2, traveller: NativeGreenlandScene.whale),
            "DK": NativeCountryScene(
                layers: [NativeDenmarkScene.spire, NativeDenmarkScene.harbour, NativeDenmarkScene.quay],
                movingLayer: 2, traveller: NativeDenmarkScene.ketch),
            "BE": NativeCountryScene(
                layers: [NativeBelgiumScene.belfry, NativeBelgiumScene.houses, NativeBelgiumScene.canal],
                movingLayer: 2, traveller: NativeBelgiumScene.swan),
            "NL": NativeCountryScene(
                layers: [NativeNetherlandsScene.polder, NativeNetherlandsScene.mill, NativeNetherlandsScene.tulips],
                movingLayer: 1, traveller: NativeNetherlandsScene.sails),
            "CH": NativeCountryScene(
                layers: [NativeSwitzerlandScene.matterhorn, NativeSwitzerlandScene.alp, NativeSwitzerlandScene.track],
                movingLayer: 2, traveller: NativeSwitzerlandScene.train),
            "AT": NativeCountryScene(
                layers: [NativeAustriaScene.church, NativeAustriaScene.wheel, NativeAustriaScene.park],
                movingLayer: 1, traveller: NativeAustriaScene.cabins),
            "LI": NativeCountryScene(
                layers: [
                    NativeLiechtensteinScene.peaks, NativeLiechtensteinScene.castle, NativeLiechtensteinScene.vineyard,
                ],
                movingLayer: 2, traveller: NativeLiechtensteinScene.bus),
            "FR": NativeCountryScene(
                layers: [NativeFranceScene.roofs, NativeFranceScene.tower, NativeFranceScene.bridge],
                movingLayer: 2, traveller: NativeFranceScene.balloon),
            "LU": NativeCountryScene(
                layers: [NativeLuxembourgScene.town, NativeLuxembourgScene.bridge, NativeLuxembourgScene.valley],
                movingLayer: 1, traveller: NativeLuxembourgScene.tram),
            "MC": NativeCountryScene(
                layers: [NativeMonacoScene.massif, NativeMonacoScene.museum, NativeMonacoScene.road],
                movingLayer: 2, traveller: NativeMonacoScene.car),
            "ES": NativeCountryScene(
                layers: [NativeSpainScene.sierra, NativeSpainScene.aqueduct, NativeSpainScene.plaza],
                movingLayer: 1, traveller: NativeSpainScene.storks),
            "PT": NativeCountryScene(
                layers: [NativePortugalScene.hills, NativePortugalScene.tower, NativePortugalScene.street],
                movingLayer: 2, traveller: NativePortugalScene.tram),
            "AD": NativeCountryScene(
                layers: [NativeAndorraScene.pyrenees, NativeAndorraScene.church, NativeAndorraScene.meadow],
                movingLayer: 1, traveller: NativeAndorraScene.vulture),
            "IT": NativeCountryScene(
                layers: [NativeItalyScene.lagoon, NativeItalyScene.square, NativeItalyScene.quay],
                movingLayer: 2, traveller: NativeItalyScene.gondola),
            "SM": NativeCountryScene(
                layers: [NativeSanMarinoScene.hills, NativeSanMarinoScene.titano, NativeSanMarinoScene.village],
                movingLayer: 1, traveller: NativeSanMarinoScene.cable),
            "VA": NativeCountryScene(
                layers: [NativeVaticanScene.dome, NativeVaticanScene.basilica, NativeVaticanScene.piazza],
                movingLayer: 1, traveller: NativeVaticanScene.doves),
            "MT": NativeCountryScene(
                layers: [NativeMaltaScene.church, NativeMaltaScene.bastion, NativeMaltaScene.harbour],
                movingLayer: 2, traveller: NativeMaltaScene.luzzu),
        ]
    }
#endif
