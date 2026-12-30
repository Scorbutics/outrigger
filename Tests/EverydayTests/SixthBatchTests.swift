// What the sixth fifty apps asked for: what they get back.
import AppleAdditions
import Foundation
import FoundationNetworking
import Glibc
import SwiftData
import Testing

@Suite struct SixthBatchTests {
    @Test func aNameIsTakenApartAndAbbreviated() throws {
        let formatter = AppleAdditions.PersonNameComponentsFormatter()
        formatter.locale = Locale(identifier: "en_US")
        let name = try #require(formatter.personNameComponents(from: "Dr. Ada King Lovelace Jr."))
        #expect(name.namePrefix == "Dr." && name.givenName == "Ada" && name.middleName == "King" && name.familyName == "Lovelace" && name.nameSuffix == "Jr.")
        #expect(formatter.string(from: name) == "Ada Lovelace")
        formatter.style = .long
        #expect(formatter.string(from: name) == "Dr. Ada King Lovelace Jr.")
        formatter.style = .abbreviated
        #expect(formatter.string(from: name) == "AL")
        #expect(formatter.personNameComponents(from: "Lovelace, Ada")?.familyName == "Lovelace")
        #expect(formatter.personNameComponents(from: "  ") == nil)
    }

    @Test func aFilesLinesAreReadByItsAddress() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("lines-\(UUID().uuidString).txt")
        try Data("crane\nslate\r\n\nadieu".utf8).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        var words: [String] = []
        for try await line in file.lines { words.append(line) }
        #expect(words == ["crane", "slate", "adieu"])
    }

    /// A load that is redirected over HTTP/2 ends the process without it.
    @Test func foundationSetsCurlsBufferThroughOurs() throws {
        let used = try #require(dlsym(nil, "CFURLSession_easy_setopt_long"))
        var found = Dl_info()
        #expect(dladdr(used, &found) != 0)
        #expect(!String(cString: found.dli_fname).contains("libFoundationNetworking"))
        _ = URLSession.shared
    }
}
