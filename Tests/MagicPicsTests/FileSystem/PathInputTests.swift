import Foundation
import Testing
@testable import MagicPics

@Test func parsesTypedOrPastedPaths() throws {
    let dir = try tempDir()
    defer { try? FileManager.default.removeItem(at: dir) }
    let spaced = dir.appending(path: "My Photos")
    try FileManager.default.createDirectory(at: spaced, withIntermediateDirectories: true)

    #expect(parsePath("  '\(spaced.path)'\n")?.lastPathComponent == "My Photos") // quoted, padded
    #expect(parsePath(spaced.path.replacingOccurrences(of: " ", with: "\\ "))?.lastPathComponent == "My Photos") // Terminal-escaped
    #expect(parsePath("~")?.path == NSHomeDirectory())
    #expect(parsePath(dir.appending(path: "missing").path) == nil)
}
