import Foundation

@main struct VerifyMonitor {
    static func main() {
        var gate = BadgeRecoveryGate()
        precondition(gate.begin(.startup, at: 0))
        precondition(!gate.begin(.badgeAppeared, at: 1))
        precondition(gate.begin(.badgeAppeared, at: 8))
        precondition(!gate.begin(.preferenceReset, at: 9))
        precondition(gate.begin(.wake, at: 20))
        precondition(gate.begin(.preferenceReset, at: 40))

        let bundle = "com.apple.accessibility.AXVisualSupportAgent"
        precondition(BadgeRecoveryGate.isAppearance("Registered new scene: \(bundle) com.apple.appkit.status-items: Item-0"))
        precondition(BadgeRecoveryGate.isAppearance("Showing the menu extra"))
        precondition(!BadgeRecoveryGate.isAppearance("Unregistering scene: \(bundle) com.apple.appkit.status-items: Item-0"))
        precondition(!BadgeRecoveryGate.isAppearance("Registered new scene: another.app com.apple.appkit.status-items: Item-0"))
        precondition(!BadgeRecoveryGate.isAppearance("Registered new scene: \(bundle) live activity"))
        print("PASS: startup, wake, badge appearance and preference reset recover without a self-triggered loop.")
    }
}
