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
