#if os(macOS)
    import CoreGraphics
    import Testing
    import Vision

    @MainActor
    struct DifferenceCardRenderTests {
        @Test(arguments: DifferenceRenderFixture.names)
        func actualCardPixelsRetainReadableValuesAndStateWithoutHiddenDisclosure(name: String) async throws {
            let fixture = try DifferenceRenderFixture.make(name)
            let result = try await DifferenceRenderSupport.render(fixture, name: name)
            let actual = DifferenceRenderSupport.normalized(result.text)
            #expect(result.image.width == 367 * 3)
            for expected in fixture.expected {
                #expect(
                    actual.contains(DifferenceRenderSupport.normalized(expected)),
                    "Missing rendered phrase \(expected): \(result.text)")
            }
            for forbidden in fixture.forbidden {
                #expect(
                    !actual.contains(DifferenceRenderSupport.normalized(forbidden)),
                    "Rendered disclosure \(forbidden): \(result.text)")
            }
            // Positive OCR assertions above prove actual content, rather than a blank success image.
            for line in result.lines {
                #expect(
                    line.boundingBox.cgRect.minX > 0 && line.boundingBox.cgRect.maxX < 1,
                    "Recognized text meets the image edge: \(result.text)")
            }
        }

        @Test func aNarrowCardKeepsTheWholeLongSentenceByGrowingVertically() async throws {
            let fixture = try DifferenceRenderFixture.make("large")
            let narrow = try await DifferenceRenderSupport.render(fixture, name: "long-narrow", width: 335)
            let wide = try await DifferenceRenderSupport.render(fixture, name: "long-wide", width: 600)
            #expect(narrow.image.height > wide.image.height)
            for result in [narrow, wide] {
                let text = DifferenceRenderSupport.normalized(result.text)
                #expect(text.contains("householdutilitiesandhomeinsurance"))
                #expect(text.contains("€752.50"))
            }
        }
    }
#endif
