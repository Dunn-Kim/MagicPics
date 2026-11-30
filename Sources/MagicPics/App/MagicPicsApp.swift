import SwiftUI

@main
struct MagicPicsApp: App {
    @NSApplicationDelegateAdaptor private var app: AppDelegate

    var body: some Scene {
        Window("Magic Pics", id: "main") { ContentView(model: app.model) }
        // Closing the window leaves the app here, still working; ⌘Q or this menu's Quit ends it.
        MenuBarExtra("Magic Pics", systemImage: "photo.on.rectangle.angled") { TrayMenu(model: app.model) }
        Settings { SettingsView() }
    }
}

/// Owns the batch so it outlives the window, and lets the files being worked on finish before quitting.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = BatchModel()
    private var quitting = false

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard model.running else { return .terminateNow }
        guard !quitting else { return .terminateCancel } // a second ⌘Q: the first is already waiting
        quitting = true
        Task {
            await model.stop()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
