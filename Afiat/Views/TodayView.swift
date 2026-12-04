//
//  TodayView.swift
//  Afiat
//
//  Rings and the customisable widget grid
//

import SwiftUI
import Foundation

struct TodayView: View {

    @EnvironmentObject private var store: AppStore
    @Environment(\.palette) private var pal

    @Binding var tab: Tab

    @State private var showSteps = false
    @State private var showRecords = false
    @State private var coach = ""

    var body: some View {
        if !isReady {
            setupCard
        }
        ringsCard
        if !coach.isEmpty {
            Card(padding: 14) {
                HStack(alignment: .top, spacing: 8) {
                    Text(coach)
                        .font(.fa(13))
                        .foregroundStyle(pal.text)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Button {
                        coach = store.coachLine()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(pal.muted)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        widgetsGrid
        .sheet(isPresented: $showSteps) { StepsSheet() }
        .sheet(isPresented: $showRecords) { RecordsSheet() }
        .onAppear {
            if coach.isEmpty { coach = store.coachLine() }
        }
    }

    private var isReady: Bool {
        !store.state.profile.firstName.isEmpty || store.state.profile.height > 0
    }

    // MARK: - Setup

    private var setupCard: some View {
        Card(padding: 14) {
            VStack(alignment: .trailing, spacing: 8) {
                Text("پروفایلت رو کامل کن")
                    .font(.fa(15, bold: true))
                    .foregroundStyle(pal.text)
                Subtitle(text: "با ثبت قد، سن و وزن، محاسبه‌ی BMI، کالری و آب دقیق‌تر می‌شه.")
                HStack {
                    Spacer()
                    Button("تنظیمات") { tab = .settings }
                        .buttonStyle(.softPrimary)
                }
            }
        }
    }

    // MARK: - Rings

    private var ringsCard: some View {
        Card {
            HStack(spacing: 8) {
                ProgressRing(value: store.trainProgress(store.today), label: "تمرین")
                    .frame(maxWidth: .infinity)
                ProgressRing(
                    value: Double(store.waterToday) / Double(max(1, store.state.goals.water)),
                    label: "آب"
                )
                .frame(maxWidth: .infinity)
                ProgressRing(
                    value: Double(store.state.sleeps[store.today]?.score ?? 0) / 100,
                    label: "خواب"
                )
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Widget grid

    private var widgetsGrid: some View {
        let kinds = store.state.widgets.filter { $0 != .train || store.state.showTraining }
        let rows = chunk(kinds)

        return VStack(spacing: 12) {
            ForEach(0..<rows.count, id: \.self) { rowIndex in
                HStack(spacing: 12) {
                    ForEach(rows[rowIndex], id: \.self) { kind in
                        WidgetBox(kind: kind) {
                            widget(kind)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }

            if store.state.editingWidgets {
                hiddenSection
            }

            Button {
                store.state.editingWidgets.toggle()
                Notify.buzz()
            } label: {
                Text(store.state.editingWidgets ? "✓ تمام" : "✎ ویرایش ویجت‌ها")
            }
            .buttonStyle(.softSmall)
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    @ViewBuilder
    private var hiddenSection: some View {
        let hidden = store.state.hiddenWidgets
        if !hidden.isEmpty {
            Card(padding: 14) {
                VStack(alignment: .trailing, spacing: 8) {
                    Subtitle(text: "ویجت‌های پنهان")
                    FlowRow(items: hidden) { kind in
                        Button {
                            store.state.hiddenWidgets.removeAll { $0 == kind }
                            store.state.widgets.append(kind)
                        } label: {
                            Text("+ " + kind.title)
                        }
                        .buttonStyle(.softSmall)
                    }
                }
                .opacity(0.85)
            }
        }
    }

    private func chunk(_ kinds: [WidgetKind]) -> [[WidgetKind]] {
        var rows: [[WidgetKind]] = []
        var pending: WidgetKind?

        for kind in kinds {
            let isWide = store.state.wideWidgets.contains(kind)
            if isWide {
                if let pending { rows.append([pending]) }
                pending = nil
                rows.append([kind])
            } else if let paired = pending {
                rows.append([paired, kind])
                pending = nil
            } else {
                pending = kind
            }
        }
        if let pending { rows.append([pending]) }
        return rows
    }

    // MARK: - Tiles

    @ViewBuilder
    private func widget(_ kind: WidgetKind) -> some View {
        switch kind {
        case .water: waterTile
        case .bmi: bmiTile
        case .weight: weightTile
        case .train: trainTile
        case .kcal: kcalTile
        case .protein: proteinTile
        case .burned: burnedTile
        case .sleep: sleepTile
        case .steps: stepsTile
        case .records: recordsTile
        case .streak: streakTile
        case .meds: medsTile
        }
    }

    private var waterTile: some View {
        let goal = max(1, store.state.goals.water)
        let glasses = store.waterToday
        let progress = Double(glasses) / Double(goal)

        return Card(padding: 14) {
            VStack(alignment: .trailing, spacing: 8) {
                Subtitle(text: "💧 آب امروز")
                HStack(spacing: 10) {
                    Button {
                        store.setWater(glasses - 1)
                        Notify.buzz()
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 16, weight: .bold))
                            .frame(width: 38, height: 38)
                    }
                    .buttonStyle(.softSmall)

                    VStack(spacing: 2) {
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(FA.digits(glasses))
                                .font(.fa(30, bold: true))
                                .foregroundStyle(pal.text)
                            Text("/ \(FA.digits(goal)) لیوان")
                                .font(.fa(12))
                                .foregroundStyle(pal.muted)
                        }
                        Text("\(FA.digits(glasses * store.state.goals.glassML)) میلی‌لیتر")
                            .font(.fa(11))
                            .foregroundStyle(pal.muted)
                    }
                    .frame(maxWidth: .infinity)

                    Button {
                        store.setWater(glasses + 1)
                        Notify.buzz()
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .bold))
                            .frame(width: 38, height: 38)
                    }
                    .buttonStyle(.softPrimary)
                }
                BarProgress(value: progress)
                if glasses > goal {
                    Text("🎉 \(FA.digits(glasses - goal)) لیوان بیشتر از هدف")
                        .font(.fa(11))
                        .foregroundStyle(pal.accent)
                }
            }
        }
    }

    private var bmiTile: some View {
        Card(padding: 14) {
            VStack(alignment: .trailing, spacing: 4) {
                Subtitle(text: "BMI")
                if let bmi = store.bmi {
                    Text(FA.one(bmi))
                        .font(.fa(30, bold: true))
                        .foregroundStyle(pal.text)
                    Text(store.bmiCategory(bmi))
                        .font(.fa(11))
                        .foregroundStyle(pal.muted)
                    BarProgress(value: max(0, min(1, (bmi - 15) / 20)), height: 6)
                } else {
                    Text("—")
                        .font(.fa(30, bold: true))
                        .foregroundStyle(pal.muted)
                    Button {
                        tab = .settings
                    } label: {
                        Text("قد را وارد کن")
                    }
                    .buttonStyle(.softSmall)
                }
            }
        }
        .onTapGesture { tab = .progress }
    }

    private var weightTile: some View {
        let weekly = store.averageWeight(from: store.key(-6), to: store.today)
        let previous = store.averageWeight(from: store.key(-13), to: store.key(-7))

        return Card(padding: 14) {
            VStack(alignment: .trailing, spacing: 4) {
                Subtitle(text: "⚖️ وزن")
                Text(FA.one(store.bodyWeight))
                    .font(.fa(30, bold: true))
                    .foregroundStyle(pal.text)
                if let weekly {
                    Text("میانگین هفته \(FA.one(weekly))")
                        .font(.fa(11))
                        .foregroundStyle(pal.muted)
                }
                if let weekly, let previous {
                    let diff = weekly - previous
                    Text((diff >= 0 ? "▲ " : "▼ ") + FA.one(abs(diff)) + " نسبت به هفته قبل")
                        .font(.fa(11))
                        .foregroundStyle(diff <= 0 ? pal.accent : Color(hex: 0xFF8A4A))
                }
            }
        }
        .onTapGesture { tab = .progress }
    }

    private var trainTile: some View {
        let index = min(store.state.focusDay, store.state.days.count - 1)
        let day = store.planDay(index)
        let progress = store.trainProgress(store.today)

        return Card(padding: 14) {
            VStack(alignment: .trailing, spacing: 8) {
                HStack {
                    Subtitle(text: store.isRestDay ? "🏋️ برنامه تمرین · امروز استراحت 😴" : "🏋️ برنامه تمرین")
                    Spacer(minLength: 6)
                    Button("تمرین") { tab = .train }
                        .buttonStyle(.softSmall)
                }

                HStack(spacing: 4) {
                    ForEach(0..<min(7, store.state.days.count), id: \.self) { chipIndex in
                        Button {
                            store.state.focusDay = chipIndex
                            Notify.buzz()
                        } label: {
                            Text("روز \(FA.digits(chipIndex + 1))")
                                .font(.fa(10, bold: store.state.focusDay == chipIndex))
                                .foregroundStyle(store.state.focusDay == chipIndex ? pal.accentInk : pal.text)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(store.state.focusDay == chipIndex ? AnyShapeStyle(pal.accentGradient) : AnyShapeStyle(pal.fieldFill))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text(day.chipSubtitle)
                    .font(.fa(20, bold: true))
                    .foregroundStyle(pal.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                HStack {
                    Subtitle(text: "\(FA.digits(day.exercises.count)) حرکت")
                    Spacer()
                    Subtitle(text: "تکمیل امروز \(FA.digits(Int((progress * 100).rounded())))٪")
                }
                BarProgress(value: progress)
            }
        }
    }

    private var kcalTile: some View {
        let totals = store.totals(store.today)
        let goal = Double(store.caloriesGoal)
        let progress = totals.kcal / goal

        return Card(padding: 14) {
            VStack(alignment: .trailing, spacing: 4) {
                Subtitle(text: "🍽 کالری")
                Text(FA.whole(totals.kcal))
                    .font(.fa(28, bold: true))
                    .foregroundStyle(pal.text)
                Text("از \(FA.whole(goal)) · \(FA.digits(Int((progress * 100).rounded())))٪")
                    .font(.fa(11))
                    .foregroundStyle(pal.muted)
                BarProgress(value: progress, height: 6)
            }
        }
        .onTapGesture { tab = .food }
    }

    private var proteinTile: some View {
        let totals = store.totals(store.today)
        let goal = Double(store.proteinGoal)

        return Card(padding: 14) {
            VStack(alignment: .trailing, spacing: 4) {
                Subtitle(text: "🥩 پروتئین")
                Text(FA.whole(totals.protein))
                    .font(.fa(28, bold: true))
                    .foregroundStyle(pal.text)
                Text("از \(FA.whole(goal)) گرم")
                    .font(.fa(11))
                    .foregroundStyle(pal.muted)
                BarProgress(value: totals.protein / goal, height: 6)
            }
        }
        .onTapGesture { tab = .food }
    }

    private var burnedTile: some View {
        Card(padding: 14) {
            VStack(alignment: .trailing, spacing: 4) {
                Subtitle(text: "🔥 سوخته امروز")
                Text(FA.digits(store.burned(store.today)))
                    .font(.fa(28, bold: true))
                    .foregroundStyle(pal.text)
                Subtitle(text: "تخمینی")
            }
        }
        .onTapGesture { tab = .train }
    }

    private var sleepTile: some View {
        let record = store.state.sleeps[store.today]

        return Card(padding: 14) {
            VStack(alignment: .trailing, spacing: 4) {
                Subtitle(text: "😴 خواب")
                Text(record.map { FA.digits($0.score) } ?? "—")
                    .font(.fa(28, bold: true))
                    .foregroundStyle(pal.text)
                Text(record.map { FA.hoursText($0.minutes) } ?? "ثبت نشده")
                    .font(.fa(11))
                    .foregroundStyle(pal.muted)
            }
        }
        .onTapGesture { tab = .sleep }
    }

    private var stepsTile: some View {
        let steps = store.state.steps[store.today] ?? 0
        let goal = store.stepGoal

        return Card(padding: 14) {
            VStack(alignment: .trailing, spacing: 4) {
                Subtitle(text: "👟 قدم")
                Text(FA.digits(steps))
                    .font(.fa(28, bold: true))
                    .foregroundStyle(pal.text)
                Text("از \(FA.digits(goal)) · ثبت")
                    .font(.fa(11))
                    .foregroundStyle(pal.muted)
                BarProgress(value: Double(steps) / Double(max(1, goal)), height: 6)
            }
        }
        .onTapGesture {
            showSteps = true
            Notify.buzz()
        }
    }

    private var recordsTile: some View {
        Card(padding: 14) {
            VStack(alignment: .trailing, spacing: 4) {
                Subtitle(text: "🏅 رکوردها")
                Text(FA.digits(store.records().count))
                    .font(.fa(28, bold: true))
                    .foregroundStyle(pal.text)
                Subtitle(text: "حرکت با ۱RM")
            }
        }
        .onTapGesture {
            showRecords = true
            Notify.buzz()
        }
    }

    private var streakTile: some View {
        Card(padding: 14) {
            VStack(alignment: .trailing, spacing: 4) {
                Subtitle(text: "🏆 رکورد پیاپی")
                Text(FA.digits(store.streak()))
                    .font(.fa(28, bold: true))
                    .foregroundStyle(pal.text)
                Subtitle(text: "روز تمرین")
            }
        }
        .onTapGesture { tab = .train }
    }

    private var medsTile: some View {
        let doses = store.doses(store.today)
        let taken = doses.filter { $0.taken }.count
        let next = doses.first { !$0.taken }

        return Card(padding: 14) {
            VStack(alignment: .trailing, spacing: 4) {
                Subtitle(text: "💊 دارو امروز")
                Text("\(FA.digits(taken)) از \(FA.digits(doses.count))")
                    .font(.fa(28, bold: true))
                    .foregroundStyle(pal.text)
                if let next {
                    Text("بعدی: \(next.med.name) · ساعت \(FA.clockText(next.time))")
                        .font(.fa(11))
                        .foregroundStyle(pal.muted)
                        .lineLimit(1)
                } else {
                    Text(doses.isEmpty ? "دارویی ثبت نشده" : "همه خورده شد ✓")
                        .font(.fa(11))
                        .foregroundStyle(pal.muted)
                }
            }
        }
        .onTapGesture { tab = .meds }
    }
}

// MARK: - Widget box with edit controls

struct WidgetBox<Content: View>: View {

    @EnvironmentObject private var store: AppStore
    @Environment(\.palette) private var pal

    let kind: WidgetKind
    private let content: Content

    init(kind: WidgetKind, @ViewBuilder content: () -> Content) {
        self.kind = kind
        self.content = content()
    }

    var body: some View {
        content
            .overlay(alignment: .topLeading) {
                if store.state.editingWidgets {
                    HStack(spacing: 4) {
                        small("chevron.up") { move(-1) }
                        small("chevron.down") { move(1) }
                        small(store.state.wideWidgets.contains(kind) ? "arrow.left.and.right.circle.fill" : "arrow.left.and.right.circle") { toggleWide() }
                        small("eye.slash") { hide() }
                    }
                    .padding(6)
                }
            }
    }

    private func small(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button {
            action()
            Notify.buzz()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(pal.text)
                .frame(width: 22, height: 22)
                .background(Circle().fill(pal.fieldFill))
        }
        .buttonStyle(.plain)
    }

    private func move(_ delta: Int) {
        guard let index = store.state.widgets.firstIndex(of: kind) else { return }
        let target = index + delta
        guard store.state.widgets.indices.contains(target) else { return }
        store.state.widgets.swapAt(index, target)
        store.state.widgets = store.state.widgets
    }

    private func hide() {
        store.state.widgets.removeAll { $0 == kind }
        if !store.state.hiddenWidgets.contains(kind) {
            store.state.hiddenWidgets.append(kind)
        }
    }

    private func toggleWide() {
        if store.state.wideWidgets.contains(kind) {
            store.state.wideWidgets.removeAll { $0 == kind }
        } else {
            store.state.wideWidgets.append(kind)
        }
    }
}

// MARK: - Sheets

struct StepsSheet: View {

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var pal

    @State private var steps = ""
    @State private var goal = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .trailing, spacing: 14) {
                Text("👟 قدم‌شمار").font(.fa(18, bold: true)).foregroundStyle(pal.text)
                Subtitle(text: "تعداد قدم امروز را از اپ Health یا ساعت بخوان و اینجا وارد کن.")
                LabeledField("قدم امروز") {
                    TextField("۸۰۰۰", text: $steps).inputStyle()
                }
                LabeledField("هدف روزانه") {
                    TextField("۸۰۰۰", text: $goal).inputStyle()
                }
                Button("ذخیره") {
                    let value = Int(FA.latin(steps).filter { $0.isNumber }) ?? 0
                    let target = Int(FA.latin(goal).filter { $0.isNumber }) ?? 0
                    store.state.steps[store.today] = value
                    if target > 0 { store.state.goals.steps = target }
                    toast.show("قدم‌ها ذخیره شد")
                    dismiss()
                }
                .buttonStyle(.softPrimary)
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .background(pal.background.ignoresSafeArea())
        .presentationDetents([.medium])
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear {
            steps = store.state.steps[store.today].map(FA.digits) ?? ""
            goal = FA.digits(store.state.goals.steps)
        }
    }
}

struct RecordsSheet: View {

    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var pal

    var body: some View {
        ScrollView {
            VStack(alignment: .trailing, spacing: 12) {
                Text("🏅 رکوردهای تمرین").font(.fa(18, bold: true)).foregroundStyle(pal.text)
                Subtitle(text: "۱RM تخمینی با فرمول Epley: وزن × (۱ + تکرار ÷ ۳۰). فقط برآورد است.")

                let records = Array(store.records().prefix(30))
                if records.isEmpty {
                    Subtitle(text: "هنوز ستی با وزن و تکرار ثبت نشده.")
                } else {
                    ForEach(0..<records.count, id: \.self) { index in
                        HStack {
                            Text(records[index].name)
                                .font(.fa(12))
                                .foregroundStyle(pal.text)
                            Spacer()
                            Text("\(FA.edit(records[index].weight))×\(FA.digits(records[index].reps)) · ۱RM ≈ \(FA.one(records[index].estimate)) kg")
                                .font(.fa(11))
                                .foregroundStyle(pal.muted)
                        }
                        .padding(.vertical, 6)
                        Divider().opacity(0.4)
                    }
                }

                Button("بستن") { dismiss() }
                    .buttonStyle(.soft)
                    .frame(maxWidth: .infinity)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .background(pal.background.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: - Flow row

struct FlowRow<Content: View>: View {

    let items: [WidgetKind]
    private let content: (WidgetKind) -> Content

    init(items: [WidgetKind], @ViewBuilder content: @escaping (WidgetKind) -> Content) {
        self.items = items
        self.content = content
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(items) { item in
                    content(item)
                }
            }
        }
    }
}
