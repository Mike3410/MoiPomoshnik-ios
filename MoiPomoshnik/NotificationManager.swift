import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }

    /// Schedules both a start-of-task reminder and an end-of-task completion/rating reminder.
    /// iOS limits pending notifications, so we keep the 60 nearest task reminders plus two
    /// recurring system reminders (bedtime and the weekly game-time check).
    func refresh(schedule: [ScheduleItem], records: [String: SessionRecord] = [:], bedtimeHour: Int, bedtimeMinute: Int) {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { requests in
            let ids = requests.map(\.identifier).filter {
                $0.hasPrefix("weekly-") || $0.hasPrefix("task-") || $0.hasPrefix("start-task-") || $0 == "bedtime-reminder" || $0 == "game-time-check"
            }
            center.removePendingNotificationRequests(withIdentifiers: ids)

            let now = Date()
            let calendar = Calendar.current
            var upcoming: [(date: Date, request: UNNotificationRequest)] = []
            let today = calendar.startOfDay(for: now)

            for item in schedule where item.isEnabled {
                let selectedDays = Set(item.weekdays)
                for offset in 0..<57 {
                    guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
                    let weekday = calendar.component(.weekday, from: day)
                    guard selectedDays.contains(weekday) else { continue }

                    let dateParts = calendar.dateComponents([.year, .month, .day], from: day)
                    let dayKey = String(format: "%04d-%02d-%02d", dateParts.year ?? 0, dateParts.month ?? 0, dateParts.day ?? 0)
                    let occurrenceKey = "\(item.id.uuidString)_\(dayKey)"
                    if records[occurrenceKey]?.completed == true { continue }

                    let compactDayKey = dayKey.replacingOccurrences(of: "-", with: "")
                    let startDate = calendar.date(bySettingHour: item.startHour, minute: item.startMinute, second: 0, of: day)
                    let endDate = calendar.date(bySettingHour: item.endHour, minute: item.endMinute, second: 0, of: day)

                    if let startDate, startDate.timeIntervalSince(now) > 60 {
                        let content = UNMutableNotificationContent()
                        content.title = "Пора начинать! 🚀"
                        content.body = "Сейчас начинается «\(item.title)». Не откладывай — приступай к делу!"
                        content.sound = .default
                        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: startDate)
                        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                        let request = UNNotificationRequest(identifier: "start-task-\(item.id.uuidString)-\(compactDayKey)", content: content, trigger: trigger)
                        upcoming.append((startDate, request))
                    }

                    if let endDate, endDate.timeIntervalSince(now) > 60 {
                        let content = UNMutableNotificationContent()
                        if item.needsRating {
                            content.title = item.category == .game ? "Как прошла игра? 🏒" : "Время оценить занятие ⭐️"
                            content.body = item.category == .game
                                ? "«\(item.title)» завершилась. Оцени самоотдачу и запиши голы и передачи."
                                : "«\(item.title)» завершилось. Открой приложение и поставь оценку от 1 до 10."
                        } else {
                            content.title = "Не забудь отметить дело ✅"
                            content.body = "Время отметить «\(item.title)». Открой «Мой помощник» и нажми «Готово», чтобы сохранить выполнение."
                        }
                        content.sound = .default
                        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: endDate)
                        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                        let request = UNNotificationRequest(identifier: "task-\(item.id.uuidString)-\(compactDayKey)", content: content, trigger: trigger)
                        upcoming.append((endDate, request))
                    }
                }
            }

            for entry in upcoming.sorted(by: { $0.date < $1.date }).prefix(60) {
                center.add(entry.request)
            }

            let sleep = UNMutableNotificationContent()
            sleep.title = "Пора готовиться ко сну 🌙"
            sleep.body = "Заверши день и ложись вовремя. Восстановление — часть тренировок!"
            sleep.sound = .default
            var sleepComponents = DateComponents()
            sleepComponents.hour = bedtimeHour
            sleepComponents.minute = bedtimeMinute
            center.add(UNNotificationRequest(identifier: "bedtime-reminder", content: sleep, trigger: UNCalendarNotificationTrigger(dateMatching: sleepComponents, repeats: true)))

            let gameCheck = UNMutableNotificationContent()
            gameCheck.title = "Узнай время игры на выходных 🏒"
            gameCheck.body = "Уточни расписание у тренера и обнови время матча во вкладке «Расписание». После игры запиши результат."
            gameCheck.sound = .default
            var gameCheckComponents = DateComponents()
            gameCheckComponents.weekday = 4
            gameCheckComponents.hour = 18
            gameCheckComponents.minute = 0
            center.add(UNNotificationRequest(identifier: "game-time-check", content: gameCheck, trigger: UNCalendarNotificationTrigger(dateMatching: gameCheckComponents, repeats: true)))
        }
    }
}
