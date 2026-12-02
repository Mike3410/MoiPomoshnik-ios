import SwiftUI

enum TaskCategory: String, CaseIterable, Codable, Identifiable {
    case training = "Тренировка"
    case study = "Учёба"
    case routine = "Режим дня"
    case personal = "Личные дела"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .training: return "figure.hockey"
        case .study: return "book.closed.fill"
        case .routine: return "clock.fill"
        case .personal: return "checkmark.circle.fill"
        }
    }
    var xp: Int { self == .training ? 30 : 20 }
}

struct TaskItem: Identifiable, Codable {
    var id = UUID()
    var title: String
    var category: TaskCategory
    var dueDate: Date
    var isDone = false
}

@MainActor
final class AppStore: ObservableObject {
    @Published var tasks: [TaskItem] = [] { didSet { save(); NotificationManager.shared.scheduleTaskNotifications(tasks) } }
    @Published var totalXP: Int = 0 { didSet { UserDefaults.standard.set(totalXP, forKey: "totalXP") } }

    init() {
        if let data = UserDefaults.standard.data(forKey: "tasks"),
           let decoded = try? JSONDecoder().decode([TaskItem].self, from: data) { tasks = decoded }
        totalXP = UserDefaults.standard.integer(forKey: "totalXP")
    }

    var level: Int { min(100, totalXP / 100 + 1) }
    var xpIntoLevel: Int { totalXP % 100 }
    var progress: Double { Double(xpIntoLevel) / 100.0 }

    var rank: String {
        switch level {
        case 1...9: return "Новичок"
        case 10...19: return "Перспективный игрок"
        case 20...34: return "Сильный хоккеист"
        case 35...49: return "Мастер льда"
        case 50...69: return "Профессионал"
        case 70...84: return "Звезда лиги"
        case 85...99: return "Легенда"
        default: return "Зал славы"
        }
    }

    var nextUpgrade: Int {
        [1,10,20,35,50,70,85,100].last(where: { $0 <= level }) ?? 1
    }

    func add(_ task: TaskItem) { tasks.append(task) }
    func toggle(_ task: TaskItem) {
        guard let i = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        if !tasks[i].isDone {
            tasks[i].isDone = true
            totalXP = min(9999, totalXP + tasks[i].category.xp)
        } else {
            tasks[i].isDone = false
            totalXP = max(0, totalXP - tasks[i].category.xp)
        }
    }
    func delete(at offsets: IndexSet) { tasks.remove(atOffsets: offsets) }
    private func save() {
        if let data = try? JSONEncoder().encode(tasks) { UserDefaults.standard.set(data, forKey: "tasks") }
    }
}
