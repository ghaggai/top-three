import SwiftUI

@main
struct TopThreeApp: App {
    @State private var store = Store()
    @State private var focus = FocusTimer()
    @State private var router = Router()

    init() {
        Notifications.shared.activate()
    }

    var body: some Scene {
        Window("Top Three", id: "main") {
            RootView()
                .environment(store)
                .environment(focus)
                .environment(router)
                .frame(minWidth: 780, minHeight: 560)
        }
        .defaultSize(width: 980, height: 700)

        Settings {
            SettingsView().environment(store)
        }

        MenuBarExtra {
            MenuBarView()
                .environment(store)
                .environment(focus)
                .environment(router)
        } label: {
            if focus.isRunning {
                Text(focus.clock).monospacedDigit()
            } else {
                Image(systemName: "3.circle")
            }
        }
    }
}
