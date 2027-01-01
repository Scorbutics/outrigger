// NSFastEnumeration, which Linux's Foundation does not declare: what Objective-C's `for … in` goes through. Here a name its
// collections go by, for the calls that take any of them (Photos' changes to an album).
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public protocol NSFastEnumeration {}
extension NSArray: NSFastEnumeration {}
extension NSSet: NSFastEnumeration {}
extension NSOrderedSet: NSFastEnumeration {}
extension NSDictionary: NSFastEnumeration {}
extension NSEnumerator: NSFastEnumeration {}
extension Array: NSFastEnumeration {}
extension Set: NSFastEnumeration {}

extension URLSessionDelegate {
    /// Told by iOS when it wakes an app for a background session's end: never here.
    public func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {}
}
