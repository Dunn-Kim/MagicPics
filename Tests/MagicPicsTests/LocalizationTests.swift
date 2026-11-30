import Foundation
import Testing

/// Korean is the source language: every Korean literal in Sources/ is a lookup key and needs an English entry
/// with the same placeholders. `Text(verbatim:)` literals are never looked up.
@Test func everyKoreanStringHasAnEnglishTranslation() throws {
    let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    let table = root.appending(path: "Localization/en.lproj/Localizable.strings")
    let english = try #require(NSDictionary(contentsOf: table) as? [String: String])
    let placeholder = /%(lld|@)/
    for (key, value) in english {
        #expect(key.matches(of: placeholder).map(\.output.1) == value.matches(of: placeholder).map(\.output.1), "\(key)")
    }
    let keys = Set(english.keys.map { $0.replacing(placeholder, with: "%") })

    let sources = try #require(FileManager.default.enumerator(at: root.appending(path: "Sources"), includingPropertiesForKeys: nil))
    var checked = 0
    for case let file as URL in sources where file.pathExtension == "swift" {
        let code = try String(contentsOf: file, encoding: .utf8)
        for literal in code.matches(of: /(verbatim:\s*)?"((?:[^"\\\n]|\\.)*)"/) where literal.output.1 == nil {
            let text = String(literal.output.2)
            guard text.contains(/\p{Script=Hangul}/) else { continue }
            let key = text.replacing(/\\\((?:[^()]|\([^()]*\))*\)/, with: "%") // "\(n)개" → "%개"
            #expect(keys.contains(key), "not in en.lproj: \(key) (\(file.lastPathComponent))")
            checked += 1
        }
    }
    #expect(checked > 20) // the scan itself still finds the strings
}
