// What the interface says a type is, and the generated file leaves out: streams (each ends at once), views (empty ones), and errors that are NSError's.
import AppleAdditions
import Foundation
extension AVAssetImageGenerator.Images: AsyncIteratorProtocol {}
extension AVPlayerItemIntegratedTimeline.PeriodicTimes.Iterator: AsyncIteratorProtocol {}
extension AVPlayerItemIntegratedTimeline.BoundaryTimes.Iterator: AsyncIteratorProtocol {}
extension AVMergedMetrics.AsyncIterator: AsyncIteratorProtocol {}
extension AVMetrics.AsyncIterator: AsyncIteratorProtocol {}
extension AVError: NSErrorBridged {}
extension AVPlayerItemIntegratedTimeline.PeriodicTimes: AsyncSequence {}
extension AVPlayerItemIntegratedTimeline.BoundaryTimes: AsyncSequence {}
extension AVMergedMetrics: AsyncSequence {}
extension AVMetrics: AsyncSequence {}

extension AVCaptureSession {
    /// Recording by AirPods at their best (iOS 26): kept, and nothing is recorded here.
    public var configuresApplicationAudioSessionForBluetoothHighQualityRecording: Bool {
        get { _stubValues.stored("AVCaptureSession.bluetoothHighQuality") as? Bool ?? false }
        set { _stubValues.set("AVCaptureSession.bluetoothHighQuality", newValue) }
    }
}

extension AVAssetExportSession {
    /// How an export goes, each time it changes: none goes here, so it ends at once.
    public func states(updateInterval: TimeInterval = .infinity) -> some AsyncSequence<State, Never> & Sendable { AsyncStream<State> { $0.finish() } }
}
