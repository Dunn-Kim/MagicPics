import Foundation
import Testing

/// CLAUDE.md maps every source file so agents find code without reading it: the map must list exactly the
/// files that exist. Also keeps Batch, Engine and FileSystem free of UI-framework imports (the rest of the
/// dependency direction is left to review).
@Test func codeMapListsExactlyTheSourcesAndCoreSkipsUIFrameworks() throws {
    let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    let map = try String(contentsOf: root.appending(path: "CLAUDE.md"), encoding: .utf8)
    var listed = Set(map.matches(of: /^([\w\/]+\.swift)\s/.anchorsMatchLineEndings()).map { String($0.output.1) })
    #expect(listed.count > 10) // the regex itself still finds the map

    let sources = root.appending(path: "Sources/MagicPics")
    let files = try #require(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
    for case let file as URL in files where file.pathExtension == "swift" {
        let path = String(file.path.dropFirst(sources.path.count + 1)) // "Engine/Optimizer.swift"
        #expect(listed.remove(path) != nil, "\(path) is missing from the CLAUDE.md map")
        guard !path.hasPrefix("App/"), !path.hasPrefix("UI/") else { continue }
        let code = try String(contentsOf: file, encoding: .utf8)
        // Any form: `import AppKit`, `@preconcurrency import SwiftUI`, `import class AppKit.NSImage`, …
        #expect(!code.contains(/\bimport\s+(\w+\s+)?(SwiftUI|AppKit)\b/), "\(path) imports a UI framework")
    }
    #expect(listed.isEmpty, "CLAUDE.md maps files that don't exist: \(listed.sorted())")
}
