// Pulse's Objective-C part: it runs what it is given and catches Objective-C's exceptions, of which there are none here.
import Foundation

public final class PulseObjCExceptionCatcher: NSObject {
    public class func perform(_ block: () -> Void) throws { block() }
}
