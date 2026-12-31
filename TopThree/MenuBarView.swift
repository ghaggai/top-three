import SwiftUI

struct MenuBarView: View {
    @Environment(Store.self) private var store
    @Environment(FocusTimer.self) private var focus
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let top = store.tasks(on: store.today).filter(\.isTop)
        if top.isEmpty {
            Text("Nothing planned today")
        }
        ForEach(top) { task in
            Button {
                store.toggleDone(task)
            } label: {
                Text((task.isDone ? "✓ " : "○ ") + task.title)
            }
        }
        Divider()
        if focus.isRunning {
            Button("Pause Focus") { focus.pause() }
        }
        Button("Open Top Three") {
            openWindow(id: "main")
            NSApplication.shared.activate()
        }
        Button("Quit") { NSApplication.shared.terminate(nil) }
    }
}
