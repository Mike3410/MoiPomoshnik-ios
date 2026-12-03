import SwiftUI
import UserNotifications

@main
struct MoiPomoshnikApp: App {
    @StateObject private var store = AppStore()
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .task {
                    await NotificationManager.shared.requestPermission()
                    NotificationManager.shared.refresh(schedule: store.schedule, bedtimeHour: store.bedtimeHour, bedtimeMinute: store.bedtimeMinute)
                }
        }
    }
}
