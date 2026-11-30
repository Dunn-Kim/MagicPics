import Foundation

/// Turns a typed or pasted path into a URL: trims whitespace and quotes, unescapes Terminal-style `\ `,
/// expands `~`. Nil if nothing exists there.
func parsePath(_ text: String) -> URL? {
    let cleaned = text
        .trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: "\"'")))
        .replacingOccurrences(of: "\\ ", with: " ")
    let url = URL(filePath: (cleaned as NSString).expandingTildeInPath)
    return FileManager.default.fileExists(atPath: url.path) ? url : nil
}
