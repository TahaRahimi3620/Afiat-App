//
//  LiveWorkout.swift
//  Afiat
//
//  The workout session on the Lock Screen and the Dynamic Island
//

import Foundation
import ActivityKit

struct WorkoutAttributes: ActivityAttributes {

    struct ContentState: Codable, Hashable {
        var exerciseName = ""
        var setNumber = 1
        var setCount = 3
        var completedSets = 0
        var totalSets = 0
        var restEnd: Date? = nil
        var finished = false
    }

    var dayTitle = ""
    var startedAt = Date()
}

@MainActor
final class LiveWorkout {

    static let shared = LiveWorkout()

    private var activity: Activity<WorkoutAttributes>?
    private var latest = WorkoutAttributes.ContentState()

    private init() {}

    var isActive: Bool { activity != nil }

    // MARK: - Session

    /// Starts the live workout; returns false when Live Activities are turned off
    @discardableResult
    func start(dayTitle: String, exercise: String, setNumber: Int, setCount: Int, completed: Int, total: Int) -> Bool {
        let authorization = ActivityAuthorizationInfo()
        guard authorization.areActivitiesEnabled else { return false }
        guard activity == nil else { return true }

        latest = WorkoutAttributes.ContentState(
            exerciseName: exercise,
            setNumber: setNumber,
            setCount: setCount,
            completedSets: completed,
            totalSets: total,
            restEnd: nil,
            finished: false
        )

        let attributes = WorkoutAttributes(dayTitle: dayTitle, startedAt: Date())
        let state = latest

        Task {
            for existing in Activity<WorkoutAttributes>.activities {
                await existing.end(nil, dismissalPolicy: .immediate)
            }
            let content = ActivityContent(state: state, staleDate: nil)
            if let requested = try? Activity.request(attributes: attributes, content: content, pushType: nil) {
                activity = requested
            }
        }

        return true
    }

    /// Moves the highlighted exercise and set
    func focus(exercise: String, setNumber: Int, setCount: Int, completed: Int, total: Int) {
        var state = latest
        state.exerciseName = exercise
        state.setNumber = max(1, setNumber)
        state.setCount = max(1, setCount)
        state.completedSets = max(0, completed)
        state.totalSets = max(0, total)
        send(state)
    }

    /// Shows the rest countdown until a date, or removes it with nil
    func rest(until end: Date?) {
        var state = latest
        state.restEnd = end
        send(state)
    }

    /// Closes the activity once the session is saved
    func finish() {
        guard let activity else { return }
        var state = latest
        state.restEnd = nil
        state.finished = true
        state.setNumber = max(1, state.setNumber)

        latest = state
        self.activity = nil

        Task {
            await activity.end(
                ActivityContent(state: state, staleDate: nil),
                dismissalPolicy: .default
            )
        }
    }

    // MARK: - Private

    private func send(_ state: WorkoutAttributes.ContentState) {
        latest = state
        guard let activity else { return }
        Task {
            await activity.update(ActivityContent(state: state, staleDate: nil))
        }
    }
}
