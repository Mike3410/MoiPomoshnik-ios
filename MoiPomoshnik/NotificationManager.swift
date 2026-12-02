import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }

    func scheduleReturnReminder() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["return-reminder"])
        let content = UNMutableNotificationContent()
        content.title = "Твой хоккеист ждёт тебя 🏒"
        content.body = "Загляни в «Мой помощник», выполни задачи и прокачай своего игрока!"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 24 * 60 * 60, repeats: false)
        center.add(UNNotificationRequest(identifier: "return-reminder", content: content, trigger: trigger))
    }

    func scheduleTaskNotifications(_ tasks: [TaskItem]) {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { requests in
            let ids = requests.map(\.identifier).filter { $0.hasPrefix("task-") }
            center.removePendingNotificationRequests(withIdentifiers: ids)
            for task in tasks where !task.isDone && task.dueDate > Date() {
                let content = UNMutableNotificationContent()
                content.title = "Напоминание: \(task.category.rawValue)"
                content.body = task.title
                content.sound = .default
                let comps = Calendar.current.dateComponents([.year,.month,.day,.hour,.minute], from: task.dueDate)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                let request = UNNotificationRequest(identifier: "task-\(task.id.uuidString)", content: content, trigger: trigger)
                center.add(request)
            }
        }
    }
}
