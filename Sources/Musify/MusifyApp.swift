import SwiftUI
import MusifyCore

@main
struct MusifyApp: App {
    @StateObject private var container: AppContainer
    @Environment(\.openWindow) private var openWindow

    init() {
        let initialized = try! AppContainer()
        _container = StateObject(wrappedValue: initialized)
        if let iconURL = Bundle.main.url(forResource: "AppIcon", withExtension: "icns") ?? Bundle.main.url(forResource: "AppIcon", withExtension: "png"),
           let iconImage = NSImage(contentsOf: iconURL) {
            NSApplication.shared.applicationIconImage = iconImage
        }
    }

    var body: some Scene {
        WindowGroup {
            MainShellView()
                .environmentObject(container)
                .frame(minWidth: 1020, minHeight: 680)
                .task {
                    await container.bootstrap()
                }
        }
        .commands {
            CommandMenu("Playback") {
                Button(container.audioEngine.state == .playing ? "Pause" : "Play") {
                    container.playback.togglePlayPause()
                }
                .keyboardShortcut(.space, modifiers: [])

                Button("Next Track") {
                    container.playback.next()
                }
                .keyboardShortcut(.rightArrow, modifiers: .command)

                Button("Previous Track") {
                    container.playback.previous()
                }
                .keyboardShortcut(.leftArrow, modifiers: .command)

                Divider()

                Button("Open Mini-Player") {
                    openWindow(id: "mini-player")
                }
                .keyboardShortcut("m", modifiers: [.command, .shift])

                Button("Close Full-Screen Player") {
                    container.showFullScreenPlayer = false
                }
                .keyboardShortcut(.escape, modifiers: [])
            }
        }

        Window("MusifyForMAC Mini Player", id: "mini-player") {
            MiniPlayerView(playback: container.playback, audioEngine: container.audioEngine)
                .frame(minWidth: 260, maxWidth: 420, minHeight: 150, maxHeight: 280)
        }
        .windowResizability(.contentSize)

        MenuBarExtra("MusifyForMAC", systemImage: "waveform") {
            MenuBarPlayerView(playback: container.playback, audioEngine: container.audioEngine)
        }
        .menuBarExtraStyle(.window)
    }
}
