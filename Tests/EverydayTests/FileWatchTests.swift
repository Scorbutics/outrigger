import AppleAdditions
import Dispatch
import Foundation
import Testing

@Test func aFileThatIsWrittenTellsItsWatcher() throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString); try Data("one".utf8).write(to: url)
    defer { try? FileManager.default.removeItem(at: url) }
    let file = open(url.path, O_RDONLY), queue = DispatchQueue(label: "watch"), told = DispatchSemaphore(value: 0), ended = DispatchSemaphore(value: 0)
    let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: file, eventMask: [.write, .delete], queue: queue)
    nonisolated(unsafe) var events: DispatchSource.FileSystemEvent = []
    source.setEventHandler { [unowned source] in events.formUnion(source.data); told.signal() }
    source.setCancelHandler { close(file); ended.signal() }
    source.resume()
    let handle = try FileHandle(forWritingTo: url); try handle.write(contentsOf: Data("two".utf8)); try handle.close()
    #expect(told.wait(timeout: .now() + 5) == .success)
    #expect(queue.sync { events } == .write)
    source.cancel(); #expect(ended.wait(timeout: .now() + 5) == .success)
}
