import CoreFoundation
import Foundation
import OSLog

let version = ProcessInfo.processInfo.operatingSystemVersion
let log = Logger(subsystem: "local.menu-bar-visibility", category: "login")
let key = "trackedApplications" as CFString
let domain = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Group Containers/group.com.apple.controlcenter/Library/Preferences/group.com.apple.controlcenter").path as CFString

func setAllowed(_ allowed: Bool) throws {
    guard CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost),
          let original = CFPreferencesCopyValue(key, domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) as? Data else {
        throw VisibilityError.unavailable
    }
    let next = try updated(original, allowed: allowed)
    CFPreferencesSetValue(key, next as CFData, domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    guard CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) else {
        throw VisibilityError.writeFailed
    }
}

func saveHiddenStatusItem() throws {
    let statusKey = "NSStatusItem VisibleCC Item-0" as CFString
    for host in [kCFPreferencesAnyHost, kCFPreferencesCurrentHost] {
        CFPreferencesSetValue(statusKey, kCFBooleanFalse, indicator as CFString, kCFPreferencesCurrentUser, host)
        guard CFPreferencesSynchronize(indicator as CFString, kCFPreferencesCurrentUser, host) else {
            throw VisibilityError.writeFailed
        }
    }
}

if version.majorVersion == 27 && version.minorVersion >= 3 {
    // Give the menu bar time to register its items after login.
    Thread.sleep(forTimeInterval: 15)
    do {
        try saveHiddenStatusItem()
        try setAllowed(true)
        Thread.sleep(forTimeInterval: 1.5)
    } catch {
        log.error("Could not begin the visibility transition.")
    }
    do {
        try setAllowed(false)
        log.notice("Saved the hidden menu bar visibility setting.")
    } catch {
        log.error("Could not save the hidden menu bar visibility setting.")
        exit(1)
    }
}
