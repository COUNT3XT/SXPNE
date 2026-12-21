import SwiftUI

@main
struct SXPNEApp: App {
    @StateObject private var store = AppStore.shared
    @Environment(\.scenePhase) private var scenePhase

    init() {
        RefreshEngine.shared.registerBackgroundTask()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(Color(hex: 0x8FD0FF))
        }
        .onChange(of: scenePhase) { phase in
            if phase == .background {
                RefreshEngine.shared.schedule()
            }
            if phase == .active && store.settings.notificationsEnabled {
                NotificationService.requestAuthorization()
            }
        }
    }
}
