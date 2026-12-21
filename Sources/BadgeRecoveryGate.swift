import Foundation

enum BadgeRecoveryReason {
    case startup, wake, badgeAppeared, preferenceReset
}

struct BadgeRecoveryGate {
    private var lastAttempt: TimeInterval?

    mutating func begin(_ reason: BadgeRecoveryReason, at uptime: TimeInterval) -> Bool {
        // Ignore the registration our own on/off transition can generate.
        let spacing: TimeInterval = reason == .wake ? 2 : 6
        guard lastAttempt.map({ uptime - $0 >= spacing }) ?? true else { return false }
        lastAttempt = uptime
        return true
    }

    static func isAppearance(_ message: String) -> Bool {
        message.contains("Showing the menu extra") || (
            message.contains("Registered new scene:") &&
            message.contains("com.apple.accessibility.AXVisualSupportAgent") &&
            message.contains("com.apple.appkit.status-items:")
        )
    }
}
