// CommonCrypto's symmetric key wrap: AES as RFC 3394 has it (its sections 2.2.1 and 2.2.2), which Apple's CommonSymmetricKeywrap.h names.
import Foundation

public typealias CCWrappingAlgorithm = UInt32
public let kCCWRAPAES = 1
/// RFC 3394's default initial value (2.2.3.1).
public let CCrfc3394_iv: UnsafePointer<UInt8> = { let at = UnsafeMutablePointer<UInt8>.allocate(capacity: 8); at.initialize(repeating: 0xA6, count: 8); return UnsafePointer(at) }()
public let CCrfc3394_ivLen = 8
public func CCSymmetricWrappedSize(_ algorithm: CCWrappingAlgorithm, _ rawKeyLen: Int) -> Int { rawKeyLen + 8 }
public func CCSymmetricUnwrappedSize(_ algorithm: CCWrappingAlgorithm, _ wrappedKeyLen: Int) -> Int { max(0, wrappedKeyLen - 8) }

/// One block through AES, nil for a key of no AES size.
private func block(_ operation: Int, _ key: [UInt8], _ data: [UInt8]) -> [UInt8]? {
    var out = [UInt8](repeating: 0, count: 16), moved = 0
    let status = CCCrypt(CCOperation(operation), CCAlgorithm(kCCAlgorithmAES), CCOptions(kCCOptionECBMode), key, key.count, nil, data, 16, &out, 16, &moved)
    return Int(status) == kCCSuccess ? out : nil
}
private func counted(_ a: [UInt8], _ t: Int) -> [UInt8] { zip(a, withUnsafeBytes(of: UInt64(t).bigEndian, Array.init)).map(^) }

@discardableResult public func CCSymmetricKeyWrap(_ algorithm: CCWrappingAlgorithm, _ iv: UnsafePointer<UInt8>?, _ ivLen: Int, _ kek: UnsafePointer<UInt8>?, _ kekLen: Int, _ rawKey: UnsafePointer<UInt8>?, _ rawKeyLen: Int,
                                                  _ wrappedKey: UnsafeMutablePointer<UInt8>?, _ wrappedKeyLen: UnsafeMutablePointer<Int>?) -> Int32 {
    guard Int(algorithm) == kCCWRAPAES, let iv, ivLen == 8, let kek, let rawKey, rawKeyLen >= 16, rawKeyLen % 8 == 0, let wrappedKey, let wrappedKeyLen else { return Int32(kCCParamError) }
    guard wrappedKeyLen.pointee >= rawKeyLen + 8 else { wrappedKeyLen.pointee = rawKeyLen + 8; return Int32(kCCBufferTooSmall) }
    let key = Array(UnsafeBufferPointer(start: kek, count: kekLen)), n = rawKeyLen / 8
    var a = Array(UnsafeBufferPointer(start: iv, count: 8)), r = Array(UnsafeBufferPointer(start: rawKey, count: rawKeyLen))
    for j in 0 ..< 6 { for i in 0 ..< n {
        guard let b = block(kCCEncrypt, key, a + r[i * 8 ..< i * 8 + 8]) else { return Int32(kCCParamError) }
        a = counted(Array(b[..<8]), n * j + i + 1)
        r.replaceSubrange(i * 8 ..< i * 8 + 8, with: b[8...])
    } }
    for (i, b) in (a + r).enumerated() { wrappedKey[i] = b }
    wrappedKeyLen.pointee = rawKeyLen + 8
    return Int32(kCCSuccess)
}

@discardableResult public func CCSymmetricKeyUnwrap(_ algorithm: CCWrappingAlgorithm, _ iv: UnsafePointer<UInt8>?, _ ivLen: Int, _ kek: UnsafePointer<UInt8>?, _ kekLen: Int, _ wrappedKey: UnsafePointer<UInt8>?, _ wrappedKeyLen: Int,
                                                    _ rawKey: UnsafeMutablePointer<UInt8>?, _ rawKeyLen: UnsafeMutablePointer<Int>?) -> Int32 {
    guard Int(algorithm) == kCCWRAPAES, let iv, ivLen == 8, let kek, let wrappedKey, wrappedKeyLen >= 24, wrappedKeyLen % 8 == 0, let rawKey, let rawKeyLen else { return Int32(kCCParamError) }
    guard rawKeyLen.pointee >= wrappedKeyLen - 8 else { rawKeyLen.pointee = wrappedKeyLen - 8; return Int32(kCCBufferTooSmall) }
    let key = Array(UnsafeBufferPointer(start: kek, count: kekLen)), all = Array(UnsafeBufferPointer(start: wrappedKey, count: wrappedKeyLen)), n = wrappedKeyLen / 8 - 1
    var a = Array(all[..<8]), r = Array(all[8...])
    for j in (0 ..< 6).reversed() { for i in (0 ..< n).reversed() {
        guard let b = block(kCCDecrypt, key, counted(a, n * j + i + 1) + r[i * 8 ..< i * 8 + 8]) else { return Int32(kCCParamError) }
        a = Array(b[..<8])
        r.replaceSubrange(i * 8 ..< i * 8 + 8, with: b[8...])
    } }
    // Not wrapped with this key, or changed since: nothing is given.
    guard a == Array(UnsafeBufferPointer(start: iv, count: 8)) else { return Int32(kCCDecodeError) }
    for (i, b) in r.enumerated() { rawKey[i] = b }
    rawKeyLen.pointee = r.count
    return Int32(kCCSuccess)
}
