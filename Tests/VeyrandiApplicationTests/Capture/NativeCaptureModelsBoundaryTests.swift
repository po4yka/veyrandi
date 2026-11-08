import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private struct EmptyExtractor: NativeCaptureExtractor {
    func extract(_ input: NativeCaptureInput) async throws -> NativeCaptureResult { .init(items: []) }
}

/// Issue order, the input sent outside the device, provider failure translation, routes, and crop limits.
struct NativeCaptureModelsBoundaryTests {
    private let today: FinancialDate

    init() throws { today = try FinancialDate(year: 2026, month: 9, day: 24) }

    @Test func issuesSortInDeclarationOrderOnTheCard() {
        #expect(NativeCaptureIssue.missingAmount < .invoice)
        #expect(!(NativeCaptureIssue.invoice < .missingAmount))
        #expect(!(NativeCaptureIssue.missingDate < .missingDate))
        let item = NativeCaptureItem(
            name: "Synthetic invoice", amount: nil, date: nil, quote: "Invoice",
            issues: [.invoice, .missingDate, .otherCurrency, .missingAmount])
        #expect(item.issues == [.missingAmount, .otherCurrency, .missingDate, .invoice])
    }

    @Test func inputForARecipientOutsideTheDeviceDropsOnlyTheFileName() throws {
        let input = try NativeCaptureInput(
            source: .document, text: "  Total 16.50  ", today: today, localeIdentifier: "de_DE",
            categoryNames: ["Eating out"], documentName: "Synthetic statement", pageCount: 3)
        #expect(input.text == "Total 16.50")
        let outside = input.withoutDocumentName
        #expect(outside.documentName == nil)
        #expect(outside.source == .document)
        #expect(outside.text == "Total 16.50")
        #expect(outside.today == today)
        #expect(outside.localeIdentifier == "de_DE")
        #expect(outside.categoryNames == ["Eating out"])
        #expect(outside.pageCount == 3)
        let envelope = NativeCaptureEnvelope(input: input, recipient: .init(name: "Synthetic cloud", payer: "You"))
        #expect(envelope.input.documentName == nil)
        #expect(envelope.payload == "Total 16.50")
    }

    @Test func inputLimitsDependOnTheSource() throws {
        let typed = String(repeating: "a", count: NativeCaptureInput.textLimit + 1)
        #expect(throws: NativeCaptureFailure.tooLong) {
            try NativeCaptureInput(source: .voice, text: typed, today: today, localeIdentifier: "en_US")
        }
        #expect(throws: NativeCaptureFailure.empty) {
            try NativeCaptureInput(source: .text, text: " \n ", today: today, localeIdentifier: "en_US")
        }
        let document = try NativeCaptureInput(source: .receipt, text: typed, today: today, localeIdentifier: "en_US")
        #expect(document.text.count == 601)
    }

    @Test(
        "Each provider failure maps to one capture failure and never to another route",
        arguments: [
            (NativeAIFailure.missingKey, NativeCaptureFailure.cloudKeyRejected),
            (.keyRejected, .cloudKeyRejected), (.permissionDenied, .cloudKeyRejected),
            (.keyStoreUnavailable, .cloudKeyRejected), (.signInFailed, .cloudKeyRejected),
            (.creditExhausted, .cloudCredit), (.spendLimit, .cloudCredit),
            (.rateLimited, .cloudRateLimited), (.overloaded, .cloudRateLimited),
            (.timedOut, .cloudTimedOut), (.offline, .cloudTimedOut),
            (.refused, .cloudRefused), (.truncated, .cloudRefused), (.invalidOutput, .cloudRefused),
            (.cancelled, .cancelled),
            (.modelUnavailable, .cloudUnavailable), (.noPermittedEndpoint, .cloudUnavailable),
            (.requestRejected, .cloudUnavailable), (.serverError, .cloudUnavailable),
            (.routeChanged, .cloudUnavailable), (.overLimit, .cloudOverLimit),
            (.limitUnchecked, .cloudLimitUnchecked),
        ])
    func providerFailureTranslation(provider: NativeAIFailure, capture: NativeCaptureFailure) {
        #expect(NativeCaptureFailure(provider) == capture)
    }

    @Test func cropAcceptsTheWholeImageAndClampsRoundingAtTheEdge() throws {
        let edge = try NativeCaptureCrop(left: 0.5, top: 0.25, width: 0.500_000_5, height: 0.75)
        #expect(edge.width == 0.5)
        #expect(edge.height == 0.75)
        #expect(try NativeCaptureCrop(left: 0, top: 0, width: 1, height: 1) == .full)
    }

    @Test(
        "A crop outside the image or thinner than the minimum is refused",
        arguments: [
            (-0.01, 0.0, 0.5, 0.5), (0.0, -0.01, 0.5, 0.5), (0.0, 0.0, 0.05, 0.5), (0.0, 0.0, 0.5, 0.05),
            (0.6, 0.0, 0.5, 0.5), (0.0, 0.6, 0.5, 0.5),
        ])
    func cropOutOfRange(left: Double, top: Double, width: Double, height: Double) {
        #expect(throws: DomainValidationError.outOfRange("crop area")) {
            try NativeCaptureCrop(left: left, top: top, width: width, height: height)
        }
    }
}
