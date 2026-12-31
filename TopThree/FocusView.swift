import SwiftUI

struct FocusView: View {
    @EnvironmentObject private var focus: FocusTimer

    var body: some View {
        Page(title: "Focus", subtitle: focus.taskTitle ?? "Five minutes is enough to begin.") {
            VStack(spacing: 28) {
                ZStack {
                    Ring(progress: focus.progress, width: 14)
                    Text(focus.clock)
                        .font(.system(size: 64, weight: .light, design: .rounded))
                        .monospacedDigit()
                }
                .frame(width: 280, height: 280)

                Picker("Length", selection: Binding(get: { focus.minutes }, set: { focus.choose($0) })) {
                    ForEach([5, 15, 25], id: \.self) { Text("\($0) min").tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 280)

                HStack {
                    Button(focus.isRunning ? "Pause" : "Start") {
                        focus.isRunning ? focus.pause() : focus.start()
                    }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.space, modifiers: [])
                    Button("Reset") { focus.reset() }
                }
                .controlSize(.large)
            }
            .frame(maxWidth: .infinity)
        }
    }
}
