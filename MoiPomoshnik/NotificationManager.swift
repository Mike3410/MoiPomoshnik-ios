import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }

    func refresh(schedule: [ScheduleItem], bedtimeHour: Int, bedtimeMinute: Int) {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { requests in
            let ids = requests.map(\.identifier).filter { $0.hasPrefix("weekly-") || $0 == "bedtime-reminder" || $0 == "game-time-check" }
            center.removePendingNotificationRequests(withIdentifiers: ids)
            for item in schedule where item.isEnabled && item.needsRating {
                for weekday in item.weekdays {
                    var comps = DateComponents()
                    comps.weekday = weekday
                    comps.hour = item.endHour
                    comps.minute = item.endMinute
                    let content = UNMutableNotificationContent()
                    content.title = item.category == .game ? "Как прошла игра? 🏒" : "Время оценить занятие"
                    content.body = item.category == .game ? "Оцени самоотдачу и запиши голы и передачи за матч." : "Как прошла задача «\(item.title)»? Открой приложение и поставь оценку от 1 до 10."
                    content.sound = .default
                    let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
                    let id = "weekly-\(item.id.uuidString)-\(weekday)"
                    center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
                }
            }
            let sleep = UNMutableNotificationContent()
            sleep.title = "Пора готовиться ко сну 🌙"
            sleep.body = "Заверши день и ложись вовремя. Восстановление — часть тренировок!"
            sleep.sound = .default
            var sleepComponents = DateComponents(); sleepComponents.hour = bedtimeHour; sleepComponents.minute = bedtimeMinute
            center.add(UNNotificationRequest(identifier: "bedtime-reminder", content: sleep, trigger: UNCalendarNotificationTrigger(dateMatching: sleepComponents, repeats: true)))

            let gameCheck = UNMutableNotificationContent()
            gameCheck.title = "Узнай время игры на выходных 🏒"
            gameCheck.body = "Уточни расписание у тренера и обнови время матча во вкладке «Расписание». После игры приложение напомнит записать оценку и статистику."
            gameCheck.sound = .default
            var gameCheckComponents = DateComponents(); gameCheckComponents.weekday = 4; gameCheckComponents.hour = 18; gameCheckComponents.minute = 0
            center.add(UNNotificationRequest(identifier: "game-time-check", content: gameCheck, trigger: UNCalendarNotificationTrigger(dateMatching: gameCheckComponents, repeats: true)))
        }
    }
}
