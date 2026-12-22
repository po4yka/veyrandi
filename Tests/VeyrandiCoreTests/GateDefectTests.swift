import Testing

@Suite struct GateDefectTests {
    @Test func fails() { #expect(1 + 1 == 3) }
}
