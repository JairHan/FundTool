import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
}

@main
struct FondApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = FundStore()

    var body: some Scene {
        WindowGroup("Fond") {
            ContentView()
                .environmentObject(store)
                .frame(minWidth: 1120, minHeight: 720)
                .task {
                    await store.bootstrap()
                }
        }
        .commands {
            CommandMenu("Fund") {
                Button("Refresh Holdings") {
                    Task { await store.refreshHoldings() }
                }
                .keyboardShortcut("r", modifiers: [.command])

                Button("Refresh Realtime Data") {
                    Task { await store.refreshRealtime() }
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])
            }
        }

        Settings {
            SettingsView()
                .environmentObject(store)
        }
    }
}
