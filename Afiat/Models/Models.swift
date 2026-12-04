//
//  Models.swift
//  Afiat
//
//  Every value the app stores
//

import Foundation

// MARK: - Widgets

enum WidgetKind: String, Codable, CaseIterable, Identifiable, Hashable {
    case water, bmi, weight, train, kcal, protein, burned, sleep, steps, records, streak, meds

    var id: String { rawValue }

    var isWide: Bool {
        switch self {
        case .water, .train, .meds: return true
        default: return false
        }
    }

    var title: String {
        switch self {
        case .water: return "آب امروز"
        case .bmi: return "BMI"
        case .weight: return "وزن"
        case .train: return "برنامه تمرین"
        case .kcal: return "کالری"
        case .protein: return "پروتئین"
        case .burned: return "سوخته امروز"
        case .sleep: return "خواب"
        case .steps: return "قدم"
        case .records: return "رکوردها"
        case .streak: return "رکورد پیاپی"
        case .meds: return "داروی امروز"
        }
    }
}

// MARK: - Profile

struct Profile: Codable, Equatable {
    var firstName = ""
    var lastName = ""
    var height: Double = 178
    var age: Int = 25
    var isMale = true
    var waist: Double = 0
    var target: Double = 0
    var photo: Data = Data()

    var fullName: String {
        let name = "\(firstName) \(lastName)".trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? "کاربر" : name
    }

    var shortName: String {
        let name = firstName.trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? "" : name
    }

    init() {}

    private enum CodingKeys: String, CodingKey {
        case firstName, lastName, height, age, isMale, waist, target, photo
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        firstName = container.value(CodingKeys.firstName, "")
        lastName = container.value(CodingKeys.lastName, "")
        height = container.value(CodingKeys.height, 178)
        age = container.value(CodingKeys.age, 25)
        isMale = container.value(CodingKeys.isMale, true)
        waist = container.value(CodingKeys.waist, 0)
        target = container.value(CodingKeys.target, 0)
        photo = container.value(CodingKeys.photo, Data())
    }
}

// MARK: - Goals

struct Goals: Codable, Equatable {
    var water = 8
    var glassML = 250
    var sleep: Double = 8
    var kcal = 0
    var protein = 0
    var steps = 8000

    init() {}

    private enum CodingKeys: String, CodingKey {
        case water, glassML, sleep, kcal, protein, steps
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        water = container.value(CodingKeys.water, 8)
        glassML = container.value(CodingKeys.glassML, 250)
        sleep = container.value(CodingKeys.sleep, 8)
        kcal = container.value(CodingKeys.kcal, 0)
        protein = container.value(CodingKeys.protein, 0)
        steps = container.value(CodingKeys.steps, 8000)
    }
}

// MARK: - Training plan

struct Exercise: Codable, Equatable, Identifiable {
    var id = UUID()
    var name = ""
    var sets = 3
    var reps = "10"

    init() {}

    init(name: String, sets: Int = 3, reps: String = "10") {
        self.name = name
        self.sets = sets
        self.reps = reps
    }

    private enum CodingKeys: String, CodingKey { case id, name, sets, reps }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.value(CodingKeys.id, UUID())
        name = container.value(CodingKeys.name, "")
        sets = container.value(CodingKeys.sets, 3)
        reps = container.value(CodingKeys.reps, "10")
    }

    var isTimeBased: Bool { FA.repsDefault(reps) > 30 || reps.contains("ثانیه") }
}

struct PlanDay: Codable, Equatable, Identifiable {
    var id = UUID()
    var name = ""
    var exercises: [Exercise] = []

    init() {}

    init(name: String, exercises: [Exercise]) {
        self.name = name
        self.exercises = exercises
    }

    private enum CodingKeys: String, CodingKey { case id, name, exercises }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.value(CodingKeys.id, UUID())
        name = container.value(CodingKeys.name, "")
        exercises = container.value(CodingKeys.exercises, [])
    }

    var chipTitle: String {
        if let range = name.range(of: "·") {
            let head = String(name[..<range.lowerBound]).trimmingCharacters(in: .whitespaces)
            return head.isEmpty ? name : head
        }
        return name
    }

    var chipSubtitle: String {
        if let range = name.range(of: "·") {
            let tail = String(name[range.upperBound...]).trimmingCharacters(in: .whitespaces)
            if !tail.isEmpty { return tail }
        }
        return exercises.isEmpty ? "بدون حرکت" : "\(FA.digits(exercises.count)) حرکت"
    }
}

// MARK: - Session log

struct SetEntry: Codable, Equatable, Hashable {
    var weight: Double = 0
    var reps: Int = 0
    var done = false

    init(weight: Double = 0, reps: Int = 0, done: Bool = false) {
        self.weight = weight
        self.reps = reps
        self.done = done
    }

    private enum CodingKeys: String, CodingKey { case weight, reps, done }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        weight = container.value(CodingKeys.weight, 0)
        reps = container.value(CodingKeys.reps, 0)
        done = container.value(CodingKeys.done, false)
    }
}

struct Session: Codable, Equatable {
    var dayIndex = 0
    var logs: [String: [SetEntry]] = [:]
    var done = false
    var tone = ""
    var prCount = 0

    init(dayIndex: Int = 0) {
        self.dayIndex = dayIndex
    }

    private enum CodingKeys: String, CodingKey { case dayIndex, logs, done, tone, prCount }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        dayIndex = container.value(CodingKeys.dayIndex, 0)
        logs = container.value(CodingKeys.logs, [:])
        done = container.value(CodingKeys.done, false)
        tone = container.value(CodingKeys.tone, "")
        prCount = container.value(CodingKeys.prCount, 0)
    }
}

// MARK: - Food

struct Macro: Equatable {
    var kcal: Double = 0
    var protein: Double = 0
    var carb: Double = 0
    var fat: Double = 0
}

struct FoodRef: Codable, Hashable, Identifiable {
    var id: String { name + "|" + unit }
    var name: String
    var unit: String
    var kcal: Double
    var protein: Double
    var carb: Double
    var fat: Double
    var isCustom = false

    init(name: String, unit: String, kcal: Double, protein: Double, carb: Double, fat: Double, isCustom: Bool = false) {
        self.name = name
        self.unit = unit
        self.kcal = kcal
        self.protein = protein
        self.carb = carb
        self.fat = fat
        self.isCustom = isCustom
    }

    private enum CodingKeys: String, CodingKey { case name, unit, kcal, protein, carb, fat, isCustom }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = container.value(CodingKeys.name, "")
        unit = container.value(CodingKeys.unit, "۱ واحد")
        kcal = container.value(CodingKeys.kcal, 0)
        protein = container.value(CodingKeys.protein, 0)
        carb = container.value(CodingKeys.carb, 0)
        fat = container.value(CodingKeys.fat, 0)
        isCustom = container.value(CodingKeys.isCustom, false)
    }
}

struct FoodEntry: Codable, Equatable, Identifiable {
    var id = UUID()
    var meal = "صبحانه"
    var name = ""
    var quantity: Double = 1
    var kcal: Double = 0
    var protein: Double = 0
    var carb: Double = 0
    var fat: Double = 0

    init() {}

    init(meal: String, food: FoodRef, quantity: Double) {
        self.meal = meal
        self.name = food.name
        self.quantity = quantity
        self.kcal = food.kcal * quantity
        self.protein = food.protein * quantity
        self.carb = food.carb * quantity
        self.fat = food.fat * quantity
    }

    private enum CodingKeys: String, CodingKey { case id, meal, name, quantity, kcal, protein, carb, fat }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.value(CodingKeys.id, UUID())
        meal = container.value(CodingKeys.meal, "صبحانه")
        name = container.value(CodingKeys.name, "")
        quantity = container.value(CodingKeys.quantity, 1)
        kcal = container.value(CodingKeys.kcal, 0)
        protein = container.value(CodingKeys.protein, 0)
        carb = container.value(CodingKeys.carb, 0)
        fat = container.value(CodingKeys.fat, 0)
    }
}

struct PresetItem: Codable, Equatable {
    var name = ""
    var quantity: Double = 1

    init(name: String, quantity: Double) {
        self.name = name
        self.quantity = quantity
    }

    private enum CodingKeys: String, CodingKey { case name, quantity }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = container.value(CodingKeys.name, "")
        quantity = container.value(CodingKeys.quantity, 1)
    }
}

struct MealPreset: Codable, Equatable, Identifiable {
    var id = UUID()
    var name = ""
    var meal = "صبحانه"
    var items: [PresetItem] = []

    init() {}

    init(name: String, meal: String, items: [PresetItem]) {
        self.name = name
        self.meal = meal
        self.items = items
    }

    private enum CodingKeys: String, CodingKey { case id, name, meal, items }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.value(CodingKeys.id, UUID())
        name = container.value(CodingKeys.name, "")
        meal = container.value(CodingKeys.meal, "صبحانه")
        items = container.value(CodingKeys.items, [])
    }
}

// MARK: - Sleep & mood

struct SleepRecord: Codable, Equatable {
    var minutes = 0
    var deep = 0
    var rem = 0
    var light = 0
    var awake = 0
    var score = 0

    init() {}

    init(minutes: Int, deep: Int, rem: Int, light: Int, awake: Int, score: Int) {
        self.minutes = minutes
        self.deep = deep
        self.rem = rem
        self.light = light
        self.awake = awake
        self.score = score
    }

    private enum CodingKeys: String, CodingKey { case minutes, deep, rem, light, awake, score }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        minutes = container.value(CodingKeys.minutes, 0)
        deep = container.value(CodingKeys.deep, 0)
        rem = container.value(CodingKeys.rem, 0)
        light = container.value(CodingKeys.light, 0)
        awake = container.value(CodingKeys.awake, 0)
        score = container.value(CodingKeys.score, 0)
    }

    var stages: Int { deep + rem + light + awake }
}

enum MoodKind: String, Codable, CaseIterable, Identifiable {
    case good, ok, tired

    var id: String { rawValue }

    var title: String {
        switch self {
        case .good: return "خوب"
        case .ok: return "معمولی"
        case .tired: return "خسته"
        }
    }

    var symbol: String {
        switch self {
        case .good: return "😊"
        case .ok: return "😐"
        case .tired: return "😴"
        }
    }
}

struct MoodEntry: Codable, Equatable {
    var mood: MoodKind = .ok
    var note = ""

    init() {}

    init(mood: MoodKind, note: String) {
        self.mood = mood
        self.note = note
    }

    private enum CodingKeys: String, CodingKey { case mood, note }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        mood = container.value(CodingKeys.mood, .ok)
        note = container.value(CodingKeys.note, "")
    }
}

// MARK: - Medication

struct Medication: Codable, Equatable, Identifiable {
    var id = UUID()
    var name = ""
    var dose = ""
    var times: [String] = []

    init() {}

    init(name: String, dose: String, times: [String]) {
        self.name = name
        self.dose = dose
        self.times = times
    }

    private enum CodingKeys: String, CodingKey { case id, name, dose, times }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.value(CodingKeys.id, UUID())
        name = container.value(CodingKeys.name, "")
        dose = container.value(CodingKeys.dose, "")
        times = container.value(CodingKeys.times, [])
    }
}

// MARK: - The whole state

struct AppState: Codable {
    var profile = Profile()
    var goals = Goals()

    var days: [PlanDay] = []
    var selectedDay = 0
    var focusDay = 0

    var sessions: [String: Session] = [:]
    var weights: [String: Double] = [:]
    var steps: [String: Int] = [:]
    var water: [String: Int] = [:]
    var food: [String: [FoodEntry]] = [:]
    var sleeps: [String: SleepRecord] = [:]
    var mood: [String: MoodEntry] = [:]
    var meds: [Medication] = []
    var medLog: [String: [String]] = [:]
    var customFoods: [FoodRef] = []
    var trainer: [MealPreset] = []

    var restDays: [Int] = [6]
    var showTraining = true
    var nudges = true

    var mode: AppearanceMode = .dark
    var theme: ThemeColor = .green

    var widgets: [WidgetKind] = WidgetKind.allCases
    var hiddenWidgets: [WidgetKind] = []
    var wideWidgets: [WidgetKind] = [.water, .train, .meds]

    var barWeight: Double = 20
    var seenVersion = ""
    var onboarded = false

    var editingPlan = false
    var editingWidgets = false

    init() {
        days = Library.defaultPlan
        trainer = Library.trainerPresets
    }

    private enum CodingKeys: String, CodingKey {
        case profile, goals, days, selectedDay, focusDay, sessions, weights, steps, water, food
        case sleeps, mood, meds, medLog, customFoods, trainer, restDays, showTraining, nudges
        case mode, theme, widgets, hiddenWidgets, wideWidgets, barWeight, seenVersion, onboarded
        case editingPlan, editingWidgets
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        profile = container.value(CodingKeys.profile, Profile())
        goals = container.value(CodingKeys.goals, Goals())
        days = container.value(CodingKeys.days, Library.defaultPlan)
        selectedDay = container.value(CodingKeys.selectedDay, 0)
        focusDay = container.value(CodingKeys.focusDay, 0)
        sessions = container.value(CodingKeys.sessions, [:])
        weights = container.value(CodingKeys.weights, [:])
        steps = container.value(CodingKeys.steps, [:])
        water = container.value(CodingKeys.water, [:])
        food = container.value(CodingKeys.food, [:])
        sleeps = container.value(CodingKeys.sleeps, [:])
        mood = container.value(CodingKeys.mood, [:])
        meds = container.value(CodingKeys.meds, [])
        medLog = container.value(CodingKeys.medLog, [:])
        customFoods = container.value(CodingKeys.customFoods, [])
        trainer = container.value(CodingKeys.trainer, Library.trainerPresets)
        restDays = container.value(CodingKeys.restDays, [6])
        showTraining = container.value(CodingKeys.showTraining, true)
        nudges = container.value(CodingKeys.nudges, true)
        mode = container.value(CodingKeys.mode, .dark)
        theme = container.value(CodingKeys.theme, .green)
        widgets = container.value(CodingKeys.widgets, WidgetKind.allCases)
        hiddenWidgets = container.value(CodingKeys.hiddenWidgets, [])
        wideWidgets = container.value(CodingKeys.wideWidgets, [.water, .train, .meds])
        barWeight = container.value(CodingKeys.barWeight, 20)
        seenVersion = container.value(CodingKeys.seenVersion, "")
        onboarded = container.value(CodingKeys.onboarded, false)
        editingPlan = false
        editingWidgets = false

        if days.isEmpty { days = Library.defaultPlan }
        if selectedDay >= days.count { selectedDay = 0 }
        if focusDay >= days.count { focusDay = 0 }
    }
}

// MARK: - Decoding helper

extension KeyedDecodingContainer {
    func value<T: Decodable>(_ key: Key, _ fallback: T) -> T {
        (try? decodeIfPresent(T.self, forKey: key)) ?? fallback
    }
}
