// CryptoKit's Secure Enclave, which swift-crypto has not: this device has none, as a phone without one says
// (`isAvailable` is false, and a key asked for all the same throws). Written from the public interface.
public import Crypto
public import Foundation
public import LocalAuthentication
public import Security

public enum SecureEnclave {
    public static var isAvailable: Bool { false }

    public enum P256: Sendable {
        public enum Signing: Sendable {
            public struct PrivateKey: @unchecked Sendable {
                /// Never made: the enclave is asked for first.
                let key: Crypto.P256.Signing.PrivateKey
                public let dataRepresentation: Data
                public var publicKey: Crypto.P256.Signing.PublicKey { key.publicKey }
                public init(compactRepresentable: Bool = true, accessControl: SecAccessControl? = nil, authenticationContext: LAContext? = nil) throws { throw unavailable }
                public init(dataRepresentation: Data, authenticationContext: LAContext? = nil) throws { throw unavailable }
                public func signature<D: Digest>(for digest: D) throws -> Crypto.P256.Signing.ECDSASignature { try key.signature(for: digest) }
                public func signature<D: DataProtocol>(for data: D) throws -> Crypto.P256.Signing.ECDSASignature { try key.signature(for: data) }
            }
        }
        public enum KeyAgreement: Sendable {
            public struct PrivateKey: @unchecked Sendable {
                let key: Crypto.P256.KeyAgreement.PrivateKey
                public let dataRepresentation: Data
                public var publicKey: Crypto.P256.KeyAgreement.PublicKey { key.publicKey }
                public init(compactRepresentable: Bool = true, accessControl: SecAccessControl? = nil, authenticationContext: LAContext? = nil) throws { throw unavailable }
                public init(dataRepresentation: Data, authenticationContext: LAContext? = nil) throws { throw unavailable }
                public func sharedSecretFromKeyAgreement(with publicKeyShare: Crypto.P256.KeyAgreement.PublicKey) throws -> SharedSecret { try key.sharedSecretFromKeyAgreement(with: publicKeyShare) }
            }
        }
    }
}

private var unavailable: any Error { NSError(domain: "CryptoTokenKit", code: -3, userInfo: [NSLocalizedDescriptionKey: "No Secure Enclave on this device."]) }
