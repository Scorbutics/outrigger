// Vision's Swift requests, by their documentation: what is asked of a picture. Nothing looks at one here: nothing is found.
import AppleStubs
import Foundation

extension RecognizeTextRequest {
    public func perform(on data: Data, orientation: CGImagePropertyOrientation? = nil) async throws -> [RecognizedTextObservation] { [] }
    public func perform(on url: URL, orientation: CGImagePropertyOrientation? = nil) async throws -> [RecognizedTextObservation] { [] }
    public func perform(on image: CGImage, orientation: CGImagePropertyOrientation? = nil) async throws -> [RecognizedTextObservation] { [] }
}

extension VNDetectBarcodesRequest {
    public var symbologies: [VNBarcodeSymbology] {
        get { _stubValues.stored("VNDetectBarcodesRequest.symbologies") as? [VNBarcodeSymbology] ?? [] }
        set { _stubValues.set("VNDetectBarcodesRequest.symbologies", newValue) }
    }
}

extension VNBarcodeObservation {
    public var symbology: VNBarcodeSymbology { _stubValues.stored("VNBarcodeObservation.symbology") as? VNBarcodeSymbology ?? .qr }
}
