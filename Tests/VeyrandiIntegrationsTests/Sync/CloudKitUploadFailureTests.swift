#if canImport(CloudKit)
    import CloudKit
    import Testing
    import VeyrandiApplication

    @testable import VeyrandiIntegrations

    struct CloudKitUploadFailureTests {
        @Test func fullICloudStorageIsItsOwnState() {
            #expect(CloudKitSyncTransport.uploadFailure(codes: [.quotaExceeded]) == .storageFull)
            #expect(CloudKitSyncTransport.uploadFailure(codes: [.serverRecordChanged, .quotaExceeded]) == .storageFull)
        }

        @Test func otherFailuresKeepTheirMeaning() {
            #expect(CloudKitSyncTransport.uploadFailure(codes: []) == nil)
            #expect(CloudKitSyncTransport.uploadFailure(codes: [.serverRecordChanged]) == nil)
            #expect(CloudKitSyncTransport.uploadFailure(codes: [.networkUnavailable]) == nil)
        }
    }
#endif
