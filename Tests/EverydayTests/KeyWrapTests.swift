// RFC 3394, 4.1: 128 bits of key data wrapped with a 128-bit key.
import MotuCommonCrypto
import XCTest

final class KeyWrapTests: XCTestCase {
    func testTheRfcsFirstVector() {
        let kek = (0 ..< 16).map(UInt8.init), key: [UInt8] = [0x00, 0x11, 0x22, 0x33, 0x44, 0x55, 0x66, 0x77, 0x88, 0x99, 0xAA, 0xBB, 0xCC, 0xDD, 0xEE, 0xFF]
        let expected: [UInt8] = [0x1F, 0xA6, 0x8B, 0x0A, 0x81, 0x12, 0xB4, 0x47, 0xAE, 0xF3, 0x4B, 0xD8, 0xFB, 0x5A, 0x7B, 0x82, 0x9D, 0x3E, 0x86, 0x23, 0x71, 0xD2, 0xCF, 0xE5]
        let algorithm = CCWrappingAlgorithm(kCCWRAPAES)
        var size = CCSymmetricWrappedSize(algorithm, 16), wrapped = [UInt8](repeating: 0, count: size)
        XCTAssertEqual(Int(CCSymmetricKeyWrap(algorithm, CCrfc3394_iv, CCrfc3394_ivLen, kek, 16, key, 16, &wrapped, &size)), kCCSuccess)
        XCTAssertEqual(wrapped, expected)
        var back = [UInt8](repeating: 0, count: 16), length = 16
        XCTAssertEqual(Int(CCSymmetricKeyUnwrap(algorithm, CCrfc3394_iv, CCrfc3394_ivLen, kek, 16, wrapped, 24, &back, &length)), kCCSuccess)
        XCTAssertEqual(back, key)
        wrapped[3] ^= 1
        XCTAssertNotEqual(Int(CCSymmetricKeyUnwrap(algorithm, CCrfc3394_iv, CCrfc3394_ivLen, kek, 16, wrapped, 24, &back, &length)), kCCSuccess)
    }
}
