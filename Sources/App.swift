import AppKit
import ServiceManagement
import SwiftUI

struct QuietBadgeApp: App {
    var body: some Scene {
        Window("QuietBadge", id: "quietbadge") {
            QuietBadgeView()
        }
        .windowResizability(.contentSize)
    }
}

private struct QuietBadgeView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var status = SMAppService.Status.notRegistered
    @State private var message = ""
    @State private var busy = false
    @State private var needsAccess = false

    private let agent = SMAppService.agent(plistName: loginAgentPlistName)
    private var legacyAgentExists: Bool {
        let path = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/local.menu-bar-visibility.plist").path
        return FileManager.default.fileExists(atPath: path)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("QuietBadge").font(.title2.bold())
            Text("Hide the System & App Protection Override badge without changing app permissions.")
                .foregroundStyle(.secondary)
            Button(busy ? "Saving…" : "Hide Badge Now", action: hide)
                .buttonStyle(.borderedProminent)
                .disabled(busy)
            if needsAccess {
                Button("Allow Access to Menu Bar Settings…", action: choosePreferences)
                    .disabled(busy)
            }
            Divider()
            Toggle("Keep Badge Hidden in Background", isOn: Binding(get: {
                status == .enabled || status == .requiresApproval
            }, set: setLogin))
            Text("Runs when this window is closed and starts at login. Turn this off to stop it.")
                .font(.callout).foregroundStyle(.secondary)
            if status == .requiresApproval {
                Text("Approve QuietBadge in Login Items & Extensions to run it in the background.")
                Button("Open Login Items & Extensions") { SMAppService.openSystemSettingsLoginItems() }
            }
            if !message.isEmpty {
                Text(message).font(.callout).foregroundStyle(.secondary)
            }
        }
        .frame(width: 350)
        .padding(24)
        .onAppear { status = agent.status }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { status = agent.status }
        }
    }

    private func hide() {
        guard !busy else { return }
        busy = true
        message = ""
        Task {
            defer { busy = false }
            do {
                try await Task.detached { try hideBadge() }.value
                needsAccess = false
                message = "Saved. If the badge stays visible, this macOS version may not honor the setting."
            } catch VisibilityError.unknownFormat {
                message = "QuietBadge does not recognize this version’s menu bar settings."
            } catch {
                needsAccess = true
                message = "QuietBadge could not save the menu bar settings. You can grant access below."
            }
        }
    }

    private func choosePreferences() {
        let panel = NSOpenPanel()
        panel.directoryURL = preferencesFolder
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = false
        panel.prompt = "Allow"
        panel.message = "Select only the Preferences folder shown here."
        guard panel.runModal() == .OK, let folder = panel.url else { return }
        do {
            try rememberAccess(to: folder)
            hide()
        } catch {
            message = "Could not save access. Choose the Control Center Preferences folder shown in the picker."
        }
    }

    private func setLogin(_ enabled: Bool) {
        do {
            if enabled {
                guard !legacyAgentExists else {
                    message = "An older QuietBadge login item is installed. Remove it before enabling this one."
                    return
                }
                try agent.register()
            } else {
                try agent.unregister()
            }
            message = ""
        } catch {
            message = "Could not change the login item. Check Login Items & Extensions in System Settings."
        }
        status = agent.status
    }
}
