import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let settings = Settings()
    lazy var model = ViewerModel(settings: settings)

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.async {
            guard let window = NSApp.windows.first else { return }
            let size = NSSize(width: 960, height: 720)
            window.contentAspectRatio = size
            window.setContentSize(size)
            window.center()
        }
        model.start()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationWillTerminate(_ notification: Notification) { model.stop() }
}

struct MobircamApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        Window("mobircam", id: "main") {
            ContentView(model: delegate.model, settings: delegate.settings)
        }
        .windowStyle(.hiddenTitleBar)
        .commands { AppCommands(model: delegate.model, settings: delegate.settings) }
    }
}
