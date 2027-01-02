// CFNetwork, by its documentation: iOS's Foundation networks through it, and Linux's by itself. What is left is what a
// file imports it for: the machine's proxies (none are set here) and its errors' names.
@_exported import AppleAdditions
@_exported import Foundation
#if canImport(FoundationNetworking)
@_exported import FoundationNetworking
#endif

public func CFNetworkCopySystemProxySettings() -> Unmanaged<NSDictionary>? { Unmanaged.passRetained(NSDictionary()) }
public func CFNetworkCopyProxiesForURL(_ url: NSURL, _ settings: NSDictionary) -> Unmanaged<NSArray> { Unmanaged.passRetained(NSArray(array: [NSDictionary(dictionary: [NSString(string: "kCFProxyTypeKey"): NSString(string: "kCFProxyTypeNone")])])) }
public let kCFNetworkProxiesHTTPEnable = NSString(string: "HTTPEnable"), kCFNetworkProxiesHTTPProxy = NSString(string: "HTTPProxy"), kCFNetworkProxiesHTTPPort = NSString(string: "HTTPPort")
public let kCFNetworkProxiesProxyAutoConfigEnable = NSString(string: "ProxyAutoConfigEnable"), kCFNetworkProxiesProxyAutoConfigURLString = NSString(string: "ProxyAutoConfigURLString"), kCFNetworkProxiesProxyAutoDiscoveryEnable = NSString(string: "ProxyAutoDiscoveryEnable"), kCFNetworkProxiesHTTPSEnable = NSString(string: "HTTPSEnable"), kCFNetworkProxiesHTTPSProxy = NSString(string: "HTTPSProxy"), kCFNetworkProxiesHTTPSPort = NSString(string: "HTTPSPort"), kCFNetworkProxiesSOCKSEnable = NSString(string: "SOCKSEnable"), kCFNetworkProxiesSOCKSProxy = NSString(string: "SOCKSProxy"), kCFNetworkProxiesSOCKSPort = NSString(string: "SOCKSPort"), kCFNetworkProxiesExceptionsList = NSString(string: "ExceptionsList")
public let kCFProxyTypeKey = NSString(string: "kCFProxyTypeKey"), kCFProxyTypeNone = NSString(string: "kCFProxyTypeNone"), kCFProxyTypeHTTP = NSString(string: "kCFProxyTypeHTTP"), kCFProxyTypeHTTPS = NSString(string: "kCFProxyTypeHTTPS"), kCFProxyTypeSOCKS = NSString(string: "kCFProxyTypeSOCKS"), kCFProxyHostNameKey = NSString(string: "kCFProxyHostNameKey"), kCFProxyPortNumberKey = NSString(string: "kCFProxyPortNumberKey")
