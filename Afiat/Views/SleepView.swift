//
//  SleepView.swift
//  Afiat
//
//  Sleep logging, score and history
//

import SwiftUI
import Foundation

struct SleepView: View {

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.palette) private var pal

    @State private var date = Date()
    @State private var total = ""
    @State private var deep = ""
    @State private var rem = ""
    @State private var light = ""
    @State private var awake = ""

    var body: some View {
        logCard
        moodCard
        latestCard
    }

    // MARK: - Log

    private var logCard: some View {
        Card {
            VStack(alignment: .trailing, spacing: 10) {
                Text("ثبت خواب")
                    .font(.fa(16, bold: true))
                    .foregroundStyle(pal.text)
                Subtitle(text: "اعداد را از ساعت یا اپ خواب بخوان. اگر فقط مدت کل را می‌دانی، مراحل را خالی بگذار.")

                DatePicker(
                    "تاریخ بیداری",
                    selection: $date,
                    displayedComponents: .date
                )
                .font(.fa(13))
                .environment(\.calendar, Calendar(identifier: .persian))
                .environment(\.locale, Locale(identifier: "fa_IR"))

                HStack(spacing: 8) {
                    LabeledField("مدت خواب (ساعت:دقیقه)") {
                        TextField("۷:۳۰", text: $total)
                            .inputStyle()
                            .keyboardType(.numbersAndPunctuation)
                    }
                    LabeledField("خواب عمیق") {
                        TextField("۱:۲۰", text: $deep)
                            .inputStyle()
                            .keyboardType(.numbersAndPunctuation)
                    }
                }

                HStack(spacing: 8) {
                    LabeledField("REM") {
                        TextField("۱:۰۵", text: $rem)
                            .inputStyle()
                            .keyboardType(.numbersAndPunctuation)
                    }
                    LabeledField("خواب سبک") {
                        TextField("۶:۱۰", text: $light)
                            .inputStyle()
                            .keyboardType(.numbersAndPunctuation)
                    }
                }

                LabeledField("بیدار") {
                    TextField("۰:۱۵", text: $awake)
                        .inputStyle()
                        .keyboardType(.numbersAndPunctuation)
                }

                Button("ثبت و محاسبه‌ی امتیاز") {
                    save()
                }
                .buttonStyle(.softPrimary)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func save() {
        let minutes = FA.minutes(total)
        guard minutes >= 30 else {
            toast.show("مدت خواب را درست وارد کن (مثل ۷:۳۰)")
            return
        }
        var record = SleepRecord(
            minutes: minutes,
            deep: FA.minutes(deep),
            rem: FA.minutes(rem),
            light: FA.minutes(light),
            awake: FA.minutes(awake),
            score: 0
        )
        record.score = store.sleepScore(record)
        store.state.sleeps[FA.key(date)] = record
        total = ""
        deep = ""
        rem = ""
        light = ""
        awake = ""
        Notify.success()
        toast.show("امتیاز خواب: \(FA.digits(record.score))")
    }

    // MARK: - Mood

    private var moodCard: some View {
        VStack(spacing: 8) {
            Card {
                VStack(alignment: .trailing, spacing: 10) {
                    Text("حس امروز")
                        .font(.fa(16, bold: true))
                        .foregroundStyle(pal.text)

                    HStack(spacing: 6) {
                        ForEach(MoodKind.allCases) { mood in
                            Button {
                                store.state.mood[store.today] = MoodEntry(
                                    mood: mood,
                                    note: store.state.mood[store.today]?.note ?? ""
                                )
                                Notify.buzz()
                            } label: {
                                Text(mood.symbol + " " + mood.title)
                                    .font(.fa(13))
                                    .foregroundStyle(store.todayMood == mood ? pal.accentInk : pal.text)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(
                                        Capsule(style: .continuous)
                                            .fill(store.todayMood == mood ? AnyShapeStyle(pal.accentGradient) : AnyShapeStyle(pal.fieldFill))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    TextField(
                        "یادداشت کوتاه (مثلاً کمی سردرد داشتم)",
                        text: Binding(
                            get: { store.state.mood[store.today]?.note ?? "" },
                            set: { store.state.mood[store.today] = MoodEntry(mood: store.state.mood[store.today]?.mood ?? .ok, note: $0) }
                        )
                    )
                    .inputStyle()
                }
            }
        }
    }

    // MARK: - Latest

    @ViewBuilder
    private var latestCard: some View {
        let keys = store.state.sleeps.keys.sorted()
        if let last = keys.last, let record = store.state.sleeps[last] {
            Card {
                VStack(alignment: .trailing, spacing: 10) {
                    HStack {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("آخرین خواب")
                                .font(.fa(16, bold: true))
                                .foregroundStyle(pal.text)
                            Subtitle(text: FA.dateText(last))
                        }
                        Spacer()
                        VStack(alignment: .leading, spacing: 0) {
                            Text(FA.digits(record.score))
                                .font(.fa(34, bold: true))
                                .foregroundStyle(pal.accent)
                            Text(store.sleepScoreText(record.score))
                                .font(.fa(11))
                                .foregroundStyle(pal.muted)
                        }
                    }

                    Subtitle(text: "مدت: \(FA.hoursText(record.minutes))")

                    if record.stages > 0 {
                        stagesBar(record)
                        legend(record)
                    } else {
                        Subtitle(text: "مراحل خواب ثبت نشده؛ امتیاز با مقدار خنثی حساب شد.")
                    }
                }
            }

            Card {
                VStack(alignment: .trailing, spacing: 8) {
                    Text("۱۴ روز اخیر")
                        .font(.fa(16, bold: true))
                        .foregroundStyle(pal.text)

                    let days = (0..<14).map { store.key(-13 + $0) }
                    BarsChart(
                        values: days.map { Double(store.state.sleeps[$0]?.score ?? 0) },
                        labels: days.map { FA.dayText($0) }
                    )

                    let best = keys.suffix(30).sorted { (store.state.sleeps[$0]?.score ?? 0) > (store.state.sleeps[$1]?.score ?? 0) }
                    Text("بهترین شب‌ها (۳۰ روز)")
                        .font(.fa(13, bold: true))
                        .foregroundStyle(pal.text)
                        .padding(.top, 4)

                    ForEach(Array(best.prefix(5)), id: \.self) { key in
                        if let record = store.state.sleeps[key] {
                            InfoRow(
                                title: FA.dateText(key),
                                detail: "\(FA.digits(record.score)) · \(FA.hoursText(record.minutes))"
                            )
                        }
                    }
                }
            }

            Card {
                VStack(alignment: .trailing, spacing: 6) {
                    Text("تاریخچه")
                        .font(.fa(16, bold: true))
                        .foregroundStyle(pal.text)

                    ForEach(keys.reversed().prefix(30), id: \.self) { key in
                        if let record = store.state.sleeps[key] {
                            HStack(spacing: 8) {
                                Text(FA.dateText(key))
                                    .font(.fa(12))
                                    .foregroundStyle(pal.text)
                                Spacer()
                                Text("\(FA.digits(record.score)) · \(FA.hoursText(record.minutes))")
                                    .font(.fa(11))
                                    .foregroundStyle(pal.muted)
                                Button {
                                    store.state.sleeps.removeValue(forKey: key)
                                    Notify.buzz()
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 9, weight: .bold))
                                        .frame(width: 24, height: 24)
                                        .background(Circle().fill(pal.fieldFill))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 5)
                        }
                    }
                }
            }
        } else {
            Card {
                Subtitle(text: "هنوز خوابی ثبت نشده. با فرم بالا اولین شب را ثبت کن.")
            }
        }
    }

    private func stagesBar(_ record: SleepRecord) -> some View {
        let total = Double(max(1, record.stages))
        return GeometryReader { proxy in
            HStack(spacing: 0) {
                Rectangle()
                    .fill(Color(hex: 0x6A5CFF))
                    .frame(width: proxy.size.width * Double(record.deep) / total)
                Rectangle()
                    .fill(Color(hex: 0x2BB5FF))
                    .frame(width: proxy.size.width * Double(record.rem) / total)
                Rectangle()
                    .fill(Color(hex: 0x9AD4FF))
                    .frame(width: proxy.size.width * Double(record.light) / total)
                Rectangle()
                    .fill(Color(hex: 0xFF8A4A))
            }
        }
        .frame(height: 14)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func legend(_ record: SleepRecord) -> some View {
        HStack(spacing: 10) {
            legendItem("عمیق", record.deep, Color(hex: 0x6A5CFF))
            legendItem("REM", record.rem, Color(hex: 0x2BB5FF))
            legendItem("سبک", record.light, Color(hex: 0x9AD4FF))
            legendItem("بیدار", record.awake, Color(hex: 0xFF8A4A))
        }
    }

    private func legendItem(_ title: String, _ minutes: Int, _ color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text("\(title) \(FA.digits(minutes))")
                .font(.fa(10))
                .foregroundStyle(pal.muted)
        }
    }
}
