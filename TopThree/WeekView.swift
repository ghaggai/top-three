import SwiftUI

struct WeekView: View {
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var router: Router
    @State private var offset = 0

    private var days: [Date] {
        let start = Calendar.current.dateInterval(of: .weekOfYear, for: store.today)?.start ?? store.today
        return (0..<7).map { start.adding(days: offset * 7 + $0) }
    }

    var body: some View {
        Page(title: "Week",
             subtitle: "\(days[0].formatted(.dateTime.day().month())) to \(days[6].formatted(.dateTime.day().month()))") {
            HStack {
                Button { offset -= 1 } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Previous week")
                Button("This Week") { offset = 0 }.disabled(offset == 0)
                Button { offset += 1 } label: { Image(systemName: "chevron.right") }
                    .accessibilityLabel("Next week")
            }
            VStack(spacing: 8) {
                ForEach(days, id: \.self) { day in
                    Button {
                        router.day = day
                        router.section = .day
                    } label: {
                        row(day).card().contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func row(_ day: Date) -> some View {
        let tasks = store.tasks(on: day)
        let isToday = Calendar.current.isDate(day, inSameDayAs: store.today)
        return HStack(alignment: .top, spacing: 16) {
            VStack {
                Text(day.formatted(.dateTime.weekday(.abbreviated))).font(.caption.weight(.semibold))
                Text(day.formatted(.dateTime.day())).font(.title.bold())
            }
            .foregroundStyle(isToday ? Color.accentColor : .primary)
            .frame(width: 48)
            VStack(alignment: .leading, spacing: 3) {
                ForEach(tasks.filter(\.isTop)) { task in
                    Label(task.title, systemImage: task.isDone ? "checkmark.circle.fill" : "circle")
                }
                Text(tasks.isEmpty ? "Free. Click to plan." : "\(tasks.filter(\.isDone).count) of \(tasks.count) done")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
        }
    }
}
