//
//  ProgressTabView.swift
//  Afiat
//
//  Weight, energy, streaks and per-exercise progress
//

import SwiftUI
import Foundation

struct ProgressTabView: View {

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.palette) private var pal

    @State private var weight = ""
    @State private var target = ""
    @State private var exercise: String?

    var body: some View {
        weightCard
        weightChartCard
        burnedChartCard
        comparisonCard
        calendarCard
        exerciseCard
    }

    // MARK: - Weight

    private var weightCard: some View {
        Card {
            VStack(alignment: .trailing, spacing: 10) {
                Text("وزن و BMI")
                    .font(.fa(16, bold: true))
                    .foregroundStyle(pal.text)

                HStack(spacing: 8) {
                    LabeledField("وزن امروز (kg)") {
                        TextField("۸۰٫۵", text: $weight)
                            .inputStyle()
                            .keyboardType(.decimalPad)
                    }
                    Button("ثبت") {
                        saveWeight()
                    }
                    .buttonStyle(.softPrimary)
                }

                HStack(spacing: 12) {
                    StatBlock(
                        title: "BMI",
                        value: store.bmi.map(FA.one) ?? "—",
                        detail: store.bmi.map { store.bmiCategory($0) } ?? "قد را در تنظیمات وارد کن"
                    )
                    .frame(maxWidth: .infinity)

                    StatBlock(
                        title: "وزن هدف",
                        value: store.targetWeight > 0 ? FA.one(store.targetWeight) : "—",
                        detail: targetDetail
                    )
                    .frame(maxWidth: .infinity)
                }

                HStack(spacing: 8) {
                    LabeledField("وزن هدف (kg)") {
                        TextField("BMI ۲۲", text: $target)
                            .inputStyle()
                            .keyboardType(.decimalPad)
                    }
                    Button("ذخیره") {
                        guard let value = FA.number(target), value >= 30, value <= 300 else {
                            toast.show("وزن هدف را درست وارد کن")
                            return
                        }
                        store.state.profile.target = value
                        target = ""
                        Notify.buzz()
                    }
                    .buttonStyle(.soft)
                }

                dailyComparison
            }
        }
    }

    private var targetDetail: String {
        let diff = store.bodyWeight - store.targetWeight
        if diff > 0.05 { return "\(FA.one(diff)) kg تا هدف" }
        if diff < -0.05 { return "\(FA.one(-diff)) kg بیشتر از هدف" }
        return "به هدف رسیده‌ای"
    }

    private var dailyComparison: some View {
        let keys = store.state.weights.keys.sorted()
        guard let last = keys.last, let value = store.state.weights[last] else {
            return AnyView(Subtitle(text: "امروز هنوز وزن ثبت نشده."))
        }
        let previousKey = keys.dropLast().last
        let previous = previousKey.flatMap { store.state.weights[$0] }

        return AnyView(
            VStack(alignment: .trailing, spacing: 4) {
                Divider().opacity(0.3)
                Subtitle(text: "مقایسه‌ی روزانه", size: 13)
                if let previous {
                    let diff = value - previous
                    Text("امروز \(FA.one(value)) kg · \(FA.dateText(last))")
                        .font(.fa(12))
                        .foregroundStyle(pal.text)
                    Text(
                        diff == 0
                            ? "بدون تغییر"
                            : (diff < 0 ? "▼ " : "▲ ") + FA.one(abs(diff)) + " kg"
                    )
                    .font(.fa(13, bold: true))
                    .foregroundStyle(diff <= 0 ? pal.accent : Color(hex: 0xFF8A4A))
                } else {
                    Subtitle(text: "وزن امروز \(FA.one(value)) kg. برای مقایسه، فردا دوباره ثبت کن.")
                }
            }
        )
    }

    private func saveWeight() {
        guard let value = FA.number(weight), value >= 30, value <= 300 else {
            toast.show("وزن نامعتبر است (۳۰ تا ۳۰۰ کیلوگرم)")
            return
        }
        store.state.weights[store.today] = value
        weight = ""
        Notify.success()
        toast.show("ثبت شد")
    }

    // MARK: - Charts

    private var weightChartCard: some View {
        let keys = store.state.weights.keys.sorted().suffix(30)
        let values = keys.map { store.state.weights[$0] ?? 0 }
        let averages = keys.map { key -> Double in
            let from = FA.add(to: key, days: -6)
            return store.averageWeight(from: from, to: key) ?? store.state.weights[key] ?? 0
        }

        return Card {
            VStack(alignment: .trailing, spacing: 8) {
                HStack {
                    Text("نمودار وزن")
                        .font(.fa(16, bold: true))
                        .foregroundStyle(pal.text)
                    Spacer()
                    Subtitle(text: "خط‌چین = میانگین ۷ روزه", size: 11)
                }
                LineChart(points: Array(values), average: Array(averages))
            }
        }
    }

    private var burnedChartCard: some View {
        let days = (0..<7).map { store.key(-6 + $0) }
        let values = days.map { Double(store.burned($0)) }

        return Card {
            VStack(alignment: .trailing, spacing: 8) {
                Text("کالری سوخته‌ی تخمینی ۷ روز")
                    .font(.fa(16, bold: true))
                    .foregroundStyle(pal.text)
                BarsChart(values: values, labels: days.map { FA.dayText($0) })
            }
        }
    }

    private var comparisonCard: some View {
        let current = (0..<7).map { store.key(-6 + $0) }
        let previous = (0..<14).map { store.key(-13 + $0) }.prefix(7)

        func average(_ keys: [String], _ value: (String) -> Double?) -> Double? {
            let list = keys.compactMap(value)
            guard !list.isEmpty else { return nil }
            return list.reduce(0, +) / Double(list.count)
        }

        let rows: [(String, Double?, Bool)] = [
            ("👟 قدم", average(current) { Double(store.state.steps[$0] ?? 0) }, false),
            ("😴 امتیاز خواب", average(current) { store.state.sleeps[$0].map { Double($0.score) } }, false),
            ("⚖️ وزن", average(current) { store.state.weights[$0] }, true)
        ]

        return Card {
            VStack(alignment: .trailing, spacing: 8) {
                Text("۷ روز اخیر در مقابل ۷ روز قبل")
                    .font(.fa(16, bold: true))
                    .foregroundStyle(pal.text)

                ForEach(0..<rows.count, id: \.self) { index in
                    let title = rows[index].0
                    let now = rows[index].1
                    let inverted = rows[index].2
                    let before = previous.isEmpty ? nil : average(Array(previous)) {
                        title.contains("قدم")
                            ? Double(store.state.steps[$0] ?? 0)
                            : (title.contains("خواب") ? store.state.sleeps[$0].map { Double($0.score) } : store.state.weights[$0])
                    }

                    if let now, let before {
                        let diff = now - before
                        let good = inverted ? diff <= 0 : diff >= 0
                        InfoRow(
                            title: title,
                            detail: (title.contains("وزن") ? FA.one(now) : FA.whole(now))
                                + "  "
                                + (diff == 0 ? "" : (diff > 0 ? "+" : "−") + (title.contains("وزن") ? FA.one(abs(diff)) : FA.whole(abs(diff)))),
                            tint: diff == 0 ? pal.muted : (good ? pal.accent : Color(hex: 0xFF8A4A))
                        )
                    } else {
                        InfoRow(title: title, detail: "داده کافی نیست")
                    }
                }
            }
        }
    }

    // MARK: - Calendar

    private var calendarCard: some View {
        let days = (0..<35).map { store.key(-34 + $0) }

        return Card {
            VStack(alignment: .trailing, spacing: 8) {
                Text("تقویم ۳۵ روز اخیر")
                    .font(.fa(16, bold: true))
                    .foregroundStyle(pal.text)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                    ForEach(days, id: \.self) { key in
                        let score = store.dayScore(key)
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(color(score))
                            .aspectRatio(1, contentMode: .fit)
                            .overlay(
                                Text(FA.dayText(key))
                                    .font(.fa(10))
                                    .foregroundStyle(score == nil ? pal.text : Color(hex: 0x08130A))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(key == store.today ? pal.text : Color.clear, lineWidth: 1.6)
                            )
                    }
                }

                Subtitle(text: "سبز: همه‌ی موارد کامل · نارنجی: بخشی · قرمز: هیچ‌کدام · خاکستری: داده‌ای نیست", size: 11)
            }
        }
    }

    private func color(_ score: Double?) -> Color {
        guard let score else { return pal.track }
        if score >= 1 { return Color(hex: 0x3DDC4B) }
        if score >= 0.5 { return Color(hex: 0xFFB347) }
        return Color(hex: 0xFF4D5E)
    }

    // MARK: - Per exercise

    private var exerciseCard: some View {
        let names = store.records().map { $0.name }
        let selected = exercise ?? names.first

        return Card {
            VStack(alignment: .trailing, spacing: 8) {
                Text("پیشرفت هر حرکت")
                    .font(.fa(16, bold: true))
                    .foregroundStyle(pal.text)

                if names.isEmpty {
                    Subtitle(text: "هنوز ست انجام‌شده‌ای با وزن ثبت نشده.")
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(names, id: \.self) { name in
                                Button {
                                    exercise = name
                                    Notify.buzz()
                                } label: {
                                    Text(name)
                                        .font(.fa(11))
                                        .foregroundStyle(selected == name ? pal.accentInk : pal.text)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(
                                            Capsule().fill(selected == name ? AnyShapeStyle(pal.accentGradient) : AnyShapeStyle(pal.fieldFill))
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    LineChart(points: series(for: selected), shade: false)
                    Subtitle(text: "بیشترین وزنه در هر جلسه (kg)", size: 11)
                }
            }
        }
    }

    private func series(for name: String?) -> [Double] {
        guard let name else { return [] }
        let keys = store.state.sessions.keys.sorted()
        var values: [Double] = []
        for key in keys {
            guard let list = store.state.sessions[key]?.logs[name] else { continue }
            let best = list.filter { $0.done }.map { $0.weight }.max() ?? 0
            if best > 0 { values.append(best) }
        }
        return values
    }
}
