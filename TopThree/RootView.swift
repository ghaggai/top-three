import SwiftUI
import Observation

enum AppSection: String, CaseIterable, Identifiable {
    case day, week, habits, focus
    var id: Self { self }
    var title: String { self == .day ? "Today" : rawValue.capitalized }
    var symbol: String {
        switch self {
        case .day: "sun.max"
        case .week: "calendar"
        case .habits: "flame"
        case .focus: "timer"
        }
    }
}

@MainActor @Observable
final class Router {
    var section: AppSection = .day
    /// nil means "today", so the view follows the date past midnight.
    var day: Date?
}

struct RootView: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var store = store
        NavigationSplitView {
            List(AppSection.allCases, selection: Binding<AppSection?>(
                get: { router.section },
                set: { new in
                    guard let new else { return }
                    if new == .day { router.day = nil }
                    router.section = new
                })) { section in
                Label(section.title, systemImage: section.symbol).tag(section)
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 200)
        } detail: {
            switch router.section {
            case .day: DayView()
            case .week: WeekView()
            case .habits: HabitsView()
            case .focus: FocusView()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.refreshDay() }
        }
        .alert("Top Three", isPresented: Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.errorMessage ?? "")
        }
    }
}
