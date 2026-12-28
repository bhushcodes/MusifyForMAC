import SwiftUI
import UniformTypeIdentifiers

public struct SettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var container: AppContainer

    let onOpenDestination: (DetailDestination) -> Void

    @State private var proxyEnabled = false
    @State private var showLogsSheet = false
    @State private var logsText = ""

    public init(onOpenDestination: @escaping (DetailDestination) -> Void) {
        self.onOpenDestination = onOpenDestination
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("SETTINGS")
                    .font(NeoFont.display(26, weight: .bold))

                // General & Appearance
                settingsSection("GENERAL & APPEARANCE", color: NeoColor.electricYellow) {
                    NeoToggle("Launch at Login", isOn: Binding(
                        get: { container.launchAtLogin },
                        set: { container.setLaunchAtLogin($0) }
                    ))
                    HStack {
                        Text("Theme")
                            .font(NeoFont.body(13, weight: .bold))
                        Spacer()
                        NeoSegmentedControl(
                            options: [(.system, "System"), (.light, "Light"), (.dark, "Dark")],
                            selection: Binding(
                                get: { container.themeMode },
                                set: { container.setThemeMode($0) }
                            )
                        )
                    }
                }

                // Playback & Audio
                settingsSection("PLAYBACK & AUDIO", color: NeoColor.limeGreen) {
                    NeoToggle("Offline Mode", isOn: Binding(
                        get: { container.playback.offlineMode },
                        set: { val in
                            container.playback.offlineMode = val
                            Task { try? await container.settingsRepo.set("offlineMode", value: val) }
                        }
                    ))
                    NeoToggle("SponsorBlock Auto-Skip", isOn: Binding(
                        get: { container.playback.sponsorBlockEnabled },
                        set: { val in
                            container.playback.sponsorBlockEnabled = val
                            Task { try? await container.settingsRepo.set("sponsorBlockSupport", value: val) }
                        }
                    ))
                    HStack {
                        Text("Streaming Quality")
                            .font(NeoFont.body(13, weight: .bold))
                        Spacer()
                        NeoSegmentedControl(
                            options: [(.low, "Low"), (.medium, "Medium"), (.high, "High")],
                            selection: Binding(
                                get: { container.playback.audioQuality },
                                set: { val in
                                    container.playback.audioQuality = val
                                    Task { try? await container.settingsRepo.set("audioQuality", value: val.rawValue) }
                                }
                            )
                        )
                    }
                    HStack {
                        NeoButton("Open Equalizer", icon: "slider.vertical.3", color: NeoColor.skyBlue) {
                            onOpenDestination(.equalizer)
                        }
                        NeoButton("Local Network Sync", icon: "arrow.triangle.2.circlepath", color: NeoColor.lavender) {
                            onOpenDestination(.localSync)
                        }
                    }
                }

                // Music Providers
                settingsSection("MUSIC PROVIDERS", color: NeoColor.skyBlue) {
                    ForEach(container.providerManager.providerRecords) { record in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(record.name).font(NeoFont.body(14, weight: .bold))
                                Text(record.isEnabled ? "Active" : "Disabled")
                                    .font(NeoFont.mono(11, weight: .medium))
                                    .foregroundStyle(NeoColor.textSecondary(colorScheme))
                            }
                            Spacer()
                            NeoToggle("", isOn: Binding(
                                get: { record.isEnabled },
                                set: { enabled in
                                    Task { await container.providerManager.setProviderEnabled(id: record.id, enabled: enabled) }
                                }
                            ))
                        }
                    }
                }

                // Networking & Proxy
                settingsSection("NETWORKING", color: NeoColor.lavender) {
                    NeoToggle("Use Public HTTP Proxy Fallback", isOn: $proxyEnabled)
                        .onChange(of: proxyEnabled) { enabled in
                            Task {
                                await ProxyService.shared.configure(enabled: enabled)
                                if enabled { _ = await ProxyService.shared.refreshProxyList() }
                            }
                        }
                }

                // Backup, Privacy & Advanced
                settingsSection("DATA, BACKUP & ADVANCED", color: NeoColor.coral) {
                    HStack(spacing: 10) {
                        NeoButton("Backup Database", icon: "externaldrive.badge.plus", color: NeoColor.limeGreen) {
                            backupDatabase()
                        }
                        NeoButton("View Debug Logs", icon: "doc.text.magnifyingglass", color: NeoColor.white) {
                            Task {
                                logsText = await AppLogger.shared.exportLogsText()
                                showLogsSheet = true
                            }
                        }
                        NeoButton("Reset All Data", icon: "exclamationmark.triangle", color: NeoColor.coral) {
                            try? container.dbManager.resetAllData()
                            container.showToast("Database reset")
                        }
                    }
                }
            }
            .padding(24)
        }
        .background(NeoColor.background(colorScheme))
        .sheet(isPresented: $showLogsSheet) {
            NeoDialog(title: "Debug Logs", onClose: { showLogsSheet = false }) {
                VStack(alignment: .leading, spacing: 10) {
                    ScrollView {
                        Text(logsText.isEmpty ? "No logs recorded yet." : logsText)
                            .font(NeoFont.mono(11, weight: .medium))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: 260)
                    NeoButton("Copy Logs", icon: "doc.on.doc", color: NeoColor.electricYellow) {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(logsText, forType: .string)
                        container.showToast("Logs copied to clipboard")
                    }
                }
            }
            .padding(20)
        }
    }

    private func settingsSection<Content: View>(_ title: String, color: Color, @ViewBuilder content: () -> Content) -> some View {
        NeoCard(borderWidth: 2, shadowOffset: 4, padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(NeoFont.technical(12, weight: .bold))
                    .foregroundStyle(NeoColor.black)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(color)
                    .overlay(Rectangle().stroke(NeoColor.black, lineWidth: 1.5))
                content()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func backupDatabase() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "musify-backup.sqlite"
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try container.dbManager.backup(to: url)
                container.showToast("Backup saved to \(url.lastPathComponent)")
            } catch {
                container.showToast("Backup failed: \(error.localizedDescription)")
            }
        }
    }
}

public struct AboutView: View {
    @Environment(\.colorScheme) private var colorScheme

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                NeoCard(backgroundColor: NeoColor.electricYellow, borderWidth: 3, shadowOffset: 6, padding: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("MusifyForMAC")
                            .font(NeoFont.display(28, weight: .bold))
                            .foregroundStyle(NeoColor.black)
                        Text("Native Swift 6 + SwiftUI + AVFoundation + GRDB • Neobrutalism Edition")
                            .font(NeoFont.mono(12, weight: .bold))
                            .foregroundStyle(NeoColor.black.opacity(0.8))
                        Text("Inspired by and feature-aligned with github.com/gokadzev/Musify (GPL-3.0)")
                            .font(NeoFont.body(13, weight: .medium))
                            .foregroundStyle(NeoColor.black)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                NeoCard(borderWidth: 2, shadowOffset: 4, padding: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("LINKS & SUPPORT").font(NeoFont.technical(12, weight: .bold))
                        HStack(spacing: 10) {
                            NeoButton("Official Website", icon: "globe", color: NeoColor.skyBlue) {
                                if let url = URL(string: "https://bhushcodes.github.io/musifyformacwebsite/") {
                                    NSWorkspace.shared.open(url)
                                }
                            }
                            NeoButton("Instagram @bhushverse", icon: "camera.fill", color: NeoColor.coral) {
                                if let url = URL(string: "https://instagram.com/bhushverse") {
                                    NSWorkspace.shared.open(url)
                                }
                            }
                            NeoButton("Support (OnlyChai)", icon: "cup.and.saucer.fill", color: NeoColor.electricYellow) {
                                if let url = URL(string: "https://onlychai.neocities.org/support?name=Bhushan%20Pawar&upi=7219678798%40yespop#") {
                                    NSWorkspace.shared.open(url)
                                }
                            }
                            NeoButton("GitHub @bhushcodes", icon: "chevron.left.forwardslash.chevron.right", color: NeoColor.limeGreen) {
                                if let url = URL(string: "https://github.com/bhushcodes/MusifyForMAC") {
                                    NSWorkspace.shared.open(url)
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                NeoCard(borderWidth: 2, shadowOffset: 4, padding: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("KEYBOARD SHORTCUTS").font(NeoFont.technical(12, weight: .bold))
                        shortcutRow("Space", "Play / Pause")
                        shortcutRow("Cmd + F / Cmd + L", "Focus Search")
                        shortcutRow("Cmd + O", "Import Local Music")
                        shortcutRow("Cmd + N", "New Playlist")
                        shortcutRow("Cmd + ,", "Settings")
                        shortcutRow("Cmd + Left / Right", "Previous / Next Track")
                        shortcutRow("Cmd + Shift + M", "Toggle Mini-Player")
                        shortcutRow("Escape", "Close Overlay")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(24)
        }
        .background(NeoColor.background(colorScheme))
    }

    private func shortcutRow(_ keys: String, _ desc: String) -> some View {
        HStack {
            Text(keys)
                .font(NeoFont.mono(12, weight: .bold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(NeoColor.skyBlue)
                .foregroundStyle(NeoColor.black)
                .overlay(Rectangle().stroke(NeoColor.black, lineWidth: 1.5))
            Text(desc)
                .font(NeoFont.body(13, weight: .medium))
            Spacer()
        }
    }
}
