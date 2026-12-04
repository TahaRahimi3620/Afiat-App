//
//  ReportView.swift
//  Afiat
//
//  A picture report the user can send to a coach or a doctor
//

import SwiftUI
import UIKit

struct ReportData {
    let days: Int
    let from: String
    let to: String
    let weights: [Double]
    let sleepMinutes: Double?
    let sleepScore: Double?
    let steps: Double?
    let trainingDays: Int
    let burned: Int
    let kcal: Double?
    let protein: Double?
    let water: Double?
    let adherence: Double?
    let bmi: Double?
    let height: Double
    let waist: Double
    let stepGoal: Int
    let waterGoal: Int
}

extension AppStore {

    func replace(_ newState: AppState) {
        state = newState
        saveNow()
    }

    func report(_ days: Int) -> ReportData {
        let keys = (0..<days).map { key(-days + 1 + $0) }.filter { $0 <= today }

        func average(_ values: [Double?]) -> Double? {
            let list = values.compactMap { $0 }
            guard !list.isEmpty else { return nil }
            return list.reduce(0, +) / Double(list.count)
        }

        let weightList = keys.compactMap { state.weights[$0] }
        let training = keys.filter { burned($0) > 0 }
        let sleeps = keys.compactMap { state.sleeps[$0] }
        let food = keys.filter { !(state.food[$0] ?? []).isEmpty }
        let water = keys.filter { (state.water[$0] ?? 0) > 0 }

        return ReportData(
            days: days,
            from: keys.first ?? today,
            to: today,
            weights: weightList,
            sleepMinutes: sleeps.isEmpty ? nil : Double(sleeps.reduce(0) { $0 + $1.minutes }) / Double(sleeps.count),
            sleepScore: sleeps.isEmpty ? nil : Double(sleeps.reduce(0) { $0 + $1.score }) / Double(sleeps.count),
            steps: average(keys.map { state.steps[$0].map { Double($0) } }),
            trainingDays: training.count,
            burned: training.reduce(0) { $0 + burned($1) },
            kcal: average(food.map { Optional(totals($0).kcal) }),
            protein: average(food.map { Optional(totals($0).protein) }),
            water: water.isEmpty ? nil : Double(water.reduce(0) { $0 + (state.water[$1] ?? 0) }) / Double(water.count),
            adherence: adherence(last: days),
            bmi: bmi,
            height: state.profile.height,
            waist: state.profile.waist,
            stepGoal: stepGoal,
            waterGoal: state.goals.water
        )
    }
}

struct ReportView: View {

    let data: ReportData

    private let accent = Color(hex: 0xB5E61D)

    var body: some View {
        VStack(alignment: .trailing, spacing: 26) {
            header
            grid
            chartSection
            Spacer(minLength: 0)
            footer
        }
        .padding(60)
        .frame(width: 1080, height: 1930, alignment: .top)
        .background(
            LinearGradient(
                colors: [Color(hex: 0x06281C), Color(hex: 0x0B1F3A)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var header: some View {
        VStack(alignment: .trailing, spacing: 10) {
            Text("گزارش سلامت و تمرین")
                .font(.fa(58, bold: true))
                .foregroundStyle(.white)
            Text("\(FA.digits(data.days)) روز اخیر · \(FA.dateText(data.from)) تا \(FA.dateText(data.to))")
                .font(.fa(26))
                .foregroundStyle(accent)
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private var cards: [(String, String, String)] {
        [
            ("⚖️ وزن فعلی",
             data.weights.last.map(FA.one) ?? "—",
             data.weights.count > 1
                ? "تغییر: " + FA.one((data.weights.last ?? 0) - (data.weights.first ?? 0)) + " kg"
                : (data.bmi.map { "BMI " + FA.one($0) } ?? "ثبت نشده")),
            ("😴 میانگین خواب",
             data.sleepMinutes.map(FA.hoursText) ?? "—",
             data.sleepScore.map { "امتیاز " + FA.digits(Int($0.rounded())) } ?? "ثبت نشده"),
            ("👟 میانگین قدم",
             data.steps.map(FA.whole) ?? "—",
             "هدف " + FA.digits(data.stepGoal)),
            ("🏋️ جلسه تمرین",
             FA.digits(data.trainingDays) + " روز",
             "سوخته " + FA.digits(data.burned) + " kcal"),
            ("🍽 میانگین کالری",
             data.kcal.map(FA.whole) ?? "—",
             data.protein.map { "پروتئین " + FA.whole($0) + " g" } ?? "ثبت نشده"),
            ("💧 میانگین آب",
             data.water.map(FA.one) ?? "—",
             "هدف " + FA.digits(data.waterGoal) + " لیوان"),
            ("💊 پایبندی دارو",
             data.adherence.map { FA.digits(Int(($0 * 100).rounded())) + "٪" } ?? "—",
             "میانگین " + FA.digits(data.days) + " روز"),
            ("📏 BMI",
             data.bmi.map(FA.one) ?? "—",
             data.waist > 0
                ? "دور کمر " + FA.digits(Int(data.waist.rounded())) + " cm"
                : (data.height > 0 ? "قد " + FA.digits(Int(data.height.rounded())) + " cm" : "—"))
        ]
    }

    private var grid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 20), GridItem(.flexible(), spacing: 20)], spacing: 20) {
            ForEach(0..<cards.count, id: \.self) { index in
                let card = cards[index]
                VStack(alignment: .trailing, spacing: 8) {
                    Text(card.0)
                        .font(.fa(24))
                        .foregroundStyle(Color(hex: 0xB9C8D8))
                    Text(card.1)
                        .font(.fa(44, bold: true))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(card.2)
                        .font(.fa(20))
                        .foregroundStyle(accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .background(
                    RoundedRectangle(cornerRadius: 32, style: .continuous)
                        .fill(Color.white.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 32, style: .continuous)
                        .stroke(Color.white.opacity(0.16), lineWidth: 2)
                )
            }
        }
    }

    private var chartSection: some View {
        VStack(alignment: .trailing, spacing: 12) {
            Text("روند وزن (kg)")
                .font(.fa(26, bold: true))
                .foregroundStyle(.white)

            chart(data.weights)
                .frame(height: 280)
                .padding(22)
                .background(
                    RoundedRectangle(cornerRadius: 32, style: .continuous)
                        .fill(Color.white.opacity(0.08))
                )
        }
    }

    private func chart(_ values: [Double]) -> some View {
        GeometryReader { proxy in
            if values.count > 1 {
                let low = (values.min() ?? 0) - 1
                let high = (values.max() ?? 1) + 1
                let span = max(1, high - low)
                let stepX = proxy.size.width / CGFloat(values.count - 1)

                Path { path in
                    for (index, value) in values.enumerated() {
                        let point = CGPoint(
                            x: CGFloat(index) * stepX,
                            y: proxy.size.height - CGFloat((value - low) / span) * proxy.size.height
                        )
                        if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                    }
                }
                .stroke(accent, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
            } else {
                Text("داده‌ی کافی ثبت نشده")
                    .font(.fa(24))
                    .foregroundStyle(Color(hex: 0x8A9BB0))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .trailing, spacing: 6) {
            Text("عافیت v\(AppInfo.version)")
                .font(.fa(22))
                .foregroundStyle(Color(hex: 0x8A9BB0))
            Text("کالری سوخته تخمینی است · این گزارش جایگزین نظر پزشک نیست")
                .font(.fa(20))
                .foregroundStyle(Color(hex: 0x8A9BB0))
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

// MARK: - Sheet

struct ReportSheet: View {

    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var pal

    @State private var days = 7
    @State private var image: UIImage?
    @State private var building = false

    var body: some View {
        ScrollView {
            VStack(alignment: .trailing, spacing: 12) {
                HStack {
                    Text("📤 گزارش تصویری")
                        .font(.fa(18, bold: true))
                        .foregroundStyle(pal.text)
                    Spacer()
                    Button("بستن") { dismiss() }.buttonStyle(.softSmall)
                }

                HStack(spacing: 6) {
                    ForEach([7, 14, 30], id: \.self) { value in
                        Button {
                            days = value
                            build()
                        } label: {
                            Text("\(FA.digits(value)) روز")
                        }
                        .buttonStyle(days == value ? .softPrimary : .softSmall)
                    }
                }

                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                } else {
                    Subtitle(text: building ? "در حال ساخت گزارش…" : "برای ساخت گزارش یکی از بازه‌ها را انتخاب کن.")
                }

                if let image {
                    ShareLink(
                        item: Image(uiImage: image),
                        preview: SharePreview(Text("گزارش عافیت"), image: Image(uiImage: image))
                    ) {
                        Text("ذخیره / اشتراک")
                            .font(.fa(14, bold: true))
                            .foregroundStyle(pal.accentInk)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(pal.accentGradient))
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .background(pal.background.ignoresSafeArea())
        .presentationDetents([.large])
        .environment(\.layoutDirection, .rightToLeft)
        .task {
            build()
        }
    }

    private func build() {
        building = true
        image = nil
        let data = store.report(days)
        let renderer = ImageRenderer(content: ReportView(data: data))
        renderer.scale = 1
        image = renderer.uiImage
        building = false
    }
}
