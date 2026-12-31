import SwiftUI

struct HabitsView: View {
    @EnvironmentObject private var store: Store
    @State private var title = ""
    @State private var remind = false
    @State private var time = Date.now
    @State private var doomed: Habit?

    var body: some View {
        Page(title: "Habits", subtitle: "Small enough that you cannot say no.") {
            HStack {
                TextField("New habit, such as Walk 10 minutes", text: $title)
                    .textFieldStyle(.plain)
                    .font(.title3)
                    .onSubmit(add)
                Toggle("Daily reminder", isOn: $remind)
                if remind {
                    DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .fixedSize()
                }
                Button("Add", action: add)
                    .buttonStyle(.borderedProminent)
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .card()

            if store.library.habits.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "flame").font(.system(size: 40))
                    Text("No habits yet").font(.title3.bold())
                    Text("Add one above to start a streak.")
                }
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(32)
            }

            VStack(spacing: 8) {
                ForEach(store.library.habits) { habit in
                    HStack(spacing: 12) {
                        CheckButton(isOn: habit.isDone(on: store.today), label: habit.title) {
                            withAnimation(.snappy) { store.toggle(habit) }
                        }
                        VStack(alignment: .leading) {
                            Text(habit.title)
                            if let reminder = habit.reminder {
                                Text("Reminds at \(reminder.formatted(date: .omitted, time: .shortened))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Label("\(habit.streak(today: store.today)) day streak", systemImage: "flame.fill")
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(.orange)
                        Button { doomed = habit } label: { Image(systemName: "trash") }
                            .buttonStyle(.borderless)
                            .accessibilityLabel("Delete \(habit.title)")
                    }
                    .card()
                }
            }
        }
        .confirmationDialog("Delete this habit and its streak?", isPresented: Binding(
            get: { doomed != nil },
            set: { if !$0 { doomed = nil } }), presenting: doomed) { habit in
            Button("Delete", role: .destructive) { store.delete(habit) }
        }
    }

    private func add() {
        store.addHabit(title, reminder: remind ? time : nil)
        title = ""
    }
}
