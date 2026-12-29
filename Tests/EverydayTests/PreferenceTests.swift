import AppleAdditions
import Foundation
import Testing

@Test func aPreferenceIsTheDefaultsOwnValue() {
    let suite = "motu.tests.preferences"
    CFPreferencesSetAppValue("volume" as AppleAdditions.CFString, 7 as AnyObject, suite as AppleAdditions.CFString)
    #expect(UserDefaults(suiteName: suite)?.integer(forKey: "volume") == 7)
    CFPreferencesSetAppValue("volume" as AppleAdditions.CFString, nil, suite as AppleAdditions.CFString)
    #expect(CFPreferencesCopyAppValue("volume" as AppleAdditions.CFString, suite as AppleAdditions.CFString) == nil)
}
