import SwiftUI
import UserNotifications

@main
struct MoiPomoshnikApp: App {
    @StateObject private var store = AppStore()
    @Environment(\.scenePhase) private var scenePhase
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .task {
                    await NotificationManager.shared.requestPermission()
                    NotificationManager.shared.refresh(schedule: store.schedule, records: store.records, bedtimeHour: store.bedtimeHour, bedtimeMinute: store.bedtimeMinute)
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .inactive || phase == .background {
                        store.saveNow()
                    }
                }
        }
    }
}
