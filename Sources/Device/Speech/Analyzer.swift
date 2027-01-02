// Speech's analyzer (iOS 26), by its public documentation. Nothing here turns speech into text, and it says so:
// `SpeechTranscriber.isAvailable` is false and it supports no language, as on an iPhone without the model.
import AVFAudio
import CoreMedia
import Foundation

public protocol SpeechModule: AnyObject, Sendable {}
public protocol LocaleDependentSpeechModule: SpeechModule { static var supportedLocales: [Locale] { get async } }

public struct AnalyzerInput: @unchecked Sendable {
    public let buffer: AVAudioPCMBuffer
    public let bufferStartTime: CMTime?
    public init(buffer: AVAudioPCMBuffer, bufferStartTime: CMTime? = nil) { self.buffer = buffer; self.bufferStartTime = bufferStartTime }
}

public final class SpeechTranscriber: LocaleDependentSpeechModule, @unchecked Sendable {
    public struct Preset: Hashable, Sendable {
        public var transcriptionOptions: Set<TranscriptionOption>, reportingOptions: Set<ReportingOption>, attributeOptions: Set<ResultAttributeOption>
        public init(transcriptionOptions: Set<TranscriptionOption>, reportingOptions: Set<ReportingOption>, attributeOptions: Set<ResultAttributeOption>) { self.transcriptionOptions = transcriptionOptions; self.reportingOptions = reportingOptions; self.attributeOptions = attributeOptions }
        public static let transcription = Preset(transcriptionOptions: [], reportingOptions: [], attributeOptions: [])
        public static let transcriptionWithAlternatives = Preset(transcriptionOptions: [], reportingOptions: [.alternativeTranscriptions], attributeOptions: [])
        public static let timeIndexedTranscriptionWithAlternatives = Preset(transcriptionOptions: [], reportingOptions: [.alternativeTranscriptions], attributeOptions: [.audioTimeRange])
        public static let progressiveTranscription = Preset(transcriptionOptions: [], reportingOptions: [.volatileResults, .fastResults], attributeOptions: [])
        public static let timeIndexedProgressiveTranscription = Preset(transcriptionOptions: [], reportingOptions: [.volatileResults, .fastResults], attributeOptions: [.audioTimeRange])
    }
    public enum TranscriptionOption: CaseIterable, Sendable { case etiquetteReplacements }
    public enum ReportingOption: CaseIterable, Sendable { case volatileResults, alternativeTranscriptions, fastResults }
    public enum ResultAttributeOption: CaseIterable, Sendable { case audioTimeRange, transcriptionConfidence }
    public struct Result: Sendable { public let text: AttributedString; public let alternatives: [AttributedString]; public let isFinal: Bool; public let range: CMTimeRange; public let resultsFinalizationTime: CMTime }
    public struct Results: AsyncSequence, Sendable {
        public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async throws -> Result? { nil } }
        public func makeAsyncIterator() -> AsyncIterator { .init() }
    }
    public let selectedLocales: [Locale]
    public init(locale: Locale, preset: Preset) { selectedLocales = [locale] }
    public init(locale: Locale, transcriptionOptions: Set<TranscriptionOption>, reportingOptions: Set<ReportingOption>, attributeOptions: Set<ResultAttributeOption>) { selectedLocales = [locale] }
    public var results: Results { .init() }
    public static var isAvailable: Bool { false }
    public static var supportedLocales: [Locale] { get async { [] } }
    public static var installedLocales: [Locale] { get async { [] } }
    public static func supportedLocale(equivalentTo locale: Locale) async -> Locale? { nil }
}

public actor SpeechAnalyzer {
    public struct Options: Sendable {
        public enum ModelRetention: Sendable { case whileInUse, lingering, processLifetime }
        public init(priority: TaskPriority, modelRetention: ModelRetention) {}
    }
    public private(set) var modules: [any SpeechModule]
    public init(modules: [any SpeechModule], options: Options? = nil) { self.modules = modules }
    public func setModules(_ modules: [any SpeechModule]) async throws { self.modules = modules }
    public func prepareToAnalyze(in format: AVAudioFormat?) async throws {}
    public func start<Input: AsyncSequence & Sendable>(inputSequence: Input) async throws where Input.Element == AnalyzerInput {}
    public func analyzeSequence<Input: AsyncSequence & Sendable>(_ sequence: Input) async throws -> CMTime? where Input.Element == AnalyzerInput { nil }
    public func start(inputAudioFile file: AVAudioFile, finishAfterFile: Bool = false) async throws {}
    public func analyzeSequence(from file: AVAudioFile) async throws -> CMTime? { nil }
    public func finalize(through time: CMTime? = nil) async throws {}
    public func finalizeAndFinishThroughEndOfInput() async throws {}
    public func finalizeAndFinish(through time: CMTime) async throws {}
    public func cancelAndFinishNow() async {}
    public static func bestAvailableAudioFormat(compatibleWith modules: [any SpeechModule]) async -> AVAudioFormat? { nil }
}

public final class AssetInstallationRequest: Sendable {
    public let progress = Progress(totalUnitCount: 1)
    public func downloadAndInstall() async throws {}
}

public final class AssetInventory: Sendable {
    public enum Status: Comparable, Sendable { case unsupported, supported, downloading, installed }
    public static var maximumReservedLocales: Int { 5 }
    public static var reservedLocales: [Locale] { get async { [] } }
    @discardableResult public static func reserve(locale: Locale) async throws -> Bool { false }
    @discardableResult public static func release(reservedLocale: Locale) async -> Bool { false }
    public static func status(forModules modules: [any SpeechModule]) async -> Status { .unsupported }
    public static func assetInstallationRequest(supporting modules: [any SpeechModule]) async throws -> AssetInstallationRequest? { nil }
}

extension SFSpeechAudioBufferRecognitionRequest { public func appendAudioSampleBuffer(_ sampleBuffer: CMSampleBuffer) {} }

/// What a transcription says of its words.
extension AttributeScopes {
    public struct SpeechAttributes: AttributeScope {
        public enum TimeRangeAttribute: AttributedStringKey { public typealias Value = CMTimeRange; public static let name = "Speech.audioTimeRange" }
        public enum ConfidenceAttribute: AttributedStringKey { public typealias Value = Double; public static let name = "Speech.transcriptionConfidence" }
        public let audioTimeRange: TimeRangeAttribute
        public let transcriptionConfidence: ConfidenceAttribute
    }
    public var speech: SpeechAttributes.Type { SpeechAttributes.self }
}
extension AttributeDynamicLookup {
    public subscript<T: AttributedStringKey>(dynamicMember keyPath: KeyPath<AttributeScopes.SpeechAttributes, T>) -> T { self[T.self] }
}
