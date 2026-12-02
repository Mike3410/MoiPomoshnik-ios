import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: AppStore
    @State private var showingAdd = false
    @State private var selectedCategory: TaskCategory? = nil

    private var visibleTasks: [TaskItem] {
        store.tasks.filter { selectedCategory == nil || $0.category == selectedCategory }
            .sorted { $0.dueDate < $1.dueDate }
    }
    private var doneToday: Int {
        store.tasks.filter { Calendar.current.isDateInToday($0.dueDate) && $0.isDone }.count
    }
    private var todayCount: Int {
        store.tasks.filter { Calendar.current.isDateInToday($0.dueDate) }.count
    }

    var body: some View {
        ZStack {
            Color(red: 0.025, green: 0.04, blue: 0.08).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("МОЙ ПОМОЩНИК").font(.system(size: 12, weight: .bold, design: .rounded)).tracking(2).foregroundStyle(.cyan)
                            Text("Становись лучше каждый день").font(.title2.bold()).foregroundStyle(.white)
                        }
                        Spacer()
                        Image(systemName: "hockey.puck.fill").font(.system(size: 28)).foregroundStyle(.cyan)
                    }
                    .padding(.top, 12)

                    HStack(spacing: 14) {
                        CharacterView(level: store.level).frame(maxWidth: .infinity)
                        VStack(alignment: .leading, spacing: 10) {
                            Text("УРОВЕНЬ \(store.level)").font(.title2.bold()).foregroundStyle(.white)
                            Text(store.rank).font(.headline).foregroundStyle(.cyan)
                            ProgressView(value: store.progress).tint(.cyan)
                            Text("\(store.xpIntoLevel) / 100 XP").font(.caption.monospacedDigit()).foregroundStyle(.white.opacity(0.7))
                            Text("Всего XP: \(store.totalXP)").font(.caption).foregroundStyle(.white.opacity(0.6))
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(14).background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 24))

                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("ТВОЙ ДЕНЬ").font(.caption.bold()).tracking(1.5).foregroundStyle(.cyan)
                            Text("\(doneToday) из \(todayCount) задач выполнено").font(.title3.bold()).foregroundStyle(.white)
                        }
                        Spacer()
                        Image(systemName: "flame.fill").font(.title).foregroundStyle(.orange)
                    }
                    .padding(16).background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 20))

                    HStack {
                        Text("Мои направления").font(.title3.bold()).foregroundStyle(.white)
                        Spacer()
                        Button { showingAdd = true } label: { Label("Добавить", systemImage: "plus").font(.subheadline.bold()) }
                            .tint(.cyan)
                    }
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(TaskCategory.allCases) { category in
                            Button {
                                selectedCategory = selectedCategory == category ? nil : category
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    Image(systemName: category.symbol).font(.title2)
                                    Text(category.rawValue).font(.headline)
                                    Text("+\(category.xp) XP за задачу").font(.caption).opacity(0.7)
                                }
                                .foregroundStyle(selectedCategory == category ? Color.black : Color.white)
                                .frame(maxWidth: .infinity, minHeight: 82, alignment: .leading).padding(14)
                                .background(selectedCategory == category ? Color.cyan : Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18))
                            }.buttonStyle(.plain)
                        }
                    }

                    HStack {
                        Text(selectedCategory?.rawValue ?? "Ближайшие задачи").font(.title3.bold()).foregroundStyle(.white)
                        Spacer()
                        if selectedCategory != nil {
                            Button("Все") { selectedCategory = nil }.tint(.cyan)
                        }
                    }
                    if visibleTasks.isEmpty {
                        ContentUnavailableView("Пока нет задач", systemImage: "checklist", description: Text("Добавь тренировку, домашнее задание или важное дело."))
                            .foregroundStyle(.white)
                            .padding(.vertical, 12)
                    } else {
                        ForEach(visibleTasks) { task in
                            HStack(spacing: 12) {
                                Button { store.toggle(task) } label: {
                                    Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                                        .font(.title2).foregroundStyle(task.isDone ? .green : .cyan)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(task.title).font(.body.weight(.medium)).foregroundStyle(.white)
                                        .strikethrough(task.isDone)
                                    Text("\(task.category.rawValue) • \(task.dueDate.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.caption).foregroundStyle(.white.opacity(0.55))
                                }
                                Spacer()
                                Text("+\(task.category.xp)").font(.caption.bold()).foregroundStyle(.cyan)
                            }
                            .padding(13).background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 15))
                        }
                    }
                    Text("Совет: удерживай темп. Даже маленькая выполненная задача делает тебя сильнее.")
                        .font(.footnote).foregroundStyle(.white.opacity(0.55)).padding(.vertical, 8)
                }.padding(.horizontal, 18).padding(.bottom, 28)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showingAdd) { AddTaskView().environmentObject(store) }
    }
}

struct AddTaskView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var category: TaskCategory = .study
    @State private var date = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date()

    var body: some View {
        NavigationStack {
            Form {
                Section("Задача") {
                    TextField("Например: сделать домашнее задание", text: $title)
                    Picker("Категория", selection: $category) {
                        ForEach(TaskCategory.allCases) { Text($0.rawValue).tag($0) }
                    }
                    DatePicker("Дата и время", selection: $date, in: Date()...)
                }
                Section {
                    Label("За выполнение: +\(category.xp) XP", systemImage: "star.fill").foregroundStyle(.cyan)
                }
            }
            .navigationTitle("Новая задача")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !clean.isEmpty else { return }
                        store.add(TaskItem(title: clean, category: category, dueDate: date))
                        dismiss()
                    }.disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }.preferredColorScheme(.dark)
    }
}
