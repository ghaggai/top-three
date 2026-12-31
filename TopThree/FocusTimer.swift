import Foundation
import Observation

@MainActor @Observable
final class FocusTimer {
    private(set) var minutes = 5
    private(set) var remaining: TimeInterval = 300
    private(set) var isRunning = false
    private(set) var taskTitle: String?

    @ObservationIgnored private var end = Date.now
    @ObservationIgnored private var ticker: Task<Void, Never>?
    var progress: Double { 1 - remaining / Double(minutes * 60) }

    var clock: String {
        let total = Int(remaining.rounded(.up))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    func choose(_ minutes: Int) {
        pause()
        self.minutes = minutes
        remaining = Double(minutes * 60)
    }

    func begin(_ title: String) {
        choose(5)
        taskTitle = title
        start()
    }

    func start() {
        guard !isRunning else { return }
        if remaining <= 0 { remaining = Double(minutes * 60) }
        end = Date.now.addingTimeInterval(remaining)
        isRunning = true
        Notifications.shared.scheduleFocusEnd(after: remaining)
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(200))
                guard let self, !Task.isCancelled else { return }
                self.tick()
            }
        }
    }

    func pause() {
        guard isRunning else { return }
        remaining = max(0, end.timeIntervalSinceNow)
        stopTicking()
        Notifications.shared.cancelFocusEnd()
    }

    func reset() {
        choose(minutes)
        taskTitle = nil
    }

    private func tick() {
        remaining = max(0, end.timeIntervalSinceNow)
        if remaining == 0 { stopTicking() }
    }

    private func stopTicking() {
        ticker?.cancel()
        ticker = nil
        isRunning = false
    }
}
