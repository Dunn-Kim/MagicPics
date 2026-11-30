import Foundation
import Testing
import UniformTypeIdentifiers
@testable import MagicPics

/// exFAT (most SD cards and USB drives) has no atomic exclusive rename; replacing must still work there.
@Test func replacesOnExFAT() throws {
    try withExFATVolume { card in
        // Same name: the original goes to the card's own Trash, and the processed mark survives for reruns.
        let heic = card.appending(path: "phone.heic")
        try writeImage(to: heic, type: .heic, Bitmap.photo(300, 300))
        let heicOutcome = try optimize(heic, format: .heic)
        guard case .replaced(heic, _, _) = heicOutcome else {
            Issue.record("expected in-place HEIC re-encode, got \(heicOutcome)"); return
        }
        guard case .skipped("이미 처리됨") = try optimize(heic, format: .heic) else {
            Issue.record("expected already-processed skip"); return
        }

        // New name.
        let jpg = card.appending(path: "photo.jpg")
        try writeImage(to: jpg, type: .jpeg, Bitmap.gradient(600, 400))
        let jpgOutcome = try optimize(jpg, format: .heic)
        guard case let .replaced(renamed, _, _) = jpgOutcome else {
            Issue.record("expected JPEG → HEIC, got \(jpgOutcome)"); return
        }
        #expect(renamed.lastPathComponent == "photo.heic")
        #expect(!FileManager.default.fileExists(atPath: jpg.path))

        // New name already taken: nothing changes.
        let png = card.appending(path: "taken.png")
        try writeImage(to: png, type: .png, Bitmap.photo(300, 300))
        let taken = card.appending(path: "taken.heic")
        try Data().write(to: taken)
        let pngOutcome = try optimize(png, format: .heic)
        guard case .skipped("taken.heic 파일이 이미 있음") = pngOutcome else {
            Issue.record("expected name-taken skip, got \(pngOutcome)"); return
        }
        #expect(FileManager.default.fileExists(atPath: png.path) && fileSize(taken) == 0)
    }
}

private func withExFATVolume(_ body: (URL) throws -> Void) throws {
    let dir = try tempDir()
    defer { try? FileManager.default.removeItem(at: dir) }
    let image = dir.appending(path: "card.dmg").path, mount = dir.appending(path: "card").path
    try hdiutil("create", "-quiet", "-size", "32m", "-fs", "ExFAT", "-volname", "CARD", image)
    try hdiutil("attach", "-quiet", "-nobrowse", "-mountpoint", mount, image)
    defer { try? hdiutil("detach", "-quiet", "-force", mount) } // Spotlight may still hold it
    try body(URL(filePath: mount))
}

private func hdiutil(_ arguments: String...) throws {
    let process = try Process.run(URL(filePath: "/usr/bin/hdiutil"), arguments: arguments)
    process.waitUntilExit()
    try #require(process.terminationStatus == 0, "hdiutil \(arguments.joined(separator: " "))")
}
