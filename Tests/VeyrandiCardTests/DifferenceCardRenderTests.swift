#if os(macOS)
    import CoreGraphics
    import Testing
    import Vision

    @MainActor
    struct DifferenceCardRenderTests {
        @Test(arguments: DifferenceRenderFixture.names)
        func actualCardPixelsRetainReadableValuesAndStateWithoutHiddenDisclosure(name: String) throws {
            let fixture = try DifferenceRenderFixture.make(name)
            let result = try DifferenceRenderSupport.render(fixture, name: name)
            #expect(result.image.width == 367 * 3)
            for expected in fixture.expected {
                #expect(
                    result.contains(expected),
                    "Missing rendered phrase \(expected): \(result.readings)")
            }
            for forbidden in fixture.forbidden {
                #expect(
                    !result.contains(forbidden),
                    "Rendered disclosure \(forbidden): \(result.readings)")
            }
            for line in result.lines {
                #expect(
                    line.boundingBox.minX > 0 && line.boundingBox.maxX < 1,
                    "Recognized text meets the image edge: \(result.readings)")
            }
        }

        @Test func aNarrowCardKeepsTheWholeLongSentenceByGrowingVertically() throws {
            let fixture = try DifferenceRenderFixture.make("large")
            let narrow = try DifferenceRenderSupport.render(fixture, name: "long-narrow", width: 335)
            let wide = try DifferenceRenderSupport.render(fixture, name: "long-wide", width: 600)
            #expect(narrow.image.height > wide.image.height)
            for result in [narrow, wide] {
                #expect(result.contains("Household utilities and home insurance"))
                #expect(result.contains("€752.50"))
            }
        }
    }
#endif
