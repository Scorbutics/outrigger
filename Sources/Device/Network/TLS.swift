// A TLS connection's options and what became of it, handed to Security's functions.
import AppleStubs
@_exported public import Security

extension NWProtocolTLS.Options {
    public var securityProtocolOptions: sec_protocol_options_t {
        if let options = _stubValues.stored("NWProtocolTLS.Options.security") as? sec_protocol_options_t { return options }
        let options = sec_protocol_options_t()
        _stubValues.set("NWProtocolTLS.Options.security", options)
        return options
    }
}
extension NWProtocolTLS.Metadata { public var securityProtocolMetadata: sec_protocol_metadata_t { sec_protocol_metadata_t() } }

/// What the system's name service answers with (dns_sd.h).
public typealias DNSServiceErrorType = Int32
public let kDNSServiceErr_NoError: Int32 = 0, kDNSServiceErr_Unknown: Int32 = -65537, kDNSServiceErr_NoSuchName: Int32 = -65538, kDNSServiceErr_NameConflict: Int32 = -65548, kDNSServiceErr_Timeout: Int32 = -65568, kDNSServiceErr_DefunctConnection: Int32 = -65569, kDNSServiceErr_PolicyDenied: Int32 = -65570, kDNSServiceErr_NoAuth: Int32 = -65555
