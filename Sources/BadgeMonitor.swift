import AppKit
import Foundation
import OSLog

final class BadgeMonitor {
    private static let predicate = #"(process == "MenuBarAgent" AND eventMessage CONTAINS "Registered new scene" AND eventMessage CONTAINS "AXVisualSupportAgent" AND eventMessage CONTAINS "com.apple.appkit.status-items:") OR (process == "AXVisualSupportAgent" AND eventMessage CONTAINS "Showing the menu extra")"#
    private let queue = DispatchQueue(label: "local.menu-bar-visibility.monitor", qos: .utility)
    private let log = Logger(subsystem: "local.menu-bar-visibility", category: "background")
    private var gate = BadgeRecoveryGate()
    private var lastAttemptFailed = false
    private var streamBuffer = Data()
    private var stream: Process?
    private var poll: Timer?
    private var wakeObserver: NSObjectProtocol?
    private var stopSignal: DispatchSourceSignal?

    func start() {
        startLogStream()
        let wakeCenter = NSWorkspace.shared.notificationCenter
        wakeObserver = wakeCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.schedule(.wake, after: 2)
        }
        poll = Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in
            self?.queue.async { [weak self] in
                if badgePreferenceWasReset() { self?.recover(.preferenceReset) }
            }
        }
        poll?.tolerance = 3
        schedule(.startup, after: 3)

        signal(SIGTERM, SIG_IGN)
        let stop = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        stop.setEventHandler { [weak self] in
            self?.stream?.terminate()
            // Let any in-flight visibility transition finish before exiting.
            self?.queue.sync {}
            exit(0)
        }
        stop.resume()
        stopSignal = stop
    }

    private func schedule(_ reason: BadgeRecoveryReason, after delay: TimeInterval) {
        queue.asyncAfter(deadline: .now() + delay) { [weak self] in self?.recover(reason) }
    }

    private func recover(_ reason: BadgeRecoveryReason) {
        guard gate.begin(reason, at: ProcessInfo.processInfo.systemUptime) else { return }
        do {
            try hideBadge()
            lastAttemptFailed = false
            log.notice("Saved hidden visibility (\(String(describing: reason), privacy: .public)).")
        } catch {
            if !lastAttemptFailed {
                log.error("Could not apply hidden visibility (\(String(describing: error), privacy: .public)).")
            }
            lastAttemptFailed = true
        }
    }

    private func startLogStream() {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/log")
        process.arguments = ["stream", "--style", "ndjson", "--level", "default", "--predicate", Self.predicate]
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        let reader = output.fileHandleForReading
        reader.readabilityHandler = { [weak self] handle in
            let chunk = handle.availableData
            if chunk.isEmpty { handle.readabilityHandler = nil; return }
            self?.queue.async { [weak self] in self?.handleLogChunk(chunk) }
        }
        process.terminationHandler = { [weak self] _ in
            reader.readabilityHandler = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self] in self?.startLogStream() }
        }
        do {
            try process.run()
            stream = process
        } catch {
            reader.readabilityHandler = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self] in self?.startLogStream() }
        }
    }

    private func handleLogChunk(_ chunk: Data) {
        streamBuffer.append(chunk)
        while let end = streamBuffer.firstIndex(of: 10) {
            let line = Data(streamBuffer[..<end])
            streamBuffer.removeSubrange(...end)
            if let record = try? JSONSerialization.jsonObject(with: line) as? [String: Any],
               let message = record["eventMessage"] as? String,
               BadgeRecoveryGate.isAppearance(message) {
                recover(.badgeAppeared)
            }
        }
        if streamBuffer.count > 64 * 1024 { streamBuffer.removeAll() }
    }
}
