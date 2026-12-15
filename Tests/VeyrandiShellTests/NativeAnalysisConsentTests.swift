import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiUI

struct NativeAnalysisConsentTests {
    private let instant = Date(timeIntervalSince1970: 1_790_208_000)

    private func request(_ model: NativeAnalysisModelInfo) throws -> NativeAccountAnalysisRequest {
        let fixture = try NativeAnalysisSessionFixture(currencies: [.eur, .usd])
        let choices = NativeAnalysisConsentChoices(
            units: fixture.request.selectedUnits, cutoff: fixture.request.cutoff, language: .english,
            model: model, spending: .init(), instant: instant)
        let thread = fixture.request.authorization.conversation.id
        let value = try NativeAnalysisConsent.request(
            read: fixture.read, choices: choices, conversation: fixture.request.conversation, thread: thread)
        #expect(value.authorization.conversation.id == thread)
        #expect(value.selectedUnits == fixture.request.selectedUnits)
        #expect(value.authorization.consent.owner == fixture.read.basis.principal)
        let terms = value.authorization.consent.terms
        #expect(terms.validity.expiresAt == instant.addingTimeInterval(600))
        #expect(terms.scope.spaces == [fixture.read.basis.spaceID])
        #expect(!terms.scope.includesPrivateDocuments)
        return value
    }

    @Test func onDeviceConsentDoesNotAuthorizeACloudRecipient() throws {
        let value = try request(.init(contextSize: nil, runtime: "local"))
        #expect(value.authorization.consent.terms.recipients.isEmpty)
        #expect(value.authorization.consent.terms.funding == .application)
        #expect(value.authorization.provider.route == .local)
        #expect(value.authorization.provider.credential == nil)
    }

    @Test func cloudConsentRequiresACredentialForTheSelectedProvider() throws {
        #expect(throws: NativeAnalysisFailure.cloudNotConfigured) {
            try request(.init(modelID: "model", contextSize: nil, runtime: "cloud", provider: .openAI))
        }
        let model = NativeAnalysisModelInfo(
            modelID: "model", contextSize: nil, runtime: "cloud", provider: .openAI,
            keyHandle: UUID(), keyOrigin: .pasted)
        let value = try request(model)
        let authorization = value.authorization
        let credential = try #require(authorization.provider.credential)
        #expect(credential.handle == model.keyHandle)
        #expect(credential.authentication == .userAPIKey)
        #expect(credential.owner == authorization.consent.owner)
        #expect(authorization.consent.terms.funding == .userAccount(credential.owner))
        #expect(authorization.consent.terms.recipients == model.recipients)
    }
}
