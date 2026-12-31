import Foundation
import Combine

@MainActor
final class FocusTimer: ObservableObject {
    @Published private(set) var minutes = 5
    @Published private(set) var remaining: TimeInterval = 300
    @Published private(set) var isRunning = false
    @Published private(set) var taskTitle: String?

    private var end = Date.now
    private var ticker: Task<Void, Never>?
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
                try? await Task.sleep(nanoseconds: 200_000_000)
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
