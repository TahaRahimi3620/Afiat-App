//
//  AppStore.swift
//  Afiat
//
//  State, persistence and every calculation the screens share
//

import SwiftUI
import UIKit

@MainActor
final class AppStore: ObservableObject {

    @Published var state: AppState {
        didSet { scheduleSave() }
    }

    init() {
        state = Persistence.load() ?? AppState()
    }

    // MARK: - Saving

    private var saveTask: Task<Void, Never>?

    private func scheduleSave() {
        saveTask?.cancel()
        let snapshot = state
        saveTask = Task {
            try? await Task.sleep(nanoseconds: 400_000_000)
            if Task.isCancelled { return }
            Persistence.save(snapshot)
            WidgetBridge.update(self)
        }
    }

    func saveNow() {
        saveTask?.cancel()
        Persistence.save(state)
        WidgetBridge.update(self)
    }
}

enum Persistence {
    static var url: URL {
        let manager = FileManager.default
        if let shared = manager.containerURL(forSecurityApplicationGroupIdentifier: WidgetBridge.appGroup) {
            return shared.appendingPathComponent("afiat-state.json")
        }
        let folder = manager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? manager.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("afiat-state.json")
    }

    static func load() -> AppState? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(AppState.self, from: data)
    }

    static func save(_ state: AppState) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: url, options: .atomic)
    }

    static func exportURL(_ state: AppState) -> URL? {
        guard let data = try? JSONEncoder().encode(state) else { return nil }
        let target = FileManager.default.temporaryDirectory.appendingPathComponent("afiat-backup.json")
        try? data.write(to: target, options: .atomic)
        return target
    }
}

// MARK: - Dates

extension AppStore {
    var today: String { FA.today() }

    func key(_ offset: Int) -> String { FA.add(to: today, days: offset) }

    var weekdayIndex: Int { Calendar.current.component(.weekday, from: Date()) % 7 }

    var isRestDay: Bool { state.restDays.contains(weekdayIndex) }
}

// MARK: - Body metrics

extension AppStore {
    var bodyWeight: Double {
        let keys = state.weights.keys.sorted()
        if let last = keys.last, let weight = state.weights[last], weight >= 30 { return weight }
        return 75
    }

    var bmi: Double? {
        let metres = state.profile.height / 100
        guard metres > 0.5 else { return nil }
        return bodyWeight / (metres * metres)
    }

    func bmiCategory(_ value: Double) -> String {
        if value < 18.5 { return "کم‌وزن" }
        if value < 25 { return "نرمال" }
        if value < 30 { return "اضافه‌وزن" }
        return "چاق"
    }

    var targetWeight: Double {
        if state.profile.target >= 30 { return state.profile.target }
        let metres = state.profile.height / 100
        guard metres > 0.5 else { return 0 }
        return ((22 * metres * metres) * 10).rounded() / 10
    }

    func averageWeight(from start: String, to end: String) -> Double? {
        let values = state.weights.filter { $0.key >= start && $0.key <= end }.map { $0.value }
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    var caloriesGoal: Int { state.goals.kcal > 0 ? state.goals.kcal : 2200 }

    var proteinGoal: Int {
        state.goals.protein > 0 ? state.goals.protein : Int((bodyWeight * 1.8).rounded())
    }

    var stepGoal: Int { saturate(state.goals.steps) }
}

private func saturate(_ value: Int) -> Int { value > 0 ? value : 8000 }

// MARK: - Water

extension AppStore {
    var waterToday: Int { state.water[today] ?? 0 }

    func water(_ date: String) -> Int { state.water[date] ?? 0 }

    func setWater(_ glasses: Int) {
        state.water[today] = max(0, glasses)
    }
}

// MARK: - Food

extension AppStore {
    var allFoods: [FoodRef] { Library.foods + state.customFoods }

    func totals(_ date: String) -> Macro {
        let list = state.food[date] ?? []
        return Macro(
            kcal: list.reduce(0) { $0 + $1.kcal },
            protein: list.reduce(0) { $0 + $1.protein },
            carb: list.reduce(0) { $0 + $1.carb },
            fat: list.reduce(0) { $0 + $1.fat }
        )
    }

    func addFood(_ food: FoodRef, quantity: Double, meal: String, to date: String) {
        var list = state.food[date] ?? []
        list.append(FoodEntry(meal: meal, food: food, quantity: quantity))
        state.food[date] = list
    }

    func removeFood(_ id: UUID, from date: String) {
        state.food[date] = (state.food[date] ?? []).filter { $0.id != id }
    }

    func mealDone(_ meal: String, on date: String) -> Bool {
        (state.food[date] ?? []).contains { $0.meal == meal }
    }
}

// MARK: - Training plan

extension AppStore {
    var dayIndex: Int { min(max(0, state.selectedDay), state.days.count - 1) }

    var currentDay: PlanDay {
        state.days.isEmpty ? PlanDay(name: "برنامه", exercises: []) : state.days[dayIndex]
    }

    func planDay(_ index: Int) -> PlanDay {
        let safe = min(max(0, index), state.days.count - 1)
        return state.days.isEmpty ? PlanDay() : state.days[safe]
    }

    /// Logs for a plan exercise, padded / trimmed to the plan's set count
    func sets(of exercise: Exercise, on date: String) -> [SetEntry] {
        var stored = state.sessions[date]?.logs[exercise.name] ?? []
        let target = max(1, exercise.sets)
        let fallback = FA.repsDefault(exercise.reps)
        if stored.count < target {
            while stored.count < target {
                stored.append(SetEntry(reps: stored.isEmpty ? fallback : stored[stored.count - 1].reps))
            }
        } else if stored.count > target {
            stored = Array(stored.prefix(target))
        }
        return stored
    }

    func store(sets entries: [SetEntry], for exercise: Exercise, on date: String) {
        var session = state.sessions[date] ?? Session(dayIndex: dayIndex)
        session.logs[exercise.name] = entries
        if state.sessions[date] != session {
            state.sessions[date] = session
        }
    }

    func setDone(_ done: Bool, for exercise: Exercise, on date: String) {
        var session = state.sessions[date] ?? Session(dayIndex: dayIndex)
        if done { session.done = true }
        state.sessions[date] = session
    }

    func trained(_ date: String) -> Bool {
        guard let session = state.sessions[date] else { return false }
        return session.logs.values.contains { $0.contains { $0.done } }
    }

    func lastWeight(_ exercise: String, before date: String) -> Double? {
        let keys = state.sessions.keys.filter { $0 < date }.sorted().reversed()
        for key in keys {
            guard let list = state.sessions[key]?.logs[exercise] else { continue }
            if let last = list.last(where: { $0.done && $0.weight > 0 }) { return last.weight }
        }
        return nil
    }

    func previousSet(_ exercise: String, index: Int, before date: String) -> String {
        let keys = state.sessions.keys.filter { $0 < date }.sorted().reversed()
        for key in keys {
            guard let list = state.sessions[key]?.logs[exercise], index < list.count else { continue }
            let entry = list[index]
            if entry.weight > 0 || entry.reps > 0 {
                return FA.edit(entry.weight) + "×" + FA.digits(entry.reps)
            }
        }
        return "—"
    }

    func bestWeight(_ exercise: String, before date: String) -> Double {
        var best: Double = 0
        for (key, session) in state.sessions where key < date {
            for entry in session.logs[exercise] ?? [] where entry.done {
                best = max(best, entry.weight)
            }
        }
        return best
    }

    func isRecord(_ exercise: String, weight: Double, before date: String) -> Bool {
        guard weight > 0 else { return false }
        let best = bestWeight(exercise, before: date)
        return best > 0 && weight > best
    }

    func totalSets(_ date: String) -> Int {
        let index = state.sessions[date]?.dayIndex ?? dayIndex
        let plan = planDay(index)
        return plan.exercises.reduce(0) { $0 + max(1, $1.sets) }
    }

    func doneSets(_ date: String) -> Int {
        guard let session = state.sessions[date] else { return 0 }
        return session.logs.values.reduce(0) { $0 + $1.filter { $0.done }.count }
    }

    func trainProgress(_ date: String) -> Double {
        let total = totalSets(date)
        guard total > 0 else { return 0 }
        let done = min(total, doneSets(date))
        return Double(done) / Double(total)
    }

    func streak() -> Int {
        var count = 0
        var cursor = today
        if !trained(cursor) { cursor = FA.add(to: cursor, days: -1) }
        while trained(cursor) && count < 400 {
            count += 1
            cursor = FA.add(to: cursor, days: -1)
        }
        return count
    }
}

// MARK: - Energy estimates

extension AppStore {
    /// Estimated kcal of one finished set
    func calories(of entry: SetEntry, exercise named: String) -> Int {
        guard entry.done else { return 0 }
        if Library.isCardio(named) {
            return Int((7 * bodyWeight * Double(entry.reps) / 60).rounded())
        }
        let reps = entry.reps == 0 ? 8 : entry.reps
        let volume = entry.weight * Double(reps)
        let factor = 1 + min(volume / 20000, 0.4)
        return Int((5 * bodyWeight * (2.5 / 60) * factor).rounded())
    }

    func volume(_ entries: [SetEntry], exercise named: String) -> Double {
        if Library.isCardio(named) {
            return entries.filter { $0.done }.reduce(0) { $0 + Double($1.reps) }
        }
        return entries.filter { $0.done }.reduce(0) { partial, entry in
            partial + entry.weight * Double(entry.reps == 0 ? 8 : entry.reps)
        }
    }

    func burned(_ date: String) -> Int {
        guard let session = state.sessions[date] else { return 0 }
        var total = 0
        for (name, entries) in session.logs {
            for entry in entries {
                total += calories(of: entry, exercise: name)
            }
        }
        return total
    }

    /// Burned kcal converted to fat grams
    func fatGrams(_ kcal: Int) -> Double {
        Double(kcal) * 0.5 / 9
    }

    struct Record: Identifiable {
        let id = UUID()
        let name: String
        let weight: Double
        let reps: Int
        let estimate: Double
        let date: String
    }

    func records() -> [Record] {
        var best: [String: Record] = [:]
        for (date, session) in state.sessions {
            for (name, entries) in session.logs {
                for entry in entries where entry.done && entry.weight > 0 && entry.reps > 0 {
                    let estimate = entry.weight * (1 + Double(entry.reps) / 30)
                    if let current = best[name], current.estimate >= estimate { continue }
                    best[name] = Record(name: name, weight: entry.weight, reps: entry.reps, estimate: estimate, date: date)
                }
            }
        }
        return best.values.sorted { $0.estimate > $1.estimate }
    }
}

// MARK: - Sleep

extension AppStore {
    func sleepScore(_ record: SleepRecord) -> Int {
        let goal = Int(state.goals.sleep * 60)
        let minutes = record.minutes
        guard minutes > 0 else { return 0 }

        var duration: Double
        if minutes >= goal {
            duration = max(0.8, 1 - Double(minutes - goal - 90) / 600 * (minutes > goal + 90 ? 1 : 0))
        } else {
            duration = Double(minutes) / Double(max(goal, 1))
        }
        duration = min(1, max(0, duration))

        var deep = 0.7
        var rem = 0.7
        var awake = 0.8

        if record.deep + record.rem + record.light > 0 {
            let total = Double(max(minutes, 1))
            deep = band(Double(record.deep) / total, low: 0.13, high: 0.23)
            rem = band(Double(record.rem) / total, low: 0.20, high: 0.25)
        }

        let timeInBed = max(minutes + record.awake, 1)
        let awakeRatio = Double(record.awake) / Double(timeInBed)
        awake = awakeRatio <= 0.05 ? 1 : max(0, 1 - (awakeRatio - 0.05) * 5)

        return Int((duration * 45 + deep * 20 + rem * 20 + awake * 15).rounded())
    }

    private func band(_ value: Double, low: Double, high: Double) -> Double {
        if value >= low && value <= high { return 1 }
        if value < low { return max(0, value / low) }
        return max(0.5, 1 - (value - high) * 4)
    }

    func sleepScoreText(_ score: Int) -> String {
        if score >= 85 { return "عالی" }
        if score >= 70 { return "خوب" }
        if score >= 50 { return "متوسط" }
        return "ضعیف"
    }
}

// MARK: - Medication

extension AppStore {
    struct Dose: Identifiable {
        let id: String
        let med: Medication
        let time: String
        let taken: Bool
    }

    func doses(_ date: String) -> [Dose] {
        let taken = state.medLog[date] ?? []
        var list: [Dose] = []
        for med in state.meds {
            for time in med.times {
                let key = med.id.uuidString + "@" + time
                list.append(Dose(id: key, med: med, time: time, taken: taken.contains(key)))
            }
        }
        return list.sorted { $0.time < $1.time }
    }

    func toggleDose(_ id: String, on date: String) {
        var list = state.medLog[date] ?? []
        if let index = list.firstIndex(of: id) {
            list.remove(at: index)
        } else {
            list.append(id)
        }
        state.medLog[date] = list
    }

    func adherence(_ date: String) -> Double? {
        let list = doses(date)
        guard !list.isEmpty else { return nil }
        return Double(list.filter { $0.taken }.count) / Double(list.count)
    }

    func adherence(last days: Int) -> Double? {
        var total = 0.0
        var count = 0
        for offset in 0..<days {
            if let value = adherence(FA.add(to: today, days: -offset)) {
                total += value
                count += 1
            }
        }
        return count > 0 ? total / Double(count) : nil
    }
}

// MARK: - Day score (calendar)

extension AppStore {
    func dayScore(_ date: String) -> Double? {
        var done = 0.0
        var total = 0.0

        total += 1
        if burned(date) > 0 { done += 1 }

        if let meds = adherence(date) {
            total += 1
            if meds >= 1 { done += 1 }
        }

        if water(date) > 0 {
            total += 1
            if water(date) >= state.goals.water { done += 1 }
        }

        return total > 0 ? done / total : nil
    }
}

// MARK: - Coach suggestions

enum Lines {
    static let done = [
        "{n}دمت گرم، همه حرکتا رو تموم کردی! 🔥",
        "{n}امروز حسابی ترکوندی، حقته یه استراحت حسابی 😎",
        "{n}تمرین امروز تموم شد، خودت رو تشویق کن! 👏",
        "{n}آفرین، یه روز دیگه هم پای برنامه موندی 💪",
        "{n}بدنت امشب ازت ممنونه 😄"
    ]

    static let record = [
        "{n}رکورد خودتو شکستی! 🏆 کی جلوتو می‌گیره؟",
        "وای {n}رکورد جدید زدی! 🏆 همین‌جوری ادامه بده",
        "{n}این وزنه رو تا حالا نزده بودی، ایول! 🏆"
    ]

    static let drop = [
        "{n}امروز وزنه‌ها یه کم سبک‌تر بود، اشکال نداره، فردا جبران می‌کنی 💪",
        "{n}یه روز کم‌انرژی بود؟ طبیعیه! خواب و استراحتت رو خوب کن 😉"
    ]

    static let partial = [
        "{n}یه بخشی از حرکتا رو زدی، آفرین! اگه جون داری بقیه‌اش رو هم بزن 😄"
    ]

    static let none = [
        "{n}امروز هنوز تمرین نکردی، یه سر به برنامه بزن 😄",
        "{n}وقتشه شروع کنیم! حتی یه تمرین کوتاه هم می‌ارزه 💪"
    ]

    static let dietOK = [
        "{n}امروز خیلی خوب به رژیمت پایبند بودی 👏",
        "{n}تغذیه‌ات امروز تو مسیره، همین‌طوری ادامه بده 🥗"
    ]

    static let dietOver = [
        "{n}امروز یه کم از برنامه تغذیه فاصله گرفتیم، از وعده بعدی دوباره شروع کن 😉"
    ]

    static let exerciseDone = [
        "{n}این حرکت تموم شد، آفرین! 👏",
        "{n}همه ستای این حرکت رو زدی، عالی 💪",
        "{n}حرکت کامل شد، دمت گرم 🔥"
    ]

    static let setDone = [
        "{n}یه ست دیگه زدی، ادامه بده 💪",
        "{n}ست ثبت شد، داری خوب پیش می‌ری 🔥",
        "{n}یکی دیگه از ستا تموم شد 👊"
    ]
}

private var lineCursor: [String: Int] = [:]

func say(_ lines: [String], name: String = "") -> String {
    let prefix = name.isEmpty ? "" : name + " جان، "
    let key = "\(lines.count)-\(lines.first ?? "")"
    let index = (lineCursor[key] ?? Int.random(in: 0..<lines.count))
    lineCursor[key] = (index + 1) % max(1, lines.count)
    return lines[index].replacingOccurrences(of: "{n}", with: prefix)
}

extension AppStore {
    func coachLine() -> String {
        let name = state.profile.shortName
        if let session = state.sessions[today], session.done {
            if session.prCount > 0 { return say(Lines.record, name: name) }
            if session.tone == "drop" { return say(Lines.drop, name: name) }
            return say(Lines.done, name: name)
        }
        if trainProgress(today) > 0 { return say(Lines.partial, name: name) }
        let totals = totals(today)
        if totals.kcal > 0 {
            return totals.kcal <= Double(caloriesGoal) * 1.05
                ? say(Lines.dietOK, name: name)
                : say(Lines.dietOver, name: name)
        }
        return say(Lines.none, name: name)
    }

    func dietLine() -> String? {
        let totals = totals(today)
        let goal = Double(caloriesGoal)
        if totals.kcal > goal * 1.05 { return say(Lines.dietOver, name: state.profile.shortName) }
        if totals.kcal >= goal * 0.8 { return say(Lines.dietOK, name: state.profile.shortName) }
        return nil
    }

    func setLine() -> String {
        say(Lines.setDone, name: state.profile.shortName)
    }

    func exerciseLine() -> String {
        say(Lines.exerciseDone, name: state.profile.shortName)
    }
}


// MARK: - Theme

extension AppStore {
    func palette(_ scheme: ColorScheme) -> Palette {
        Palette.make(appearance: state.mode, theme: state.theme, scheme: scheme)
    }
}

// MARK: - App info

enum AppInfo {
    static let version = "1.0.0"

    static let whatsNew = """
    👤 بخش پروفایل با عکس، نام و کارت‌های قد، وزن و سن
    🏅 ویجت رکوردها: بهترین ۱RM تخمینی هر حرکت
    🌗 حالت روشن/تاریک و پنج تم رنگی
    """
}

// MARK: - Reminders

extension AppStore {
    func sendDueReminders() {
        let now = FA.now()
        let key = "afiat.notified.\(today)"
        var sent = Set(UserDefaults.standard.stringArray(forKey: key) ?? [])

        for dose in doses(today) where !dose.taken && dose.time <= now && !sent.contains(dose.id) {
            Notify.send(body: "💊 وقت \(dose.med.name) است")
            sent.insert(dose.id)
        }

        if !sent.isEmpty {
            UserDefaults.standard.set(Array(sent), forKey: key)
        }
    }
}

// MARK: - Mood reminder helpers

extension AppStore {
    var todayMood: MoodKind? { state.mood[today]?.mood }

    func moodText(_ value: MoodKind) -> String { value.symbol + " " + value.title }
}


// MARK: - Volume helpers

extension AppStore {
    func previousVolume(of exercise: Exercise, before date: String) -> Double {
        let keys = state.sessions.keys.filter { $0 < date }.sorted().reversed()
        for key in keys {
            guard let list = state.sessions[key]?.logs[exercise.name], !list.isEmpty else { continue }
            let value = volume(list, exercise: exercise.name)
            if value > 0 { return value }
        }
        return 0
    }
}
