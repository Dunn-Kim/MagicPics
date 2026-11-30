import SwiftUI

/// Menu-bar menu: progress while the window is closed, the way back to it, settings and Quit.
struct TrayMenu: View {
    let model: BatchModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        if !model.jobs.isEmpty { Text(model.summary) }
        Button("Magic Pics 열기") {
            NSApp.setActivationPolicy(.regular) // back in the Dock first, so the window can come to the front
            openWindow(id: "main")
            NSApp.activate()
        }
        Button("설정…") {
            NSApp.activate() // without a window the app is in the background, and so would the settings be
            openSettings()
        }
        Divider()
        Button("종료") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
