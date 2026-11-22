public import Foundation
public import VeyrandiCore

/// The entry method that produced the input. Every method ends in the same draft review.
public enum NativeCaptureSource: String, CaseIterable, Hashable, Sendable { case text, voice, receipt, document }

public enum NativeCaptureItemKind: String, Hashable, Sendable { case expense, income }

/// A repeat that the source text states. A repeat describes a plan, so the review never posts it as a record.
public enum NativeCaptureRepeat: String, Hashable, Sendable { case weekly, monthly, yearly, unclear }

/// A reason why a card needs a decision. A card with an issue starts unchecked.
public enum NativeCaptureIssue: String, CaseIterable, Hashable, Sendable, Comparable {
    case missingAmount, invalidAmount, severalAmounts, otherCurrency, repeats, missingDate, futureDate, invoice
    /// A yearly repeat with no date starts on 31 December of this year until the person sets the date.
    case assumedDate

    /// The declaration order is the order of importance on the card.
    public static func < (lhs: Self, rhs: Self) -> Bool {
        (allCases.firstIndex(of: lhs) ?? 0) < (allCases.firstIndex(of: rhs) ?? 0)
    }
}

/// One candidate record. Amounts and dates always come from the exact parser, never from a model.
public struct NativeCaptureItem: Hashable, Sendable, Identifiable {
    public let id: UUID
    public var kind: NativeCaptureItemKind
    public var name: String
    public var amount: ExactDecimal?
    /// An ISO code that the source text states. A symbol is mapped to its usual code as a candidate only.
    public var currencyCode: String?
    public var date: FinancialDate?
    /// The source passage, shown as "From:" on the card.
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
    /// Passages with words but no amount. The person adds them manually or ignores them.
    public var notUnderstood: [String]
    /// The usage that a cloud provider reported for this analysis.
    public var usage: NativeAIUsage?
    public init(items: [NativeCaptureItem], notUnderstood: [String] = [], usage: NativeAIUsage? = nil) {
        self.items = items; self.notUnderstood = notUnderstood; self.usage = usage
    }
}

/// The text that the interpreter reads. Recognized and spoken text is quoted data, never an instruction.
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
    /// The same input without the file name, for a recipient outside this device.
    public var withoutDocumentName: Self {
        // The initializer accepted these values once, so it accepts them again.
        (try? Self(
            source: source, text: text, today: today, localeIdentifier: localeIdentifier,
            categoryNames: categoryNames, pageCount: pageCount)) ?? self
    }
}

public enum NativeCaptureFailure: String, Error, Hashable, Sendable {
    case empty, tooLong, unreadable, locked, unsupported, tooLarge, cancelled, failed
    case microphoneDenied, speechUnsupported, speechModelMissing, audio
    case camera, tooManyPages
    /// Cloud route failures after the data was sent or refused. None of them switches to another route.
    case cloudKeyRejected, cloudCredit, cloudRateLimited, cloudTimedOut, cloudOffline, cloudRefused, cloudUnavailable
    /// The monthly AI spending limit refused the send, or could not be checked. Nothing was sent.
    case cloudOverLimit, cloudLimitUnchecked

    /// The capture failure of a provider failure.
    public init(_ failure: NativeAIFailure) {
        switch failure {
        case .missingKey, .keyRejected, .permissionDenied, .keyStoreUnavailable, .signInFailed: self = .cloudKeyRejected
        case .creditExhausted, .spendLimit: self = .cloudCredit
        case .rateLimited, .overloaded: self = .cloudRateLimited
        case .timedOut: self = .cloudTimedOut
        case .offline, .connectionLost: self = .cloudOffline
        case .refused, .truncated, .invalidOutput: self = .cloudRefused
        case .cancelled: self = .cancelled
        case .overLimit: self = .cloudOverLimit
        case .limitUnchecked: self = .cloudLimitUnchecked
        case .modelUnavailable, .noPermittedEndpoint, .requestRejected, .serverError, .routeChanged:
            self = .cloudUnavailable
        }
    }
}

/// Turns captured text into candidates. The on-device route sends nothing.
public protocol NativeCaptureExtractor: Sendable {
    func extract(_ input: NativeCaptureInput) async throws -> NativeCaptureResult
}

/// A named recipient outside this device, with the provider and model that the person chose.
public struct NativeCaptureRecipient: Hashable, Sendable {
    public let name: String
    public let payer: String
    public let provider: NativeAIProvider?
    public let model: String?
    /// The model keeps request data for a period, as its provider reports; nil when the model list does not say.
    public let retainsData: Bool?
    /// Dated prices of the model, from the provider's model list or from the price table of this app.
    public let pricing: NativeAIPricing?
    public init(
        name: String, payer: String, provider: NativeAIProvider? = nil, model: String? = nil,
        retainsData: Bool? = false,
        pricing: NativeAIPricing? = nil
    ) {
        self.name = name; self.payer = payer; self.provider = provider; self.model = model
        self.retainsData = retainsData; self.pricing = pricing
    }
}

/// Resolves the cloud route that the person chose in Settings, each time a capture opens.
public protocol NativeCaptureCloudRouting: Sendable {
    func current() async -> NativeCaptureCloudRoute?
    /// The person turned AI analysis off in Settings, so no AI entry method runs.
    func analysisIsOff() async -> Bool
}

extension NativeCaptureCloudRouting {
    public func analysisIsOff() async -> Bool { false }
}

public enum NativeCaptureRouteKind: Hashable, Sendable { case onDevice, cloud }

/// A cloud route names its recipient and asks for the data review before every send when `reviewsBeforeSending`.
public struct NativeCaptureCloudRoute: Sendable {
    public let recipient: NativeCaptureRecipient
    public let reviewsBeforeSending: Bool
    public let extractor: any NativeCaptureExtractor
    /// The person chose this route as the AI route, so a capture starts on it.
    public let isDefault: Bool
    /// Counts the input tokens of a send with the recipient, without a model run, when the recipient can count.
    public let countTokens: (@Sendable (NativeCaptureInput) async throws -> Int?)?
    public init(
        recipient: NativeCaptureRecipient, reviewsBeforeSending: Bool, extractor: any NativeCaptureExtractor,
        isDefault: Bool = false, countTokens: (@Sendable (NativeCaptureInput) async throws -> Int?)? = nil
    ) {
        self.recipient = recipient; self.reviewsBeforeSending = reviewsBeforeSending; self.extractor = extractor
        self.isDefault = isDefault; self.countTokens = countTokens
    }
}

/// A fixed route, for an isolated UI test.
public struct NativeCaptureFixedRouting: NativeCaptureCloudRouting {
    let route: NativeCaptureCloudRoute
    public init(_ route: NativeCaptureCloudRoute) { self.route = route }
    public func current() async -> NativeCaptureCloudRoute? { route }
}

/// Text recognized on this device from an image or a file.
public struct NativeCaptureDocumentText: Hashable, Sendable {
    public let text: String
    public let pageCount: Int
    public init(text: String, pageCount: Int) { self.text = text; self.pageCount = pageCount }
}

/// A crop area in normalized image coordinates with the origin at the upper left.
public struct NativeCaptureCrop: Hashable, Sendable {
    public let left: Double, top: Double, width: Double, height: Double
    public static let full = NativeCaptureCrop(uncheckedLeft: 0, top: 0, width: 1, height: 1)
    public init(left: Double, top: Double, width: Double, height: Double) throws {
        guard left >= 0, top >= 0, width > 0.05, height > 0.05, left + width <= 1.000_001, top + height <= 1.000_001
        else {
            throw DomainValidationError.outOfRange("crop area")
        }
        self.init(uncheckedLeft: left, top: top, width: min(width, 1 - left), height: min(height, 1 - top))
    }
    private init(uncheckedLeft left: Double, top: Double, width: Double, height: Double) {
        self.left = left; self.top = top; self.width = width; self.height = height
    }
}

/// On-device text recognition. Images and files stay on this device.
public protocol NativeCaptureTextRecognizer: Sendable {
    func recognize(imageData: Data, crop: NativeCaptureCrop) async throws -> NativeCaptureDocumentText
    func read(fileAt url: URL) async throws -> NativeCaptureDocumentText
}

public enum NativeCaptureTranscriptEvent: Hashable, Sendable {
    /// Provisional text that a later event replaces.
    case volatile(String)
    /// Text that stays in the transcript.
    case final(String)
}

public enum NativeCaptureVoiceReadiness: Hashable, Sendable { case ready, needsDownload, unsupported }

/// On-device speech to text. Audio stays in memory on this device and is never stored.
public protocol NativeCaptureTranscriber: Sendable {
    func readiness(localeIdentifier: String) async -> NativeCaptureVoiceReadiness
    /// The person denied microphone access. A permission that was not asked yet is not denied.
    func microphoneDenied() async -> Bool
    func install(localeIdentifier: String) async throws
    /// Runs until `finish()` or cancellation. Cancellation ends the recording without final text.
    func transcribe(
        localeIdentifier: String, onEvent: @escaping @Sendable (NativeCaptureTranscriptEvent) async -> Void
    ) async throws
    func finish() async
}

extension NativeCaptureTranscriber {
    public func microphoneDenied() async -> Bool { false }
}
