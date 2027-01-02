// UIKit's scenes with SwiftUI's windows in them (iOS 26): an iPhone has one window, so none is ever asked for.
import AppleStubs
import Foundation

extension UIWindowScene.Geometry {
    public var coordinateSpace: any UICoordinateSpace { UIScreen.main.coordinateSpace }
}
