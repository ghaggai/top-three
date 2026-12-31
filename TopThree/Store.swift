import SwiftUI
import Observation

@MainActor @Observable
final class Store {
    private(set) var library = Library()
    private(set) var today = Date.now.startOfDay
    var errorMessage: String?

    @ObservationIgnored private let url: URL
    @ObservationIgnored private var dayObserver: NSObjectProtocol?

    init() {
        let folder = URL.applicationSupportDirectory.appending(path: "TopThree", directoryHint: .isDirectory)
        url = folder.appending(path: "library.json")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: url.path) {
                library = try JSONDecoder().decode(Library.self, from: Data(contentsOf: url))
            }
        } catch {
            // Keep the unreadable file so nothing is lost when we next save.
            let backup = folder.appending(path: "library-unreadable-\(Int(Date.now.timeIntervalSince1970)).json")
            try? FileManager.default.copyItem(at: url, to: backup)
            errorMessage = "Your saved plan could not be read. A copy was kept in \(folder.path)."
        }
        dayObserver = NotificationCenter.default.addObserver(forName: .NSCalendarDayChanged, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshDay() }
        }
        Notifications.shared.sync(library)
    }

    func refreshDay() {
        today = Date.now.startOfDay
        Notifications.shared.sync(library)
    }

    // MARK: Tasks

    func tasks(on day: Date) -> [TaskItem] {
        library.tasks.filter { Calendar.current.isDate($0.day, inSameDayAs: day) }
    }

    var leftovers: [TaskItem] {
        library.tasks.filter { !$0.isDone && $0.day < today }
    }

    func topCount(on day: Date) -> Int { tasks(on: day).filter(\.isTop).count }

    func addTask(_ title: String, area: Area, day: Date, reminder: Date?) {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let start = day.startOfDay
        change {
            $0.tasks.append(TaskItem(title: clean, area: area, day: start,
                                     isTop: topCount(on: start) < 3,
                                     reminder: reminder?.moved(to: start)))
        }
    }

    func toggleDone(_ task: TaskItem) {
        edit(task) { $0.isDone.toggle() }
    }

    func toggleTop(_ task: TaskItem) {
        if !task.isTop && topCount(on: task.day) >= 3 {
            errorMessage = "That day already has three priorities. Remove one first."
            return
        }
        edit(task) { $0.isTop.toggle() }
    }

    func moveToToday(_ task: TaskItem) {
        let day = today
        edit(task) {
            $0.day = day
            $0.isTop = false
            $0.reminder = nil
        }
    }

    func delete(_ task: TaskItem) {
        change { $0.tasks.removeAll { $0.id == task.id } }
    }

    private func edit(_ task: TaskItem, _ body: (inout TaskItem) -> Void) {
        change { library in
            guard let index = library.tasks.firstIndex(where: { $0.id == task.id }) else { return }
            body(&library.tasks[index])
        }
    }

    // MARK: Habits and settings

    func addHabit(_ title: String, reminder: Date?) {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        change { $0.habits.append(Habit(title: clean, reminder: reminder)) }
    }

    func toggle(_ habit: Habit) {
        let key = today.dayKey
        change { library in
            guard let i = library.habits.firstIndex(where: { $0.id == habit.id }) else { return }
            if library.habits[i].doneDays.remove(key) == nil {
                library.habits[i].doneDays.insert(key)
            }
        }
    }

    func delete(_ habit: Habit) {
        change { $0.habits.removeAll { $0.id == habit.id } }
    }

    func update(_ preferences: Preferences) {
        change { $0.settings = preferences }
    }

    private func change(_ body: (inout Library) -> Void) {
        body(&library)
        do {
            try JSONEncoder().encode(library).write(to: url, options: .atomic)
        } catch {
            errorMessage = "That change could not be saved: \(error.localizedDescription)"
        }
        Notifications.shared.sync(library)
    }
}
