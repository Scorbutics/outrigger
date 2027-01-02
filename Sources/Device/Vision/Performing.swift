// Vision's Swift requests, by their documentation: what is asked of a picture. Nothing looks at one here: nothing is found.
import AppleStubs
import Foundation

extension RecognizeTextRequest {
    public func perform(on data: Data, orientation: CGImagePropertyOrientation? = nil) async throws -> [RecognizedTextObservation] { [] }
    public func perform(on url: URL, orientation: CGImagePropertyOrientation? = nil) async throws -> [RecognizedTextObservation] { [] }
    public func perform(on image: CGImage, orientation: CGImagePropertyOrientation? = nil) async throws -> [RecognizedTextObservation] { [] }
}

extension DetectRectanglesRequest {
    public func perform(on data: Data, orientation: CGImagePropertyOrientation? = nil) async throws -> [RectangleObservation] { [] }
    public func perform(on url: URL, orientation: CGImagePropertyOrientation? = nil) async throws -> [RectangleObservation] { [] }
    public func perform(on image: CGImage, orientation: CGImagePropertyOrientation? = nil) async throws -> [RectangleObservation] { [] }
    public func perform(on image: CIImage, orientation: CGImagePropertyOrientation? = nil) async throws -> [RectangleObservation] { [] }
    public func perform(on pixelBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation? = nil) async throws -> [RectangleObservation] { [] }
}

extension DetectBarcodesRequest {
    public func perform(on data: Data, orientation: CGImagePropertyOrientation? = nil) async throws -> [BarcodeObservation] { [] }
    public func perform(on url: URL, orientation: CGImagePropertyOrientation? = nil) async throws -> [BarcodeObservation] { [] }
    public func perform(on image: CGImage, orientation: CGImagePropertyOrientation? = nil) async throws -> [BarcodeObservation] { [] }
    public func perform(on image: CIImage, orientation: CGImagePropertyOrientation? = nil) async throws -> [BarcodeObservation] { [] }
    public func perform(on pixelBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation? = nil) async throws -> [BarcodeObservation] { [] }
}

extension DetectFaceRectanglesRequest {
    public func perform(on data: Data, orientation: CGImagePropertyOrientation? = nil) async throws -> [FaceObservation] { [] }
    public func perform(on url: URL, orientation: CGImagePropertyOrientation? = nil) async throws -> [FaceObservation] { [] }
    public func perform(on image: CGImage, orientation: CGImagePropertyOrientation? = nil) async throws -> [FaceObservation] { [] }
    public func perform(on image: CIImage, orientation: CGImagePropertyOrientation? = nil) async throws -> [FaceObservation] { [] }
    public func perform(on pixelBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation? = nil) async throws -> [FaceObservation] { [] }
}

extension ClassifyImageRequest {
    public func perform(on data: Data, orientation: CGImagePropertyOrientation? = nil) async throws -> [ClassificationObservation] { [] }
    public func perform(on url: URL, orientation: CGImagePropertyOrientation? = nil) async throws -> [ClassificationObservation] { [] }
    public func perform(on image: CGImage, orientation: CGImagePropertyOrientation? = nil) async throws -> [ClassificationObservation] { [] }
    public func perform(on image: CIImage, orientation: CGImagePropertyOrientation? = nil) async throws -> [ClassificationObservation] { [] }
    public func perform(on pixelBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation? = nil) async throws -> [ClassificationObservation] { [] }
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
