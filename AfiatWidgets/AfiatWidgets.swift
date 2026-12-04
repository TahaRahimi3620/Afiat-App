//
//  AfiatWidgets.swift
//  AfiatWidgets
//
//  Home Screen and Lock Screen widgets for Afiat
//

import WidgetKit
import SwiftUI
import Foundation
import ActivityKit

// MARK: - Snapshot

struct AfiatSnapshot: Codable {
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

    static let placeholder = AfiatSnapshot(
        name: "تها",
        dayTitle: "روز ۱",
        dayFocus: "سینه و پشت بازو",
        trainProgress: 0.6,
        water: 5,
        waterGoal: 8,
        kcal: 1400,
        kcalGoal: 2200,
        protein: 96,
        proteinGoal: 140,
        burned: 320,
        streak: 4,
        sleepScore: 82,
        sleepMinutes: 435,
        medsDone: 1,
        medsTotal: 2,
        steps: 6200,
        stepGoal: 8000,
        date: ""
    )
}

enum AfiatStore {
    static let group = "group.com.organizationName.Afiat.shared"
    static let key = "afiat.widget.snapshot"

    static func load() -> AfiatSnapshot {
        guard let defaults = UserDefaults(suiteName: group),
              let data = defaults.data(forKey: key),
              let snapshot = try? JSONDecoder().decode(AfiatSnapshot.self, from: data) else {
            return .placeholder
        }
        return snapshot
    }
}

// MARK: - Provider

struct AfiatEntry: TimelineEntry {
    let date: Date
    let snapshot: AfiatSnapshot
}

struct AfiatProvider: TimelineProvider {

    func placeholder(in context: Context) -> AfiatEntry {
        AfiatEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (AfiatEntry) -> Void) {
        let snapshot = context.isPreview ? AfiatSnapshot.placeholder : AfiatStore.load()
        completion(AfiatEntry(date: Date(), snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<AfiatEntry>) -> Void) {
        let entry = AfiatEntry(date: Date(), snapshot: AfiatStore.load())
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date())
            ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

// MARK: - Look

private let afiatAccent = Color(red: 0.71, green: 0.90, blue: 0.11)
private let afiatMuted = Color.white.opacity(0.62)

private func faDigits(_ value: Int) -> String {
    let digits = Array("۰۱۲۳۴۵۶۷۸۹")
    var out = ""
    for character in String(max(0, value)) {
        if let number = character.wholeNumberValue, (0...9).contains(number) {
            out.append(digits[number])
        } else {
            out.append(character)
        }
    }
    return out
}

private func percent(_ value: Double) -> String {
    faDigits(Int((min(1, max(0, value)) * 100).rounded()))
}

private func clock(_ minutes: Int) -> String {
    let safe = max(0, minutes)
    let hour = faDigits(safe / 60)
    let minute = safe % 60
    return hour + ":" + (minute < 10 ? "۰" : "") + faDigits(minute)
}

// MARK: - View

struct AfiatWidgetView: View {

    @Environment(\.widgetFamily) private var family
    let entry: AfiatEntry

    private var snapshot: AfiatSnapshot { entry.snapshot }

    var body: some View {
        switch family {
        case .accessoryCircular:
            circular
        case .accessoryRectangular:
            rectangular
        case .accessoryInline:
            Text("عافیت · تمرین \(percent(snapshot.trainProgress))٪ · آب \(faDigits(snapshot.water))/\(faDigits(snapshot.waterGoal))")
        case .systemMedium:
            medium
        default:
            small
        }
    }

    // MARK: Home Screen

    private var small: some View {
        VStack(alignment: .trailing, spacing: 7) {
            HStack(spacing: 6) {
                Text("عافیت")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(afiatAccent)
                Spacer(minLength: 4)
                Text("🔥 \(faDigits(snapshot.streak))")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(afiatMuted)
            }

            Text(snapshot.dayFocus)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            HStack(spacing: 10) {
                ring(size: 64)
                VStack(alignment: .trailing, spacing: 5) {
                    row("💧", "\(faDigits(snapshot.water))/\(faDigits(snapshot.waterGoal))")
                    row("🍽", faDigits(snapshot.kcal))
                    row("💊", "\(faDigits(snapshot.medsDone))/\(faDigits(snapshot.medsTotal))")
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .containerBackground(for: .widget) { gradient }
    }

    private var medium: some View {
        HStack(spacing: 14) {
            ring(size: 82)

            VStack(alignment: .trailing, spacing: 6) {
                HStack(spacing: 6) {
                    Text(snapshot.name.isEmpty ? "عافیت" : "سلام \(snapshot.name)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(afiatAccent)
                    Spacer(minLength: 4)
                    Text(snapshot.dayTitle)
                        .font(.system(size: 10))
                        .foregroundStyle(afiatMuted)
                }

                Text(snapshot.dayFocus)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                bar(value: Double(snapshot.kcal) / Double(max(1, snapshot.kcalGoal)))

                HStack(spacing: 10) {
                    row("💧", "\(faDigits(snapshot.water))/\(faDigits(snapshot.waterGoal))")
                    row("🥩", "\(faDigits(snapshot.protein))g")
                    row("😴", faDigits(snapshot.sleepScore))
                }

                HStack(spacing: 10) {
                    row("👟", faDigits(snapshot.steps))
                    row("💊", "\(faDigits(snapshot.medsDone))/\(faDigits(snapshot.medsTotal))")
                    Spacer(minLength: 0)
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .containerBackground(for: .widget) { gradient }
    }

    // MARK: Lock Screen

    private var circular: some View {
        Gauge(value: min(1, max(0, snapshot.trainProgress))) {
            Text("تمرین").font(.system(size: 9, weight: .semibold))
        } currentValueLabel: {
            Text("\(percent(snapshot.trainProgress))٪")
                .font(.system(size: 13, weight: .bold))
        }
        .gaugeStyle(.accessoryCircularCapacity)
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Text("عافیت")
                    .font(.system(size: 11, weight: .bold))
                Spacer(minLength: 0)
                Text(snapshot.dayTitle)
                    .font(.system(size: 10))
            }
            Text(snapshot.dayFocus)
                .font(.system(size: 13, weight: .bold))
                .lineLimit(1)
            HStack(spacing: 8) {
                Label("\(percent(snapshot.trainProgress))٪", systemImage: "dumbbell")
                Label("\(faDigits(snapshot.water))/\(faDigits(snapshot.waterGoal))", systemImage: "drop")
                Label(faDigits(snapshot.kcal), systemImage: "fork.knife")
            }
            .font(.system(size: 10))
            Label(clock(snapshot.sleepMinutes) + " · " + faDigits(snapshot.streak) + " روز", systemImage: "moon.stars")
                .font(.system(size: 10))
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    // MARK: Pieces

    private var gradient: some View {
        LinearGradient(
            colors: [
                Color(red: 0.04, green: 0.09, blue: 0.07),
                Color(red: 0.04, green: 0.12, blue: 0.13)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private func ring(size: CGFloat) -> some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.14), lineWidth: 8)
            Circle()
                .trim(from: 0, to: max(0.004, min(1, snapshot.trainProgress)))
                .stroke(afiatAccent, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("\(percent(snapshot.trainProgress))٪")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                Text("تمرین")
                    .font(.system(size: 8))
                    .foregroundStyle(afiatMuted)
            }
        }
        .frame(width: size, height: size)
    }

    private func bar(value: Double) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.14))
                Capsule()
                    .fill(afiatAccent)
                    .frame(width: max(2, proxy.size.width * min(1, max(0, value))))
            }
        }
        .frame(height: 5)
    }

    private func row(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 3) {
            Text(symbol).font(.system(size: 10))
            Text(text)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
        }
    }
}

// MARK: - Widget

struct AfiatTodayWidget: Widget {
    let kind = "AfiatTodayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AfiatProvider()) { entry in
            AfiatWidgetView(entry: entry)
        }
        .configurationDisplayName("عافیت – امروز")
        .description("تمرین امروز، آب، کالری و خواب در یک نگاه، روی صفحه اصلی و صفحه‌ی قفل.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}

// MARK: - Live workout (Lock Screen and Dynamic Island)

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

private struct RestCountdown: View {
    let end: Date?
    var size: CGFloat = 20

    var body: some View {
        if let end, end > Date() {
            Text(timerInterval: Date()...end, countsDown: true)
                .font(.system(size: size, weight: .bold))
                .monospacedDigit()
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
        } else {
            EmptyView()
        }
    }
}

private struct WorkoutLockScreen: View {
    let context: ActivityViewContext<WorkoutAttributes>

    private var state: WorkoutAttributes.ContentState { context.state }

    private var progress: Double {
        guard state.totalSets > 0 else { return 0 }
        return min(1, max(0, Double(state.completedSets) / Double(state.totalSets)))
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.16), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: max(0.004, progress))
                    .stroke(afiatAccent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(faDigits(state.setNumber) + "/" + faDigits(state.setCount))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
            }
            .frame(width: 52, height: 52)

            VStack(alignment: .trailing, spacing: 2) {
                HStack(spacing: 6) {
                    Text("عافیت")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(afiatAccent)
                    Text(context.attributes.dayTitle)
                        .font(.system(size: 9))
                        .foregroundStyle(afiatMuted)
                        .lineLimit(1)
                }

                Text(state.finished ? "تمرین تمام شد ✅" : state.exerciseName)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text("ست " + faDigits(state.setNumber) + " از " + faDigits(state.setCount))
                    .font(.system(size: 10))
                    .foregroundStyle(afiatMuted)
            }

            Spacer(minLength: 4)

            if !state.finished, state.restEnd != nil {
                VStack(spacing: 1) {
                    Text("استراحت")
                        .font(.system(size: 9))
                        .foregroundStyle(afiatMuted)
                    RestCountdown(end: state.restEnd, size: 19)
                }
            } else {
                VStack(spacing: 1) {
                    Text("ست")
                        .font(.system(size: 9))
                        .foregroundStyle(afiatMuted)
                    Text(faDigits(state.setNumber) + "/" + faDigits(state.setCount))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct AfiatWorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutAttributes.self) { context in
            WorkoutLockScreen(context: context)
                .activityBackgroundTint(Color(red: 0.05, green: 0.08, blue: 0.07))
                .activitySystemActionForegroundColor(afiatAccent)
                .widgetURL(URL(string: "afiat://train"))
        } dynamicIsland: { context in
            let state = context.state
            let resting = !state.finished && state.restEnd != nil

            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 5) {
                        Image(systemName: "dumbbell.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(afiatAccent)
                        Text(state.exerciseName)
                            .font(.system(size: 12, weight: .semibold))
                            .lineLimit(1)
                    }
                }

                DynamicIslandExpandedRegion(.trailing) {
                    if resting {
                        RestCountdown(end: state.restEnd, size: 18)
                    } else {
                        Text("ست " + faDigits(state.setNumber) + "/" + faDigits(state.setCount))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                }

                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 8) {
                        Text(context.attributes.dayTitle)
                            .font(.system(size: 10))
                            .foregroundStyle(afiatMuted)
                        Spacer(minLength: 4)
                        Text("\(faDigits(state.completedSets))/\(faDigits(state.totalSets)) ست")
                            .font(.system(size: 10))
                            .foregroundStyle(afiatMuted)
                    }
                }
            } compactLeading: {
                Image(systemName: "dumbbell.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(afiatAccent)
            } compactTrailing: {
                if resting {
                    RestCountdown(end: state.restEnd, size: 12)
                        .frame(width: 42)
                } else {
                    Text(faDigits(state.setNumber) + "/" + faDigits(state.setCount))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                }
            } minimal: {
                Text(faDigits(state.setNumber))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
            }
            .keylineTint(afiatAccent)
        }
    }
}

@main
struct AfiatWidgetsBundle: WidgetBundle {
    var body: some Widget {
        AfiatTodayWidget()
        AfiatWorkoutLiveActivity()
    }
}
