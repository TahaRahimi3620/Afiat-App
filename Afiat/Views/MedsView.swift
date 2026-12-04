//
//  MedsView.swift
//  Afiat
//
//  Medication list and today's doses
//

import SwiftUI
import Foundation

struct MedsView: View {

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.palette) private var pal

    @State private var name = ""
    @State private var dose = ""
    @State private var times = ""

    var body: some View {
        addCard
        todayCard
        listCard
    }

    // MARK: - Add

    private var addCard: some View {
        Card {
            VStack(alignment: .trailing, spacing: 10) {
                Text("💊 دارو و مکمل")
                    .font(.fa(16, bold: true))
                    .foregroundStyle(pal.text)

                HStack(spacing: 8) {
                    LabeledField("نام") {
                        TextField("مثلاً ویتامین D", text: $name).inputStyle()
                    }
                    LabeledField("دوز") {
                        TextField("۱ قرص", text: $dose).inputStyle()
                    }
                }

                LabeledField("ساعت‌های مصرف (با ویرگول جدا کن)") {
                    TextField("08:00, 21:00", text: $times)
                        .inputStyle()
                        .environment(\.layoutDirection, .leftToRight)
                }

                Button("افزودن") {
                    add()
                }
                .buttonStyle(.softPrimary)
                .frame(maxWidth: .infinity)

                Subtitle(text: "این بخش فقط ثبت و یادآوری است. برای تغییر دارو یا دوز با پزشک مشورت کن.")
            }
        }
    }

    private func add() {
        let title = name.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else {
            toast.show("نام دارو را وارد کن")
            return
        }
        let clock = FA.clockTimes(times)
        guard !clock.isEmpty else {
            toast.show("ساعت‌ها را درست وارد کن (مثل 08:00, 21:00)")
            return
        }
        store.state.meds.append(
            Medication(name: title, dose: dose.trimmingCharacters(in: .whitespaces), times: clock)
        )
        name = ""
        dose = ""
        times = ""
        Notify.success()
        toast.show("اضافه شد")
    }

    // MARK: - Today

    @ViewBuilder
    private var todayCard: some View {
        let doses = store.doses(store.today)
        Card {
            VStack(alignment: .trailing, spacing: 8) {
                Text("امروز")
                    .font(.fa(16, bold: true))
                    .foregroundStyle(pal.text)

                if doses.isEmpty {
                    Subtitle(text: "هنوز دارویی اضافه نشده.")
                } else {
                    ForEach(doses) { item in
                        HStack(spacing: 8) {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(item.med.name)
                                    .font(.fa(14, bold: true))
                                    .foregroundStyle(pal.text)
                                Text("\(item.med.dose) · \(FA.clockText(item.time))")
                                    .font(.fa(11))
                                    .foregroundStyle(item.taken ? pal.muted : (item.time < FA.now() ? pal.danger : pal.muted))
                            }
                            Spacer()
                            Button {
                                store.toggleDose(item.id, on: store.today)
                                Notify.buzz()
                            } label: {
                                Text(item.taken ? "✓ خوردم" : "نخوردم")
                            }
                            .buttonStyle(item.taken ? .softSmall : .soft)
                        }
                        .padding(.vertical, 4)
                    }

                    if let adherence = store.adherence(last: 7) {
                        Subtitle(text: "پایبندی ۷ روز اخیر: \(FA.digits(Int((adherence * 100).rounded())))٪")
                    }
                }
            }
        }
    }

    // MARK: - List

    @ViewBuilder
    private var listCard: some View {
        if !store.state.meds.isEmpty {
            Card {
                VStack(alignment: .trailing, spacing: 6) {
                    Text("داروهای من")
                        .font(.fa(16, bold: true))
                        .foregroundStyle(pal.text)

                    ForEach(0..<store.state.meds.count, id: \.self) { index in
                        HStack(spacing: 8) {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(store.state.meds[index].name)
                                    .font(.fa(14, bold: true))
                                    .foregroundStyle(pal.text)
                                Text(
                                    (store.state.meds[index].dose.isEmpty ? "" : store.state.meds[index].dose + " · ")
                                        + store.state.meds[index].times.map(FA.clockText).joined(separator: " ، ")
                                )
                                .font(.fa(11))
                                .foregroundStyle(pal.muted)
                            }
                            Spacer()
                            Button {
                                store.state.meds.remove(at: index)
                                Notify.buzz()
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(pal.danger)
                                    .frame(width: 30, height: 30)
                                    .background(Circle().fill(pal.fieldFill))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 5)
                    }
                }
            }
        }
    }
}
