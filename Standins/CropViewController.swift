// TOCropViewController (Objective-C), by its public documentation: the picture whole on black, with Cancel and Done. What is
// cut is the whole of it, or the middle of the asked shape: the frame is not dragged here.
import UIKit

public enum CropViewCroppingStyle: Int, Sendable { case `default`, circular }
public typealias TOCropViewCroppingStyle = CropViewCroppingStyle
public enum CropViewControllerToolbarPosition: Int, Sendable { case bottom, top }
public enum CropViewControllerAspectRatioPreset: Int, Sendable {
    case presetOriginal, presetSquare, preset3x2, preset5x3, preset4x3, preset5x4, preset7x5, preset16x9, presetCustom
    var size: CGSize? {
        switch self {
        case .presetOriginal, .presetCustom: nil
        case .presetSquare: CGSize(width: 1, height: 1)
        case .preset3x2: CGSize(width: 3, height: 2)
        case .preset5x3: CGSize(width: 5, height: 3)
        case .preset4x3: CGSize(width: 4, height: 3)
        case .preset5x4: CGSize(width: 5, height: 4)
        case .preset7x5: CGSize(width: 7, height: 5)
        case .preset16x9: CGSize(width: 16, height: 9)
        }
    }
}

@MainActor public protocol CropViewControllerDelegate: AnyObject {
    func cropViewController(_ cropViewController: CropViewController, didCropImageToRect cropRect: CGRect, angle: Int)
    func cropViewController(_ cropViewController: CropViewController, didCropToImage image: UIImage, withRect cropRect: CGRect, angle: Int)
    func cropViewController(_ cropViewController: CropViewController, didCropToCircularImage image: UIImage, withRect cropRect: CGRect, angle: Int)
    func cropViewController(_ cropViewController: CropViewController, didFinishCancelled cancelled: Bool)
}
extension CropViewControllerDelegate {
    public func cropViewController(_ cropViewController: CropViewController, didCropImageToRect cropRect: CGRect, angle: Int) {}
    public func cropViewController(_ cropViewController: CropViewController, didCropToImage image: UIImage, withRect cropRect: CGRect, angle: Int) {}
    public func cropViewController(_ cropViewController: CropViewController, didCropToCircularImage image: UIImage, withRect cropRect: CGRect, angle: Int) {}
    /// A delegate that does not say otherwise has it leave the screen.
    public func cropViewController(_ cropViewController: CropViewController, didFinishCancelled cancelled: Bool) { cropViewController.dismiss(animated: true, completion: nil) }
}

open class CropViewController: UIViewController {
    public let image: UIImage, croppingStyle: CropViewCroppingStyle
    public weak var delegate: (any CropViewControllerDelegate)?
    public var onDidCropImageToRect: ((CGRect, Int) -> Void)?
    public var onDidCropToRect: ((UIImage, CGRect, Int) -> Void)?
    public var onDidCropToCircleImage: ((UIImage, CGRect, Int) -> Void)?
    public var onDidFinishCancelled: ((Bool) -> Void)?
    public var customAspectRatio = CGSize.zero
    public var aspectRatioPreset = CropViewControllerAspectRatioPreset.presetOriginal
    public var aspectRatioLockEnabled = false, aspectRatioLockDimensionSwapEnabled = false, aspectRatioPickerButtonHidden = false
    public var resetButtonHidden = false, resetAspectRatioEnabled = true, rotateButtonsHidden = false, rotateClockwiseButtonHidden = true
    public var toolbarPosition = CropViewControllerToolbarPosition.bottom
    public var doneButtonTitle: String?, cancelButtonTitle: String?, doneButtonColor: UIColor?, cancelButtonColor: UIColor?
    public var doneButtonHidden = false, cancelButtonHidden = false, showOnlyIcons = false, hidesNavigationBar = true
    public var angle = 0
    private let picture = UIImageView(), done = UIButton(type: .system), cancel = UIButton(type: .system)

    public init(image: UIImage) { self.image = image; croppingStyle = .default; super.init(nibName: nil, bundle: nil) }
    public init(croppingStyle: CropViewCroppingStyle, image: UIImage) { self.image = image; self.croppingStyle = croppingStyle; super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { nil }

    /// Of the picture's own points.
    public var imageCropFrame: CGRect {
        get {
            let whole = image.size
            let shape = croppingStyle == .circular ? CGSize(width: 1, height: 1) : aspectRatioPreset.size ?? customAspectRatio
            guard shape.width > 0, shape.height > 0, whole.width > 0 else { return CGRect(origin: .zero, size: whole) }
            let scale = min(whole.width / shape.width, whole.height / shape.height), size = CGSize(width: shape.width * scale, height: shape.height * scale)
            return CGRect(x: (whole.width - size.width) / 2, y: (whole.height - size.height) / 2, width: size.width, height: size.height)
        }
        set {}
    }
    public func setAspectRatioPreset(_ preset: CropViewControllerAspectRatioPreset, animated: Bool) { aspectRatioPreset = preset }
    public func resetCropViewLayout() { angle = 0 }

    open override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        picture.image = image; picture.contentMode = .scaleAspectFit
        cancel.setTitle(cancelButtonTitle ?? "Cancel", for: .normal); cancel.setTitleColor(cancelButtonColor ?? .white, for: .normal); cancel.isHidden = cancelButtonHidden
        done.setTitle(doneButtonTitle ?? "Done", for: .normal); done.setTitleColor(doneButtonColor ?? UIColor(red: 1, green: 0.8, blue: 0, alpha: 1), for: .normal); done.isHidden = doneButtonHidden
        cancel.addAction(UIAction { [weak self] _ in self?.cancelled() }, for: .touchUpInside)
        done.addAction(UIAction { [weak self] _ in self?.finished() }, for: .touchUpInside)
        view.addSubview(picture); view.addSubview(cancel); view.addSubview(done)
    }
    open override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let size = view.bounds.size, safe = view.safeAreaInsets, bar: CGFloat = 44
        let top = toolbarPosition == .top, y = top ? safe.top : size.height - safe.bottom - bar
        cancel.frame = CGRect(x: 8, y: y, width: 80, height: bar)
        done.frame = CGRect(x: size.width - 88, y: y, width: 80, height: bar)
        let from = safe.top + (top ? bar : 0) + 14
        picture.frame = CGRect(x: 14, y: from, width: max(0, size.width - 28), height: max(0, size.height - safe.bottom - (top ? 0 : bar) - 14 - from))
    }
    private func cancelled() { if let onDidFinishCancelled { onDidFinishCancelled(true) } else if let delegate { delegate.cropViewController(self, didFinishCancelled: true) } else { dismiss(animated: true, completion: nil) } }
    private func finished() {
        let rect = imageCropFrame, scale = image.scale
        let cut = image.cgImage?.cropping(to: CGRect(x: rect.minX * scale, y: rect.minY * scale, width: rect.width * scale, height: rect.height * scale)).map { UIImage(cgImage: $0, scale: scale, orientation: .up) } ?? image
        delegate?.cropViewController(self, didCropImageToRect: rect, angle: angle); onDidCropImageToRect?(rect, angle)
        if croppingStyle == .circular { delegate?.cropViewController(self, didCropToCircularImage: cut, withRect: rect, angle: angle); onDidCropToCircleImage?(cut, rect, angle) }
        else { delegate?.cropViewController(self, didCropToImage: cut, withRect: rect, angle: angle); onDidCropToRect?(cut, rect, angle) }
    }
}
