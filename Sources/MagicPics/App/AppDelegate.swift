import AppKit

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
