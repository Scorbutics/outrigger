// What kind of file a name says, how iOS sorts texts, and what stopped apps of motu's tenth unseen batch.
import AppleAdditions
import AppleStubs
import AVFAudio
import CoreData
import GameKit
import UniformTypeIdentifiers
import XCTest

private struct Row { var name: String; var other: String? }
private final class Unmodelled: NSManagedObject {}
private final class Turns: NSObject, GKLocalPlayerListener {
    func player(_ player: GKPlayer, matchEnded match: GKTurnBasedMatch) {}
}

final class FileTypeTests: XCTestCase {
    override func tearDown() { Knobs.reset() }

    func testATypeIsWhatItsNameSays() {
        XCTAssertNotEqual(UTType.jpeg, .png)
        XCTAssertEqual(UTType(filenameExtension: "JPG"), .jpeg)
        XCTAssertEqual(UTType(mimeType: "application/pdf"), .pdf)
        XCTAssertTrue(UTType.swiftSource.conforms(to: .text))
        XCTAssertFalse(UTType.png.conforms(to: .movie))
        XCTAssertNil(UTType("nobody.declares-this"))
        XCTAssertEqual(UTType(filenameExtension: "qzx")?.isDynamic, true)
        XCTAssertEqual(UTType(exportedAs: "com.example.note", conformingTo: .json).conforms(to: .text), true)
    }

    func testAFileIsNamedByItsType() {
        let folder = URL(fileURLWithPath: "/tmp")
        XCTAssertEqual(folder.appendingPathComponent("note", conformingTo: .json).lastPathComponent, "note.json")
        XCTAssertEqual(folder.appendingPathComponent("note.JSON", conformingTo: .json).lastPathComponent, "note.JSON")
        XCTAssertEqual(folder.appendingPathComponent("History", conformingTo: .directory).lastPathComponent, "History")
    }

    func testTextsSortInTheirLanguage() {
        let rows = ["b", "a10", "a2", "é", "f", "Z"].map { Row(name: $0, other: $0 == "f" ? nil : $0) }
        let sorted = ["a2", "a10", "b", "é", "f", "Z"]
        XCTAssertEqual(rows.sorted(using: SortDescriptor(\.name, comparator: .localizedStandard)).map(\.name), sorted)
        // iOS's descriptor of a text is that one unless told otherwise.
        XCTAssertEqual(rows.sorted(using: SortDescriptor(\.name)).map(\.name), sorted)
        XCTAssertEqual(rows.sorted(using: SortDescriptor(\Row.other, comparator: .localizedStandard)).first?.name, "f")
        XCTAssertEqual(rows.sorted(using: SortDescriptor(\.name, comparator: .lexical)).first?.name, "Z")
    }

    func testWhatStoppedAppsAtLaunch() {
        XCTAssertEqual(AVAudioApplication.shared.recordPermission, .undetermined)
        Knobs.set(["permissions": ["microphone": "granted"]])
        XCTAssertEqual(AVAudioApplication.shared.recordPermission, .granted)
        XCTAssertEqual(Unmodelled().entity.name, "Unmodelled")
        _ = Turns()
    }
}
