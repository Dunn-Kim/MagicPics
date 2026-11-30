import Foundation
import Testing
@testable import MagicPics

@MainActor @Test func runsExactlyTheConfirmedBatchAndReportsEveryFile() async throws {
    let dir = try tempDir()
    defer { try? FileManager.default.removeItem(at: dir) }
    let trash = dir.appending(path: ".trash") // hidden, so the scan ignores it
    try FileManager.default.createDirectory(at: trash, withIntermediateDirectories: true)
    let model = BatchModel(discard: { url in
        let dest = trash.appending(path: url.lastPathComponent)
        try FileManager.default.moveItem(at: url, to: dest)
        return dest
    })

    try writeImage(to: dir.appending(path: "photo.png"), type: .png, Bitmap.photo(200, 200))
    var noise = Bitmap.photo(200, 200)
    for i in noise.px.indices where i % 4 != 3 { noise.px[i] = .random(in: 0...255) }
    try writeImage(to: dir.appending(path: "noise.png"), type: .png, noise)
    try Data("not an image".utf8).write(to: dir.appending(path: "notes.txt"))

    await model.scan(path: dir.path)
    #expect(model.confirming && model.pending.count == 2)

    // Confirming locks the batch in synchronously: a drop landing right after is ignored.
    let work = model.confirm(format: .heic)
    #expect(model.running && !model.confirming && model.pending.isEmpty)
    await model.scan([dir])
    #expect(!model.confirming && model.pending.isEmpty)
    await work.value

    #expect(!model.running)
    #expect(model.jobs.count == 2 && model.jobs.allSatisfy(\.status.isFinished))
    #expect(model.jobs.filter { $0.status.saved > 0 }.count == 1) // photo replaced, noise kept
    #expect(model.visibleJobs.count == 2)
    #expect(model.summary.hasPrefix("2/2 완료"))
    #expect(FileManager.default.fileExists(atPath: dir.appending(path: "photo.heic").path))
    #expect(FileManager.default.fileExists(atPath: trash.appending(path: "photo.png").path))

    await model.scan(path: dir.appending(path: "missing").path)
    #expect(model.notice?.hasPrefix("경로를 찾을 수 없습니다") == true)
}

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

@MainActor @Test func stopLetsRunningFilesFinishAndStartsNoMore() async throws {
    let dir = try tempDir()
    defer { try? FileManager.default.removeItem(at: dir) }
    let trash = dir.appending(path: ".trash")
    try FileManager.default.createDirectory(at: trash, withIntermediateDirectories: true)
    for i in 0..<16 { try writeImage(to: dir.appending(path: "\(i).png"), type: .png, Bitmap.photo(200, 200)) }
    // Each replacement is held just before its original goes to the Trash, until the gate opens.
    let replacing = DispatchSemaphore(value: 0), gate = DispatchSemaphore(value: 0)
    let model = BatchModel(discard: { url in
        replacing.signal()
        gate.wait()
        let dest = trash.appending(path: url.lastPathComponent)
        try FileManager.default.moveItem(at: url, to: dest)
        return dest
    })
    await model.scan(path: dir.path)
    model.confirm(format: .heic)
    let midReplace = await Task.detached { waitUpTo30s(replacing) }.value
    try #require(midReplace)

    async let stopped: Void = model.stop() // what quitting the app waits for
    for _ in 0..<16 { gate.signal() }
    await stopped

    #expect(!model.running && model.isBusy) // and no new batch can start
    let finished = model.jobs.filter(\.status.isFinished), neverStarted = model.jobs.filter(\.status.isWaiting)
    #expect(finished.count + neverStarted.count == 16) // nothing cut off mid-file
    #expect(!finished.isEmpty && !neverStarted.isEmpty)
    #expect(finished.allSatisfy { $0.status.saved > 0 }) // each one held mid-replace completed its replacement
    let files = try FileManager.default.contentsOfDirectory(atPath: dir.path)
    #expect(files.filter { $0.hasSuffix(".heic") }.count == finished.count)
    #expect(files.filter { $0.hasSuffix(".png") }.count == neverStarted.count)
}

/// Blocking wait, kept out of async code (where `DispatchSemaphore.wait` is unavailable).
private func waitUpTo30s(_ semaphore: DispatchSemaphore) -> Bool {
    semaphore.wait(timeout: .now() + 30) == .success
}
