// What the interface says a type is, and the generated file leaves out: streams (each ends at once), views (empty ones), and errors that are NSError's.
import AppleAdditions
import Foundation
extension GKError: NSErrorBridged {}
extension GKGameSessionError: NSErrorBridged {}

// Asked by two of the protocols GKLocalPlayerListener joins: this one stands for both, optional in Objective-C.
extension GKInviteEventListener where Self: GKTurnBasedEventListener {
    public func player(_ player: GKPlayer, didRequestMatchWithPlayers playerIDsToInvite: [String]) {}
}
