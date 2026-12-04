import SwiftUI
import UserNotifications

// A recurring item in the weekly timetable.
enum TaskCategory: String, CaseIterable, Codable, Identifiable {
    case training = "Тренировка"
    case study = "Учёба"
    case game = "Игра"
    case routine = "Режим дня"
    case personal = "Личное дело"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .training: return "figure.hockey"
        case .study: return "book.closed.fill"
        case .game: return "trophy.fill"
        case .routine: return "clock.fill"
        case .personal: return "checkmark.circle.fill"
        }
    }
    var baseXP: Int {
        switch self { case .training: return 30; case .study: return 20; case .game: return 40; case .routine: return 15; case .personal: return 10 }
    }
}

struct ScheduleItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var category: TaskCategory
    var weekdays: [Int] // Calendar weekday: Sunday = 1
    var startHour: Int
    var startMinute: Int
    var endHour: Int
    var endMinute: Int
    var needsRating: Bool
    var isEnabled: Bool = true
    var startLabel: String { String(format: "%02d:%02d", startHour, startMinute) }
    var endLabel: String { String(format: "%02d:%02d", endHour, endMinute) }
}

private struct LegacyTask: Codable {
    var id: UUID
    var title: String
    var category: String
    var dueDate: Date
    var isDone: Bool
}

struct SessionRecord: Codable, Identifiable {
    var id: String { occurrenceKey }
    var occurrenceKey: String
    var itemID: UUID
    var dateKey: String
    var title: String
    var category: TaskCategory
    var completed: Bool
    var rating: Int?
    var goals: Int = 0
    var assists: Int = 0
    var updatedAt: Date = Date()
}

@MainActor
final class AppStore: ObservableObject {
    @Published var schedule: [ScheduleItem] = [] { didSet { persist(); refreshNotifications() } }
    @Published var records: [String: SessionRecord] = [:] { didSet { persist(); refreshNotifications() } }
    @Published var totalXP: Int = 0 { didSet { UserDefaults.standard.set(totalXP, forKey: "totalXP_v2") } }
    @Published var bedtimeHour: Int = 22 { didSet { saveBedtime(); refreshNotifications() } }
    @Published var bedtimeMinute: Int = 30 { didSet { saveBedtime(); refreshNotifications() } }
    @Published private(set) var maxStreak: Int = 0

    private let calendar = Calendar.current
    private let dateFormatter: DateFormatter = { let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian); f.dateFormat = "yyyy-MM-dd"; return f }()

    init() {
        if let data = UserDefaults.standard.data(forKey: "weeklySchedule_v2"), let value = try? JSONDecoder().decode([ScheduleItem].self, from: data) { schedule = value }
        else if let oldData = UserDefaults.standard.data(forKey: "tasks"), let oldTasks = try? JSONDecoder().decode([LegacyTask].self, from: oldData) {
            // Keep completed items from the previous version in the history archive.
            for old in oldTasks where old.isDone {
                let category: TaskCategory = old.category == "Тренировка" ? .training : old.category == "Учёба" ? .study : old.category == "Режим дня" ? .routine : .personal
                let dateKey = dateFormatter.string(from: old.dueDate)
                let key = "legacy_\(old.id.uuidString)_\(dateKey)"
                records[key] = SessionRecord(occurrenceKey: key, itemID: old.id, dateKey: dateKey, title: old.title, category: category, completed: true, rating: nil)
            }
        }
        if let data = UserDefaults.standard.data(forKey: "sessionRecords_v2"), let value = try? JSONDecoder().decode([String: SessionRecord].self, from: data) { records = value }
        let newXP = UserDefaults.standard.integer(forKey: "totalXP_v2")
        totalXP = newXP == 0 ? UserDefaults.standard.integer(forKey: "totalXP") : newXP
        bedtimeHour = UserDefaults.standard.object(forKey: "bedtimeHour_v2") as? Int ?? 22
        bedtimeMinute = UserDefaults.standard.object(forKey: "bedtimeMinute_v2") as? Int ?? 30
        maxStreak = UserDefaults.standard.integer(forKey: "maxStreak_v2")
        updateMaxStreak()
    }

    var level: Int { max(1, totalXP / 150 + 1) }
    var xpIntoLevel: Int { totalXP % 150 }
    var progress: Double { Double(xpIntoLevel) / 150.0 }
    var rank: String {
        switch level { case 1...4: return "Новичок"; case 5...9: return "Юниор"; case 10...19: return "Перспективный игрок"; case 20...34: return "Игрок ВХЛ"; case 35...54: return "Игрок КХЛ"; case 55...79: return "Игрок НХЛ"; default: return "Легенда хоккея" }
    }
    var todayItems: [ScheduleItem] { schedule.filter { $0.isEnabled && $0.weekdays.contains(calendar.component(.weekday, from: Date())) }.sorted { ($0.startHour * 60 + $0.startMinute) < ($1.startHour * 60 + $1.startMinute) } }
    var completedToday: Int { todayItems.filter { records[occurrenceKey($0, date: Date())]?.completed == true }.count }
    var todayProgress: Double { todayItems.isEmpty ? 0 : Double(completedToday) / Double(todayItems.count) }
    var streak: Int { calculateStreak() }

    func occurrenceKey(_ item: ScheduleItem, date: Date) -> String { "\(item.id.uuidString)_\(dateFormatter.string(from: date))" }
    func record(for item: ScheduleItem, date: Date = Date()) -> SessionRecord? { records[occurrenceKey(item, date: date)] }
    func saveItem(_ item: ScheduleItem) { if let i = schedule.firstIndex(where: { $0.id == item.id }) { schedule[i] = item } else { schedule.append(item) } }
    func deleteItem(_ item: ScheduleItem) { schedule.removeAll { $0.id == item.id } }

    func complete(_ item: ScheduleItem, rating: Int?, goals: Int = 0, assists: Int = 0) {
        let key = occurrenceKey(item, date: Date())
        let previous = records[key]
        if previous?.completed != true {
            let ratingXP = rating.map { $0 * 3 } ?? 0
            let gameXP = item.category == .game ? (goals + assists) * 25 : 0
            totalXP += item.category.baseXP + ratingXP + gameXP
        }
        var updatedRecords = records
        updatedRecords[key] = SessionRecord(occurrenceKey: key, itemID: item.id, dateKey: dateFormatter.string(from: Date()), title: item.title, category: item.category, completed: true, rating: rating, goals: goals, assists: assists)
        records = updatedRecords
        // Persist explicitly after replacing the dictionary. This makes the completion durable
        // immediately, even if iOS suspends the app as soon as the sheet is dismissed.
        persist()
        updateMaxStreak()
    }
    func undo(_ item: ScheduleItem) {
        let key = occurrenceKey(item, date: Date())
        if let old = records[key], old.completed {
            totalXP = max(0, totalXP - item.category.baseXP - (old.rating ?? 0) * 3 - (old.category == .game ? (old.goals + old.assists) * 25 : 0))
            var updatedRecords = records
            updatedRecords.removeValue(forKey: key)
            records = updatedRecords
            persist()
        }
    }
    func historyRecords() -> [SessionRecord] { records.values.sorted { $0.dateKey > $1.dateKey } }
    func daySummary(_ record: SessionRecord) -> String {
        var bits: [String] = []
        if let rating = record.rating { bits.append("Оценка \(rating)/10") }
        if record.category == .game { bits.append("\(record.goals) гол. · \(record.assists) ассист.") }
        return bits.joined(separator: " · ")
    }

    private func calculateStreak() -> Int {
        var count = 0
        // Current day counts only after all of today's scheduled items are completed.
        for offset in 0..<366 {
            guard let date = calendar.date(byAdding: .day, value: -offset, to: calendar.startOfDay(for: Date())) else { break }
            let dayItems = schedule.filter { $0.isEnabled && $0.weekdays.contains(calendar.component(.weekday, from: date)) }
            if dayItems.isEmpty { continue }
            let allDone = dayItems.allSatisfy { records[occurrenceKey($0, date: date)]?.completed == true }
            if allDone { count += 1 } else { if offset == 0 { continue }; break }
        }
        return count
    }
    private func updateMaxStreak() { let current = calculateStreak(); if current > maxStreak { maxStreak = current; UserDefaults.standard.set(current, forKey: "maxStreak_v2") } }
    func saveNow() {
        persist()
        UserDefaults.standard.set(totalXP, forKey: "totalXP_v2")
        saveBedtime()
        UserDefaults.standard.synchronize()
    }

    private func persist() {
        let defaults = UserDefaults.standard
        do {
            let scheduleData = try JSONEncoder().encode(schedule)
            let recordsData = try JSONEncoder().encode(records)
            defaults.set(scheduleData, forKey: "weeklySchedule_v2")
            defaults.set(recordsData, forKey: "sessionRecords_v2")
        } catch {
            // Keep the in-memory state intact; a later saveNow() will retry persistence.
            print("Не удалось сохранить данные приложения: \(error)")
        }
    }
    private func refreshNotifications() {
        NotificationManager.shared.refresh(schedule: schedule, records: records, bedtimeHour: bedtimeHour, bedtimeMinute: bedtimeMinute)
    }
    private func saveBedtime() { UserDefaults.standard.set(bedtimeHour, forKey: "bedtimeHour_v2"); UserDefaults.standard.set(bedtimeMinute, forKey: "bedtimeMinute_v2") }
}
