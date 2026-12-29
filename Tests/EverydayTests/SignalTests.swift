import Accelerate
import AppleAdditions
import Foundation
import Network
import Testing

@Test func aServicesRecordIsWrittenAsDNSWritesIt() {
    var txt = NWTXTRecord()
    txt["d"] = "phone"; txt["Empty"] = ""; txt["gone"] = "x"; txt["gone"] = nil
    #expect(txt.data == Data([7] + Array("d=phone".utf8) + [6] + Array("Empty=".utf8)))
    #expect(NWTXTRecord(txt.data) == txt)
    #expect(txt["D"] == "phone")
    #expect(txt.map(\.key) == ["d", "Empty"])
}

@Test func theLargestMagnitudeAndWhereItIs() {
    var value: Float = 0, at: vDSP_Length = 0
    vDSP_maxmgvi([1, -5, 3], 1, &value, &at, 3)
    #expect(value == 5 && at == 1)
}

@Test func aSumIsPutInWhatTheCallerHas() {
    var signal: [Float] = [1, 2, 3]
    vDSP.add(-2, signal, result: &signal)
    #expect(signal == [-1, 0, 1])
}

@Test func betweenATablesValuesByAParabola() {
    // The squares: a parabola through three of them is theirs.
    var out = [Float](repeating: 0, count: 2)
    vDSP_vqint([0, 1, 4, 9, 16], [1.5, 2.25], 1, &out, 1, 2, 5)
    #expect(out == [2.25, 5.0625])
}

@Test func aFirstsConjugateBySecond() {
    var ar: [Float] = [1], ai: [Float] = [2], br: [Float] = [3], bi: [Float] = [4], cr: [Float] = [0], ci: [Float] = [0]
    ar.withUnsafeMutableBufferPointer { ar in ai.withUnsafeMutableBufferPointer { ai in br.withUnsafeMutableBufferPointer { br in bi.withUnsafeMutableBufferPointer { bi in cr.withUnsafeMutableBufferPointer { cr in ci.withUnsafeMutableBufferPointer { ci in
        var a = DSPSplitComplex(realp: ar.baseAddress!, imagp: ai.baseAddress!), b = DSPSplitComplex(realp: br.baseAddress!, imagp: bi.baseAddress!), c = DSPSplitComplex(realp: cr.baseAddress!, imagp: ci.baseAddress!)
        vDSP_zvcmul(&a, 1, &b, 1, &c, 1, 1)
    } } } } } }
    // (1 - 2i)(3 + 4i)
    #expect(cr == [11] && ci == [-2])
}

@Test func anArraysElementIsReadByItsAddress() {
    let entry = NSMutableDictionary(), all = NSArray(array: [entry])
    let found = unsafeBitCast(CFArrayGetValueAtIndex(all, 0), to: NSMutableDictionary.self)
    let key = NSString("k"), value = NSNumber(value: 7)
    CFDictionarySetValue(found, Unmanaged.passUnretained(key).toOpaque(), Unmanaged.passUnretained(value).toOpaque())
    #expect((entry["k"] as? NSNumber)?.intValue == 7)
    let same = NSString(string: "k" + ""), other = NSString("x"), holder = NSDictionary(object: entry, forKey: key)
    withExtendedLifetime((same, other, holder, value)) {
        #expect(CFDictionaryGetValue(holder, Unmanaged.passUnretained(same).toOpaque()) == UnsafeRawPointer(Unmanaged.passUnretained(entry).toOpaque()))
        #expect(CFArrayGetValueAtIndex(all, 1) == nil && CFDictionaryGetValue(entry, Unmanaged.passUnretained(other).toOpaque()) == nil)
    }
}
