//
//  WidgetBridge.swift
//  Afiat
//
//  Shares a small snapshot with the widgets
//

import Foundation
import WidgetKit

enum WidgetBridge {

    static let appGroup = "group.com.organizationName.Afiat.shared"
    static let key = "afiat.widget.snapshot"

    struct Snapshot: Codable {
        var name = ""
        var dayTitle = ""
        var dayFocus = ""
        var trainProgress = 0.0
        var water = 0
        var waterGoal = 8
        var kcal = 0
        var kcalGoal = 2200
        var protein = 0
        var proteinGoal = 140
        var burned = 0
        var streak = 0
        var sleepScore = 0
        var sleepMinutes = 0
        var medsDone = 0
        var medsTotal = 0
        var steps = 0
        var stepGoal = 8000
        var date = ""
    }

    @MainActor
    static func update(_ store: AppStore) {
        let state = store.state
        let plan = store.currentDay
        let doses = store.doses(store.today)
        let totals = store.totals(store.today)
        let sleep = state.sleeps[store.today]

        let snapshot = Snapshot(
            name: state.profile.shortName,
            dayTitle: plan.chipTitle,
            dayFocus: plan.chipSubtitle,
            trainProgress: store.trainProgress(store.today),
            water: store.waterToday,
            waterGoal: max(1, state.goals.water),
            kcal: Int(totals.kcal.rounded()),
            kcalGoal: store.caloriesGoal,
            protein: Int(totals.protein.rounded()),
            proteinGoal: store.proteinGoal,
            burned: store.burned(store.today),
            streak: store.streak(),
            sleepScore: sleep?.score ?? 0,
            sleepMinutes: sleep?.minutes ?? 0,
            medsDone: doses.filter { $0.taken }.count,
            medsTotal: doses.count,
            steps: state.steps[store.today] ?? 0,
            stepGoal: store.stepGoal,
            date: store.today
        )

        guard let data = try? JSONEncoder().encode(snapshot),
              let defaults = UserDefaults(suiteName: appGroup) else { return }

        defaults.set(data, forKey: key)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
