import CoreFoundation
import Foundation
import ServiceManagement

let loginAgentPlistName = "local.menu-bar-visibility.login.plist"
private let key = "trackedApplications" as CFString
let preferencesFolder = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Group Containers/group.com.apple.controlcenter/Library/Preferences", isDirectory: true)
private let domain = preferencesFolder.appendingPathComponent("group.com.apple.controlcenter").path as CFString
private let bookmarkKey = "MenuBarPreferencesBookmark"

func rememberAccess(to folder: URL) throws {
    guard folder.standardizedFileURL.path == preferencesFolder.standardizedFileURL.path else {
        throw VisibilityError.unavailable
    }
    let bookmark = try folder.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
    UserDefaults.standard.set(bookmark, forKey: bookmarkKey)
}

private func readPreferences() throws -> Data {
    guard CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost),
          let original = CFPreferencesCopyValue(key, domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) as? Data else {
        throw VisibilityError.unavailable
    }
    return original
}

private func setAllowed(_ allowed: Bool) throws {
    let next = try updated(readPreferences(), allowed: allowed)
    CFPreferencesSetValue(key, next as CFData, domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    guard CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost),
          try readPreferences() == next else { throw VisibilityError.writeFailed }
}

private let statusKey = "NSStatusItem VisibleCC Item-0" as CFString
private let hostScopes = [kCFPreferencesAnyHost, kCFPreferencesCurrentHost]

func badgePreferenceWasReset() -> Bool {
    hostScopes.contains { host in
        CFPreferencesSynchronize(indicator as CFString, kCFPreferencesCurrentUser, host) &&
        CFPreferencesCopyValue(statusKey, indicator as CFString, kCFPreferencesCurrentUser, host) as? Bool == true
    }
}

private func saveHiddenStatusItem() throws {
    for host in hostScopes {
        CFPreferencesSetValue(statusKey, kCFBooleanFalse, indicator as CFString, kCFPreferencesCurrentUser, host)
        guard CFPreferencesSynchronize(indicator as CFString, kCFPreferencesCurrentUser, host) else {
            throw VisibilityError.writeFailed
        }
    }
}

func hideBadge() throws {
    var folder: URL?
    if let bookmark = UserDefaults.standard.data(forKey: bookmarkKey) {
        var stale = false
        folder = try? URL(resolvingBookmarkData: bookmark, options: [.withSecurityScope, .withoutUI],
                          relativeTo: nil, bookmarkDataIsStale: &stale)
    }
    let accessing = folder?.startAccessingSecurityScopedResource() == true
    defer { if accessing { folder?.stopAccessingSecurityScopedResource() } }

    _ = try updated(readPreferences(), allowed: false)
    try saveHiddenStatusItem()
    do {
        try setAllowed(true)
        Thread.sleep(forTimeInterval: 1.5)
    } catch {
        // If a write took effect but could not be verified, still try to leave the badge hidden.
    }
    try setAllowed(false)
}

func configureLoginAgent(_ argument: String) throws {
    let agent = SMAppService.agent(plistName: loginAgentPlistName)
    if argument == "--disable-login" || argument == "--restart-login" {
        if agent.status == .enabled || agent.status == .requiresApproval {
            try agent.unregister()
        }
    }
    if argument == "--enable-login" || argument == "--restart-login" {
        if agent.status != .enabled && agent.status != .requiresApproval {
            try agent.register()
        }
    }
    switch agent.status {
    case .enabled: print("enabled")
    case .requiresApproval: print("requires approval")
    case .notRegistered: print("not registered")
    case .notFound: print("not found")
    @unknown default: print("unknown status")
    }
}

let arguments = Array(CommandLine.arguments.dropFirst())
if arguments.count == 1, ["--enable-login", "--disable-login", "--restart-login", "--login-status"].contains(arguments[0]) {
    do {
        try configureLoginAgent(arguments[0])
    } catch {
        FileHandle.standardError.write(Data("Could not configure the background helper: \(error.localizedDescription)\n".utf8))
        exit(1)
    }
} else if arguments == ["--at-login"] {
    let monitor = BadgeMonitor()
    monitor.start()
    withExtendedLifetime(monitor) { RunLoop.main.run() }
} else {
    QuietBadgeApp.main()
}
