import SwiftUI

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

@MainActor
final class Router: ObservableObject {
    @Published var section: AppSection = .day
    /// nil means "today", so the view follows the date past midnight.
    @Published var day: Date?
}

struct RootView: View {
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var router: Router

    var body: some View {
        NavigationView {
            List(AppSection.allCases, selection: Binding<AppSection?>(
                get: { router.section },
                set: { new in
                    guard let new else { return }
                    if new == .day { router.day = nil }
                    router.section = new
                })) { section in
                Label(section.title, systemImage: section.symbol).tag(section)
            }
            .listStyle(.sidebar)
            .frame(minWidth: 180, idealWidth: 200)

            Group {
                switch router.section {
                case .day: DayView()
                case .week: WeekView()
                case .habits: HabitsView()
                case .focus: FocusView()
                }
            }
            .frame(minWidth: 580, maxWidth: .infinity, maxHeight: .infinity)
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
