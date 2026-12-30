// SQLite's C interface, as iOS has it: the system's own library, in the public domain. A database is a real one, in
// the app's own folder.
@_exported import CMotuSQLite

// Snapshots of a database that is written ahead, which Apple's SQLite is built with and most Linux ones are not: a program that
// names them links, and is told, as SQLite documents, that none can be made.
@_cdecl("sqlite3_snapshot_get") public func _snapshotGet(_ db: OpaquePointer?, _ schema: UnsafePointer<CChar>?, _ made: UnsafeMutablePointer<OpaquePointer?>?) -> Int32 { made?.pointee = nil; return 1 }
@_cdecl("sqlite3_snapshot_open") public func _snapshotOpen(_ db: OpaquePointer?, _ schema: UnsafePointer<CChar>?, _ snapshot: OpaquePointer?) -> Int32 { 1 }
@_cdecl("sqlite3_snapshot_free") public func _snapshotFree(_ snapshot: OpaquePointer?) {}
@_cdecl("sqlite3_snapshot_cmp") public func _snapshotCompare(_ a: OpaquePointer?, _ b: OpaquePointer?) -> Int32 { 0 }
@_cdecl("sqlite3_snapshot_recover") public func _snapshotRecover(_ db: OpaquePointer?, _ schema: UnsafePointer<CChar>?) -> Int32 { 1 }
