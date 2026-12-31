import SwiftUI

struct SettingsView: View {
    @Environment(Store.self) private var store
    @State private var denied = false

    var body: some View {
        Form {
            Toggle("Morning planning nudge", isOn: Binding(
                get: { store.library.settings.morningEnabled },
                set: { on in
                    var new = store.library.settings
                    new.morningEnabled = on
                    store.update(new)
                }))
            DatePicker("Time", selection: Binding(
                get: {
                    let minutes = store.library.settings.morningMinutes
                    return Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
                },
                set: { date in
                    let time = Calendar.current.dateComponents([.hour, .minute], from: date)
                    var new = store.library.settings
                    new.morningMinutes = (time.hour ?? 8) * 60 + (time.minute ?? 0)
                    store.update(new)
                }), displayedComponents: .hourAndMinute)
            .disabled(!store.library.settings.morningEnabled)
            if denied {
                Text("Notifications are off. Turn them on in System Settings, Notifications, Top Three.")
                    .foregroundStyle(.orange)
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
        .task { denied = await Notifications.shared.isDenied() }
    }
}
