public import Foundation
public import VeyrandiCore

public enum NativeCaptureSource: String, CaseIterable, Hashable, Sendable { case text, voice, receipt, document }

public enum NativeCaptureItemKind: String, Hashable, Sendable { case expense, income }

public enum NativeCaptureRepeat: String, Hashable, Sendable { case weekly, monthly, yearly, unclear }

public enum NativeCaptureIssue: String, CaseIterable, Hashable, Sendable, Comparable {
    case missingAmount, invalidAmount, severalAmounts, otherCurrency, repeats, missingDate, futureDate, invoice
    case assumedDate

    public static func < (lhs: Self, rhs: Self) -> Bool {
        (allCases.firstIndex(of: lhs) ?? 0) < (allCases.firstIndex(of: rhs) ?? 0)
    }
}

public struct NativeCaptureItem: Hashable, Sendable, Identifiable {
    public let id: UUID
    public var kind: NativeCaptureItemKind
    public var name: String
    public var amount: ExactDecimal?
    public var currencyCode: String?
    public var date: FinancialDate?
    public var quote: String
    public var categoryHint: String?
    public var repeatRule: NativeCaptureRepeat?
    public var issues: [NativeCaptureIssue]

    public init(
        id: UUID = UUID(), kind: NativeCaptureItemKind = .expense, name: String, amount: ExactDecimal?,
        currencyCode: String? = nil, date: FinancialDate?, quote: String, categoryHint: String? = nil,
        repeatRule: NativeCaptureRepeat? = nil, issues: [NativeCaptureIssue] = []
    ) {
        self.id = id; self.kind = kind; self.name = name; self.amount = amount
        self.currencyCode = currencyCode; self.date = date; self.quote = quote
        self.categoryHint = categoryHint; self.repeatRule = repeatRule; self.issues = issues.sorted()
    }
}

public struct NativeCaptureResult: Hashable, Sendable {
    public var items: [NativeCaptureItem]
    public var notUnderstood: [String]
    public var usage: NativeAIUsage?
    public init(items: [NativeCaptureItem], notUnderstood: [String] = [], usage: NativeAIUsage? = nil) {
        self.items = items; self.notUnderstood = notUnderstood; self.usage = usage
    }
}

public struct NativeCaptureInput: Hashable, Sendable {
    public static let textLimit = 600
    public static let documentLimit = 20_000
    public static let maximumDocumentPages = 10
    public let source: NativeCaptureSource
    public let text: String
    public let today: FinancialDate
    public let localeIdentifier: String
    public let categoryNames: [String]
    public let documentName: String?
    public let pageCount: Int

    public init(
        source: NativeCaptureSource, text: String, today: FinancialDate, localeIdentifier: String,
        categoryNames: [String] = [], documentName: String? = nil, pageCount: Int = 0
    ) throws {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw NativeCaptureFailure.empty }
        let limit = source == .text || source == .voice ? Self.textLimit : Self.documentLimit
        guard trimmed.count <= limit else { throw NativeCaptureFailure.tooLong }
        self.source = source; self.text = trimmed; self.today = today
        self.localeIdentifier = localeIdentifier; self.categoryNames = categoryNames
        self.documentName = documentName; self.pageCount = pageCount
    }
}

extension NativeCaptureInput {
    public var withoutDocumentName: Self {
        do {
            return try Self(
                source: source, text: text, today: today, localeIdentifier: localeIdentifier,
                categoryNames: categoryNames, pageCount: pageCount)
        } catch {
            return self
        }
    }
}

public enum NativeCaptureFailure: String, Error, Hashable, Sendable {
    case empty, tooLong, unreadable, locked, unsupported, tooLarge, cancelled, failed
    case microphoneDenied, speechUnsupported, speechModelMissing, audio
    case camera, tooManyPages
    case cloudKeyRejected, cloudCredit, cloudRateLimited, cloudTimedOut, cloudOffline, cloudRefused, cloudUnavailable
    case cloudOverLimit, cloudLimitUnchecked, cloudCredentialChanged

    public init(_ failure: NativeAIFailure) {
        switch failure {
        case .missingKey, .keyRejected, .keyProviderMismatch, .permissionDenied, .keyStoreUnavailable, .signInFailed:
            self = .cloudKeyRejected
        case .creditExhausted, .spendLimit: self = .cloudCredit
        case .rateLimited, .overloaded: self = .cloudRateLimited
        case .timedOut: self = .cloudTimedOut
        case .offline, .connectionLost: self = .cloudOffline
        case .refused, .truncated, .invalidOutput: self = .cloudRefused
        case .cancelled: self = .cancelled
        case .overLimit: self = .cloudOverLimit
        case .limitUnchecked: self = .cloudLimitUnchecked
        case .modelUnavailable, .incompleteCatalog, .noPermittedEndpoint, .requestRejected, .serverError, .routeChanged:
            self = .cloudUnavailable
        }
    }
}

public protocol NativeCaptureExtractor: Sendable {
    func extract(_ input: NativeCaptureInput) async throws -> NativeCaptureResult
}

public struct NativeCaptureRecipient: Hashable, Sendable {
    public let name: String
    public let payer: String
    public let provider: NativeAIProvider?
    public let model: String?
    public let credential: NativeAICredentialStatus?
    public let retainsData: Bool?
    public let pricing: NativeAIPricing?
    public init(
        name: String, payer: String, provider: NativeAIProvider? = nil, model: String? = nil,
        credential: NativeAICredentialStatus? = nil, retainsData: Bool? = false,
        pricing: NativeAIPricing? = nil
    ) {
        self.name = name; self.payer = payer; self.provider = provider; self.model = model
        self.credential = credential
        self.retainsData = retainsData; self.pricing = pricing
    }
}

public protocol NativeCaptureCloudRouting: Sendable {
    func current() async -> NativeCaptureCloudRoute?
    func analysisIsOff() async -> Bool
}

extension NativeCaptureCloudRouting {
    public func analysisIsOff() async -> Bool { false }
}

public enum NativeCaptureRouteKind: Hashable, Sendable { case onDevice, cloud }

public struct NativeCaptureCloudRoute: Sendable {
    public let recipient: NativeCaptureRecipient
    public let reviewsBeforeSending: Bool
    public let extractor: any NativeCaptureExtractor
    public let isDefault: Bool
    public let countTokens: (@Sendable (NativeCaptureInput) async throws -> Int?)?
    public init(
        recipient: NativeCaptureRecipient, reviewsBeforeSending: Bool, extractor: any NativeCaptureExtractor,
        isDefault: Bool = false, countTokens: (@Sendable (NativeCaptureInput) async throws -> Int?)? = nil
    ) {
        self.recipient = recipient; self.reviewsBeforeSending = reviewsBeforeSending; self.extractor = extractor
        self.isDefault = isDefault; self.countTokens = countTokens
    }
}

public struct NativeCaptureFixedRouting: NativeCaptureCloudRouting {
    let route: NativeCaptureCloudRoute
    public init(_ route: NativeCaptureCloudRoute) { self.route = route }
    public func current() async -> NativeCaptureCloudRoute? { route }
}

public struct NativeCaptureDocumentText: Hashable, Sendable {
    public let text: String
    public let pageCount: Int
    public init(text: String, pageCount: Int) { self.text = text; self.pageCount = pageCount }
}

public struct NativeCaptureCrop: Hashable, Sendable {
    public let left: Double, top: Double, width: Double, height: Double
    public static let full = NativeCaptureCrop(uncheckedLeft: 0, top: 0, width: 1, height: 1)
    private static func fits(left: Double, top: Double, width: Double, height: Double) -> Bool {
        left >= 0 && top >= 0 && width > 0.05 && height > 0.05 && left + width <= 1.000_001
            && top + height <= 1.000_001
    }

    public init?(area left: Double, top: Double, width: Double, height: Double) {
        guard Self.fits(left: left, top: top, width: width, height: height) else { return nil }
        self.init(uncheckedLeft: left, top: top, width: min(width, 1 - left), height: min(height, 1 - top))
    }

    public init(left: Double, top: Double, width: Double, height: Double) throws {
        guard Self.fits(left: left, top: top, width: width, height: height) else {
            throw DomainValidationError.outOfRange("crop area")
        }
        self.init(uncheckedLeft: left, top: top, width: min(width, 1 - left), height: min(height, 1 - top))
    }
    private init(uncheckedLeft left: Double, top: Double, width: Double, height: Double) {
        self.left = left; self.top = top; self.width = width; self.height = height
    }
}

public protocol NativeCaptureTextRecognizer: Sendable {
    func recognize(imageData: Data, crop: NativeCaptureCrop) async throws -> NativeCaptureDocumentText
    func read(fileAt url: URL) async throws -> NativeCaptureDocumentText
}

public enum NativeCaptureTranscriptEvent: Hashable, Sendable {
    case volatile(String)
    case final(String)
}

public enum NativeCaptureVoiceReadiness: Hashable, Sendable { case ready, needsDownload, unsupported }

public protocol NativeCaptureTranscriber: Sendable {
    func readiness(localeIdentifier: String) async -> NativeCaptureVoiceReadiness
    func microphoneDenied() async -> Bool
    func install(localeIdentifier: String) async throws
    func transcribe(
        localeIdentifier: String, onEvent: @escaping @Sendable (NativeCaptureTranscriptEvent) async -> Void
    ) async throws
    func finish() async
}

extension NativeCaptureTranscriber {
    public func microphoneDenied() async -> Bool { false }
}
