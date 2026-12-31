import SwiftUI

struct DayView: View {
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var router: Router

    var body: some View {
        let day = router.day ?? store.today
        let isToday = Calendar.current.isDate(day, inSameDayAs: store.today)
        let tasks = store.tasks(on: day)
        let top = tasks.filter(\.isTop)
        let rest = tasks.filter { !$0.isTop }
        let done = top.filter(\.isDone).count

        Page(title: isToday ? "Today" : day.formatted(.dateTime.weekday(.wide)),
             subtitle: day.formatted(.dateTime.weekday(.wide).day().month(.wide))) {
            HStack(spacing: 16) {
                Ring(progress: top.isEmpty ? 0 : Double(done) / Double(top.count))
                    .frame(width: 48, height: 48)
                VStack(alignment: .leading) {
                    Text(top.isEmpty ? "Start with one small task" : "\(done) of \(top.count) priorities done")
                        .font(.headline)
                    Text("Do these first. Everything else is a bonus.").foregroundStyle(.secondary)
                }
            }
            .card()

            AddTaskBar(day: day)

            Text("Top three").font(.title2.bold())
            VStack(spacing: 8) {
                ForEach(top) { TaskRow(task: $0).card() }
                ForEach(0..<max(0, 3 - top.count), id: \.self) { _ in
                    Text("Open slot")
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity)
                        .padding(18)
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(.quaternary, style: StrokeStyle(lineWidth: 1.5, dash: [5])))
                }
            }

            if !rest.isEmpty {
                Text("Everything else").font(.title2.bold())
                VStack(spacing: 8) { ForEach(rest) { TaskRow(task: $0).card() } }
            }

            if isToday && !store.leftovers.isEmpty {
                Text("Left over").font(.title2.bold())
                VStack(spacing: 8) {
                    ForEach(store.leftovers) { task in
                        HStack {
                            Text(task.title)
                            Spacer()
                            Button("Move to Today") { store.moveToToday(task) }
                            Button("Drop", role: .destructive) { store.delete(task) }
                        }
                        .card()
                    }
                }
            }
        }
    }
}

struct AddTaskBar: View {
    @EnvironmentObject private var store: Store
    let day: Date
    @State private var title = ""
    @State private var area = Area.work
    @State private var remind = false
    @State private var time = Date.now.addingTimeInterval(3600)

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                TextField("What needs doing?", text: $title)
                    .textFieldStyle(.plain)
                    .font(.title3)
                    .onSubmit(add)
                Button("Add", action: add)
                    .buttonStyle(.borderedProminent)
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            Divider()
            HStack {
                Picker("Area", selection: $area) {
                    ForEach(Area.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) }
                }
                .fixedSize()
                Spacer()
                Toggle("Remind me", isOn: $remind)
                if remind {
                    DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .fixedSize()
                }
            }
            if remind && time.moved(to: day) <= .now {
                Text("That time has passed, so no reminder will be sent.")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .card()
    }

    private func add() {
        store.addTask(title, area: area, day: day, reminder: remind ? time : nil)
        title = ""
    }
}

struct TaskRow: View {
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var focus: FocusTimer
    @EnvironmentObject private var router: Router
    let task: TaskItem

    var body: some View {
        HStack(spacing: 12) {
            CheckButton(isOn: task.isDone, label: task.title) {
                withAnimation(.snappy) { store.toggleDone(task) }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .strikethrough(task.isDone)
                    .foregroundStyle(task.isDone ? .secondary : .primary)
                HStack(spacing: 8) {
                    Label(task.area.title, systemImage: task.area.symbol)
                    if let reminder = task.reminder {
                        Label(reminder.formatted(date: .omitted, time: .shortened), systemImage: "bell")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer()
            if !task.isDone {
                Button("Start") {
                    focus.begin(task.title)
                    router.section = .focus
                }
                .help("Focus on this for five minutes")
            }
            Button {
                withAnimation(.snappy) { store.toggleTop(task) }
            } label: {
                Image(systemName: task.isTop ? "star.fill" : "star")
            }
            .buttonStyle(.borderless)
            .help(task.isTop ? "Remove from top three" : "Add to top three")
            .accessibilityLabel(task.isTop ? "Remove from top three" : "Add to top three")
            Button { store.delete(task) } label: { Image(systemName: "trash") }
                .buttonStyle(.borderless)
                .help("Delete")
                .accessibilityLabel("Delete \(task.title)")
        }
    }
}
