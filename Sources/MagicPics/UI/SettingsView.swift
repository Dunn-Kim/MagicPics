import SwiftUI

/// App language. Stored as the per-app `AppleLanguages` override, the same one System Settings › General ›
/// Language & Region › Applications writes. macOS reads it at launch, so a change applies after a restart.
struct SettingsView: View {
    @State private var language = languageOverride()

    var body: some View {
        Form {
            Picker("언어", selection: $language) {
                Text("시스템 설정 따르기").tag("")
                Text(verbatim: "한국어").tag("ko")
                Text(verbatim: "English").tag("en")
            }
            .onChange(of: language) {
                if language.isEmpty {
                    UserDefaults.standard.removeObject(forKey: "AppleLanguages")
                } else {
                    UserDefaults.standard.set([language], forKey: "AppleLanguages")
                }
            }
            Text("앱을 다시 시작하면 적용됩니다.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(width: 360)
    }
}

/// This app's own override only ("" if none): a plain read would also return the system-wide language list.
private func languageOverride() -> String {
    let domain = UserDefaults.standard.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "")
    guard let first = (domain?["AppleLanguages"] as? [String])?.first,
          let code = Locale(identifier: first).language.languageCode?.identifier, ["ko", "en"].contains(code)
    else { return "" }
    return code
}
