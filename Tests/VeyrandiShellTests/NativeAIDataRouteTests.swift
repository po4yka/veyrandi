#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiPresentation

    @testable import VeyrandiUI

    struct NativeAIDataRouteTests {
        @Test func dataLeavesTheDeviceOnlyForACloudRoute() {
            #expect(!route(.off).leaves)
            #expect(!route(.onDevice).leaves)
            for provider in NativeAIProvider.allCases { #expect(route(.cloud(provider)).leaves) }
        }

        @Test func theReviewStopsTheDataOnlyOnACloudRoute() {
            #expect(route(.cloud(.openAI), reviews: true).stop == .review)
            #expect(route(.cloud(.openAI), reviews: false).stop == .recipient)
            #expect(route(.onDevice, reviews: true).stop == .device)
            #expect(route(.off, reviews: false).stop == .nowhere)
        }

        @Test func anUnavailableDeviceModelAnswersNothing() {
            let missing = NativeAIDataRoute(NativeAIPreferences(route: .onDevice), deviceReady: false)
            #expect(!missing.answers)
            #expect(missing.stop == .nowhere)
        }

        @Test func onlyOpenRouterPassesTheDataOnToTheModelProvider() {
            for provider in NativeAIProvider.allCases {
                #expect(route(.cloud(provider)).relays == (provider == .openRouter))
            }
        }

        @Test func onlyAChangeOfTheRouteOrTheReviewMovesTheDrawing() {
            let waiting = route(.cloud(.openAI), reviews: true)
            #expect(route(.cloud(.anthropic), reviews: true).sendsAgain(after: waiting))
            #expect(route(.cloud(.openAI), reviews: false).sendsAgain(after: waiting))
            #expect(!connected(.openAI, route: .cloud(.openAI)).sendsAgain(after: waiting))
            #expect(!route(.off).sendsAgain(after: waiting))
        }

        @Test func theDeviceRouteTellsThatEntryStillOffersAConnectedProvider() {
            #expect(!route(.onDevice).entryCanLeave)
            #expect(connected(.openAI, route: .onDevice).entryCanLeave)
            #expect(!connected(.openAI, route: .off).entryCanLeave)
            #expect(!connected(.chatGPTPlan, route: .onDevice).entryCanLeave)
        }

        private func connected(_ provider: NativeAIProvider, route: NativeAIRoute) -> NativeAIDataRoute {
            let status = NativeAICredentialStatus(
                suffix: "1234", origin: .pasted, validatedAt: Date(timeIntervalSince1970: 0))
            return NativeAIDataRoute(
                NativeAIPreferences(route: route, models: [provider: "sample"], credentials: [provider: status]))
        }

        private func route(_ route: NativeAIRoute, reviews: Bool = true) -> NativeAIDataRoute {
            NativeAIDataRoute(NativeAIPreferences(route: route, reviewsBeforeSending: reviews))
        }
    }
#endif
