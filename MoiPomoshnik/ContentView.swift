import SwiftUI

private let navy = Color(red: 0.025, green: 0.055, blue: 0.12)
private let blue = Color(red: 0.12, green: 0.48, blue: 0.98)
private let paleBlue = Color(red: 0.32, green: 0.72, blue: 1.0)

struct ContentView: View {
    @EnvironmentObject var store: AppStore
    @State private var selectedTab = 0
    @State private var editingItem: ScheduleItem?
    @State private var showingNew = false
    @State private var completionItem: ScheduleItem?

    var body: some View {
        TabView(selection: $selectedTab) {
            home.tabItem { Label("Сегодня", systemImage: "house.fill") }.tag(0)
            timetable.tabItem { Label("Расписание", systemImage: "calendar") }.tag(1)
            history.tabItem { Label("История", systemImage: "chart.bar.fill") }.tag(2)
            settings.tabItem { Label("Настройки", systemImage: "gearshape.fill") }.tag(3)
        }
        .tint(paleBlue)
        .toolbarBackground(.ultraThinMaterial, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showingNew) { ScheduleEditorView(item: nil).environmentObject(store) }
        .sheet(item: $editingItem) { item in ScheduleEditorView(item: item).environmentObject(store) }
        .sheet(item: $completionItem) { item in CompletionView(item: item).environmentObject(store) }
    }

    private var home: some View {
        NavigationStack {
            ZStack { GlassBackdrop(); ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)).uppercased()).font(.caption.weight(.bold)).tracking(1.5).foregroundStyle(paleBlue)
                            Text("Твой день. Твой прогресс.").font(.title2.bold()).foregroundStyle(.white)
                        }
                        Spacer(); Image(systemName: "hockey.puck.fill").font(.system(size: 30)).foregroundStyle(paleBlue)
                    }.padding(.top, 12)

                    HStack(spacing: 14) {
                        CharacterView(level: store.level).frame(width: 112, height: 140)
                        VStack(alignment: .leading, spacing: 9) {
                            Text("УРОВЕНЬ \(store.level)").font(.caption.bold()).tracking(1.2).foregroundStyle(paleBlue)
                            Text(store.rank).font(.title3.bold()).foregroundStyle(.white)
                            ProgressView(value: store.progress).tint(paleBlue)
                            Text("\(store.xpIntoLevel) / 150 XP до следующего уровня").font(.caption2).foregroundStyle(.white.opacity(0.65))
                            Text("Всего: \(store.totalXP) XP").font(.caption.weight(.semibold)).foregroundStyle(paleBlue)
                        }
                    }.padding(16).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24))
                    .overlay(RoundedRectangle(cornerRadius: 24).fill(LinearGradient(colors: [blue.opacity(0.20), Color.white.opacity(0.025)], startPoint: .topLeading, endPoint: .bottomTrailing))).overlay(RoundedRectangle(cornerRadius: 24).stroke(blue.opacity(0.35), lineWidth: 1))

                    HStack(spacing: 12) {
                        statCard(icon: "flame.fill", title: "Серия", value: "\(store.streak) дней", tint: .orange)
                        statCard(icon: "crown.fill", title: "Рекорд", value: "\(store.maxStreak) дней", tint: paleBlue)
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        HStack { Text("План на сегодня").font(.title3.bold()); Spacer(); Text("\(store.completedToday)/\(store.todayItems.count)").font(.subheadline.bold()).foregroundStyle(paleBlue) }
                        ProgressView(value: store.todayProgress).tint(paleBlue)
                        if store.todayItems.isEmpty {
                            emptyState("На сегодня пока нет занятий", subtitle: "Добавь повторяющееся расписание — школа, тренировки и дела.")
                        } else {
                            ForEach(store.todayItems) { item in todayRow(item) }
                        }
                    }.padding(16).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22)).overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.white.opacity(0.12), lineWidth: 1))
                    Button { showingNew = true } label: { Label("Добавить в расписание", systemImage: "plus.circle.fill").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16).background(blue, in: RoundedRectangle(cornerRadius: 17)) }.buttonStyle(.plain)
                    Text("Выполняй весь план дня, чтобы сохранить огонёк. Пропустишь хотя бы один запланированный пункт — серия начнётся заново.").font(.footnote).foregroundStyle(.white.opacity(0.5)).padding(.horizontal, 3)
                }.padding(.horizontal, 16).padding(.bottom, 28)
            }}.toolbar(.hidden, for: .navigationBar)
        }
    }

    private func todayRow(_ item: ScheduleItem) -> some View {
        let record = store.record(for: item)
        return HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2).fill(record?.completed == true ? Color.green : blue).frame(width: 4, height: 48)
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title).font(.subheadline.weight(.semibold)).foregroundStyle(.white).strikethrough(record?.completed == true)
                Text("\(item.startLabel)–\(item.endLabel) · \(item.category.rawValue)").font(.caption).foregroundStyle(.white.opacity(0.55))
                if let rating = record?.rating { Text("Оценка: \(rating)/10").font(.caption2.bold()).foregroundStyle(paleBlue) }
            }
            Spacer()
            if record?.completed == true {
                Image(systemName: "checkmark.seal.fill").font(.title2).foregroundStyle(.green)
            } else {
                Button(item.needsRating ? "Оценить" : "Готово") { completionItem = item }
                    .font(.caption.bold()).padding(.horizontal, 12).padding(.vertical, 9)
                    .background(blue.opacity(0.22), in: Capsule()).foregroundStyle(paleBlue)
            }
        }.padding(11).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.10), lineWidth: 1))
    }

    private func statCard(icon: String, title: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) { Image(systemName: icon).foregroundStyle(tint).font(.title2); Text(title).font(.caption).foregroundStyle(.white.opacity(0.55)); Text(value).font(.title3.bold()).foregroundStyle(.white) }
            .frame(maxWidth: .infinity, alignment: .leading).padding(14).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18)).overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.12), lineWidth: 1))
    }

    private var timetable: some View {
        NavigationStack {
            ZStack { GlassBackdrop(); ScrollView {
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        Image(systemName: "calendar.badge.clock").font(.title2).foregroundStyle(paleBlue)
                            .frame(width: 46, height: 46).background(blue.opacity(0.20), in: RoundedRectangle(cornerRadius: 15))
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Твой недельный план").font(.headline).foregroundStyle(.white)
                            Text("Все дела с напоминаниями в конце занятия").font(.caption).foregroundStyle(.white.opacity(0.58))
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(14).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(blue.opacity(0.28), lineWidth: 1))
                    ForEach(store.schedule.sorted { $0.startHour * 60 + $0.startMinute < $1.startHour * 60 + $1.startMinute }) { item in
                        Button { editingItem = item } label: {
                            HStack(spacing: 13) {
                                Image(systemName: item.category.symbol).font(.title2).foregroundStyle(paleBlue).frame(width: 42, height: 42).background(blue.opacity(0.18), in: RoundedRectangle(cornerRadius: 13))
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(item.title).font(.headline).foregroundStyle(.white)
                                    Text("\(item.startLabel)–\(item.endLabel) · \(item.category.rawValue)").font(.caption).foregroundStyle(.white.opacity(0.62))
                                    Text(weekdayNames(item.weekdays)).font(.caption2).foregroundStyle(paleBlue)
                                    Label(item.needsRating ? "Напоминание об оценке" : "Напоминание о выполнении", systemImage: item.needsRating ? "star.circle.fill" : "bell.badge.fill")
                                        .font(.caption2.weight(.semibold)).foregroundStyle(item.needsRating ? paleBlue : Color.cyan)
                                }
                                Spacer(); Image(systemName: "chevron.right").foregroundStyle(.white.opacity(0.35))
                            }.padding(14).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 17)).overlay(RoundedRectangle(cornerRadius: 17).stroke(Color.white.opacity(0.12), lineWidth: 1))
                        }.buttonStyle(.plain)
                    }
                    if store.schedule.isEmpty { emptyState("Расписание пустое", subtitle: "Добавь занятия, выбери дни недели и время.") }
                }.padding(16)
            }}.navigationTitle("Расписание").toolbar { ToolbarItem(placement: .topBarTrailing) { Button { showingNew = true } label: { Image(systemName: "plus") } } }
        }
    }

    private var history: some View {
        NavigationStack {
            ZStack { GlassBackdrop(); ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack { statCard(icon: "checkmark.circle.fill", title: "Завершено", value: "\(store.records.values.filter{$0.completed}.count)", tint: .green); statCard(icon: "star.fill", title: "Всего XP", value: "\(store.totalXP)", tint: paleBlue) }
                    Text("История занятий").font(.title3.bold()).padding(.top, 8)
                    if store.historyRecords().isEmpty { emptyState("История появится здесь", subtitle: "Отмечай занятия и выставляй оценки — всё будет сохраняться.") }
                    ForEach(store.historyRecords()) { record in
                        HStack(spacing: 12) {
                            Image(systemName: record.category.symbol).foregroundStyle(paleBlue).frame(width: 38, height: 38).background(blue.opacity(0.18), in: RoundedRectangle(cornerRadius: 12))
                            VStack(alignment: .leading, spacing: 4) { Text(record.title).font(.subheadline.bold()); Text("\(record.dateKey) · \(record.category.rawValue)").font(.caption).foregroundStyle(.white.opacity(0.55)); if !store.daySummary(record).isEmpty { Text(store.daySummary(record)).font(.caption).foregroundStyle(paleBlue) } }
                            Spacer(); Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                        }.padding(12).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 15)).overlay(RoundedRectangle(cornerRadius: 15).stroke(Color.white.opacity(0.10), lineWidth: 1))
                    }
                }.padding(16)
            }}.navigationTitle("Моя статистика")
        }
    }

    private var settings: some View {
        NavigationStack {
            ZStack { GlassBackdrop(); Form {
                Section("Уведомления о делах") {
                    Label("Напоминание в конце каждого занятия", systemImage: "bell.badge.fill")
                    Text("Если включена оценка — попросим оценить занятие. Если оценка не нужна — напомним отметить дело выполненным. Уведомления приходят в установленное время окончания.").font(.caption).foregroundStyle(.secondary)
                }
                Section("Напоминание об отбое") {
                    DatePicker("Время отбоя", selection: Binding(get: { Calendar.current.date(from: DateComponents(hour: store.bedtimeHour, minute: store.bedtimeMinute)) ?? Date() }, set: { store.bedtimeHour = Calendar.current.component(.hour, from: $0); store.bedtimeMinute = Calendar.current.component(.minute, from: $0) }), displayedComponents: .hourAndMinute)
                    Text("В выбранное время iPhone пришлёт уведомление, что пора заканчивать дела и ложиться спать.").font(.caption).foregroundStyle(.secondary)
                }
                Section("Как начисляется опыт") {
                    Label("За выполненное дело — XP по категории", systemImage: "checkmark.seal.fill")
                    Label("За оценку — дополнительно 3 XP за балл", systemImage: "star.fill")
                    Label("За каждый гол или ассист в матче — +25 XP", systemImage: "trophy.fill")
                }
                Section("Серия огонька") { Text("Огонёк сохраняется, только если выполнены все запланированные на день дела. Пропуск любого дела сбрасывает текущую серию. Рекорд хранится отдельно.").font(.caption).foregroundStyle(.secondary) }
            }.scrollContentBackground(.hidden)}.navigationTitle("Настройки")
        }
    }

    private func emptyState(_ title: String, subtitle: String) -> some View {
        VStack(spacing: 8) { Image(systemName: "calendar.badge.plus").font(.largeTitle).foregroundStyle(paleBlue); Text(title).font(.headline); Text(subtitle).font(.caption).foregroundStyle(.white.opacity(0.55)).multilineTextAlignment(.center) }.frame(maxWidth: .infinity).padding(24)
    }
    private func weekdayNames(_ days: [Int]) -> String {
        let names = ["Вс", "Пн", "Вт", "Ср", "Чт", "Пт", "Сб"]
        return days.sorted().map { names[($0 - 1 + 7) % 7] }.joined(separator: " · ")
    }
}

/// Deep-blue ambient background with soft light blooms behind translucent surfaces.
private struct GlassBackdrop: View {
    var body: some View {
        GeometryReader { proxy in
            ZStack {
                navy
                Circle().fill(blue.opacity(0.38)).frame(width: 300, height: 300)
                    .blur(radius: 95).offset(x: proxy.size.width * 0.42, y: -proxy.size.height * 0.34)
                Circle().fill(Color.cyan.opacity(0.20)).frame(width: 250, height: 250)
                    .blur(radius: 90).offset(x: -proxy.size.width * 0.45, y: proxy.size.height * 0.10)
                Circle().fill(Color.indigo.opacity(0.28)).frame(width: 280, height: 280)
                    .blur(radius: 100).offset(x: proxy.size.width * 0.28, y: proxy.size.height * 0.48)
                LinearGradient(colors: [.clear, navy.opacity(0.35)], startPoint: .top, endPoint: .bottom)
            }.ignoresSafeArea()
        }
    }
}

struct ScheduleEditorView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let item: ScheduleItem?
    @State private var title = ""
    @State private var category: TaskCategory = .study
    @State private var weekdays: Set<Int> = [2,3,4,5,6]
    @State private var startTime = Calendar.current.date(from: DateComponents(hour: 9, minute: 0)) ?? Date()
    @State private var endTime = Calendar.current.date(from: DateComponents(hour: 15, minute: 0)) ?? Date()
    @State private var needsRating = true

    private let dayNames: [(Int, String)] = [(2,"Пн"),(3,"Вт"),(4,"Ср"),(5,"Чт"),(6,"Пт"),(7,"Сб"),(1,"Вс")]
    init(item: ScheduleItem?) { self.item = item
        _title = State(initialValue: item?.title ?? "")
        _category = State(initialValue: item?.category ?? .study)
        _weekdays = State(initialValue: Set(item?.weekdays ?? [2,3,4,5,6]))
        _startTime = State(initialValue: Calendar.current.date(from: DateComponents(hour: item?.startHour ?? 9, minute: item?.startMinute ?? 0)) ?? Date())
        _endTime = State(initialValue: Calendar.current.date(from: DateComponents(hour: item?.endHour ?? 15, minute: item?.endMinute ?? 0)) ?? Date())
        _needsRating = State(initialValue: item?.needsRating ?? true)
    }
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label(needsRating ? "Напомнить об оценке" : "Напомнить о выполнении", systemImage: "bell.badge.fill")
                        .foregroundStyle(paleBlue)
                }
                Section("Занятие") {
                    TextField("Например, школа", text: $title)
                    Picker("Что это?", selection: $category) { ForEach(TaskCategory.allCases) { Text($0.rawValue).tag($0) } }
                    Toggle("После занятия нужна оценка", isOn: $needsRating)
                    Text(needsRating ? "В конце занятия придёт напоминание поставить оценку от 1 до 10." : "В конце занятия придёт отдельное напоминание, чтобы ты не забыл отметить дело выполненным.").font(.caption).foregroundStyle(.secondary)
                }
                Section("Дни недели") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                        ForEach(dayNames.indices, id: \.self) { index in
                            let day = dayNames[index]
                            Button { if weekdays.contains(day.0) { weekdays.remove(day.0) } else { weekdays.insert(day.0) } } label: { Text(day.1).font(.subheadline.bold()).frame(maxWidth: .infinity).padding(.vertical, 10).background(weekdays.contains(day.0) ? blue : Color.gray.opacity(0.18), in: Capsule()).foregroundStyle(.white) }.buttonStyle(.plain)
                        }
                    }
                }
                Section("Время") {
                    DatePicker("Начало", selection: $startTime, displayedComponents: .hourAndMinute)
                    DatePicker("Окончание", selection: $endTime, displayedComponents: .hourAndMinute)
                }
                if item != nil { Section { Button("Удалить занятие", role: .destructive) { if let item { store.deleteItem(item) }; dismiss() } } }
            }
            .navigationTitle(item == nil ? "Новое занятие" : "Изменить занятие")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }; ToolbarItem(placement: .confirmationAction) { Button("Сохранить") { save() }.disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || weekdays.isEmpty) } }
        }.preferredColorScheme(.dark)
    }
    private func save() {
        let s = Calendar.current.dateComponents([.hour,.minute], from: startTime)
        let e = Calendar.current.dateComponents([.hour,.minute], from: endTime)
        let value = ScheduleItem(id: item?.id ?? UUID(), title: title.trimmingCharacters(in: .whitespacesAndNewlines), category: category, weekdays: Array(weekdays), startHour: s.hour ?? 9, startMinute: s.minute ?? 0, endHour: e.hour ?? 10, endMinute: e.minute ?? 0, needsRating: needsRating, isEnabled: true)
        store.saveItem(value); dismiss()
    }
}

struct CompletionView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let item: ScheduleItem
    @State private var rating = 8.0
    @State private var goals = 0
    @State private var assists = 0
    var body: some View {
        NavigationStack {
            Form {
                Section(item.category == .game ? "Оцени игру" : "Оцени занятие") {
                    Text(item.title).font(.headline)
                    if item.needsRating {
                        HStack { Text("Самоотдача"); Spacer(); Text("\(Int(rating))/10").font(.title3.bold()).foregroundStyle(paleBlue) }
                        Slider(value: $rating, in: 1...10, step: 1).tint(paleBlue)
                        Text("Насколько продуктивно ты поработал или выложился?").font(.caption).foregroundStyle(.secondary)
                    }
                }
                if item.category == .game {
                    Section("Статистика матча") {
                        Stepper("Голы: \(goals)", value: $goals, in: 0...20)
                        Stepper("Результативные передачи: \(assists)", value: $assists, in: 0...20)
                        Text("За каждый гол и ассист начисляется дополнительно 25 XP.").font(.caption).foregroundStyle(.secondary)
                    }
                }
                Section { Button("Сохранить результат") { store.complete(item, rating: item.needsRating ? Int(rating) : nil, goals: goals, assists: assists); dismiss() }.frame(maxWidth: .infinity) }
            }.navigationTitle("Итог занятия").toolbar { ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } } }
        }.preferredColorScheme(.dark)
    }
}
