import Foundation

/// Extended attribute on every file the app wrote, so reruns skip it. The name predates the rename to
/// Magic Pics; keep it, or files processed before would be re-encoded.
private let processedMark = "app.picpress.optimized"

func isMarkedProcessed(_ url: URL) -> Bool {
    getxattr(url.path, processedMark, nil, 0, 0, 0) >= 0
}

/// Best effort: volumes without extended attributes (some SMB shares) drop it; `minSavings` keeps reruns there safe.
func markProcessed(_ url: URL) {
    _ = setxattr(url.path, processedMark, "1", 1, 0, 0)
}
