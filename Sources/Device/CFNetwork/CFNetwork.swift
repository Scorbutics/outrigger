// CFNetwork, by its documentation: iOS's Foundation networks through it, and Linux's by itself. What is left is what a
// file imports it for: the machine's proxies (none are set here) and its errors' names.
@_exported import AppleAdditions
@_exported import Foundation
#if canImport(FoundationNetworking)
@_exported import FoundationNetworking
#endif

public func CFNetworkCopySystemProxySettings() -> Unmanaged<NSDictionary>? { Unmanaged.passRetained(NSDictionary()) }
public func CFNetworkCopyProxiesForURL(_ url: NSURL, _ settings: NSDictionary) -> Unmanaged<NSArray> { Unmanaged.passRetained(NSArray(array: [NSDictionary(dictionary: [NSString(string: "kCFProxyTypeKey"): NSString(string: "kCFProxyTypeNone")])])) }
