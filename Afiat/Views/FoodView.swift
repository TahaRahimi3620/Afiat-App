//
//  FoodView.swift
//  Afiat
//
//  Calories, protein, coach presets and the food library
//

import SwiftUI
import Foundation

struct FoodView: View {

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.palette) private var pal

    @State private var showPicker = false
    @State private var showPresets = false
    @State private var pickerMeal = "ناهار"

    var body: some View {
        summaryCard
        ForEach(Library.meals, id: \.self) { meal in
            MealCard(meal: meal)
        }
        .sheet(isPresented: $showPicker) {
            FoodPickerView(meal: pickerMeal)
        }
        .sheet(isPresented: $showPresets) {
            TrainerPresetsSheet()
        }
    }

    private var summaryCard: some View {
        let totals = store.totals(store.today)
        let goal = Double(store.caloriesGoal)
        let protein = Double(store.proteinGoal)

        return Card {
            VStack(alignment: .trailing, spacing: 10) {
                HStack(spacing: 8) {
                    Text("خلاصه امروز")
                        .font(.fa(16, bold: true))
                        .foregroundStyle(pal.text)
                    Spacer(minLength: 6)
                    Button("＋ افزودن غذا") {
                        pickerMeal = suggestedMeal
                        showPicker = true
                    }
                    .buttonStyle(.softPrimary)
                }

                MetricBar(title: "کالری", value: totals.kcal, goal: goal, unit: "kcal")
                MetricBar(title: "پروتئین", value: totals.protein, goal: protein, unit: "g")

                Subtitle(
                    text: "کربوهیدرات \(FA.whole(totals.carb)) g · چربی \(FA.whole(totals.fat)) g"
                        + " · باقی‌مانده \(FA.whole(max(0, goal - totals.kcal))) kcal",
                    size: 12
                )

                Divider().opacity(0.35)

                HStack {
                    Text("وعده‌های مربی (افزودن سریع)")
                        .font(.fa(13, bold: true))
                        .foregroundStyle(pal.text)
                    Spacer()
                    Button("✏️ ویرایش") { showPresets = true }
                        .buttonStyle(.softSmall)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(0..<store.state.trainer.count, id: \.self) { index in
                            Button {
                                quickAdd(store.state.trainer[index])
                            } label: {
                                Text(store.state.trainer[index].name)
                                    .font(.fa(12))
                                    .foregroundStyle(pal.text)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(Capsule().fill(pal.fieldFill))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var suggestedMeal: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 10 { return "صبحانه" }
        if hour < 15 { return "ناهار" }
        if hour < 18 { return "عصرانه" }
        if hour < 22 { return "شام" }
        return "میان‌وعده"
    }

    private func quickAdd(_ preset: MealPreset) {
        var added = 0
        for item in preset.items {
            guard let food = store.allFoods.first(where: { $0.name == item.name }) else { continue }
            store.addFood(food, quantity: item.quantity, meal: preset.meal, to: store.today)
            added += 1
        }
        guard added > 0 else {
            toast.show("مواد این وعده در کتابخانه پیدا نشد")
            return
        }
        Notify.success()
        toast.show("\(preset.name) اضافه شد")
        if let line = store.dietLine() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                toast.show(line, seconds: 4)
            }
        }
    }
}

// MARK: - Meal card

struct MealCard: View {

    @EnvironmentObject private var store: AppStore
    @Environment(\.palette) private var pal

    let meal: String

    private var entries: [FoodEntry] {
        (store.state.food[store.today] ?? []).filter { $0.meal == meal }
    }

    var body: some View {
        if !entries.isEmpty {
            Card {
                VStack(alignment: .trailing, spacing: 6) {
                    HStack {
                        Text(meal)
                            .font(.fa(15, bold: true))
                            .foregroundStyle(pal.text)
                        Spacer()
                        Text("\(FA.whole(entries.reduce(0) { $0 + $1.kcal })) kcal")
                            .font(.fa(12))
                            .foregroundStyle(pal.muted)
                    }

                    ForEach(entries) { entry in
                        HStack(spacing: 6) {
                            Text("\(entry.name) × \(FA.one(entry.quantity))")
                                .font(.fa(13))
                                .foregroundStyle(pal.text)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            Text("\(FA.whole(entry.kcal)) kcal · \(FA.whole(entry.protein))g")
                                .font(.fa(11))
                                .foregroundStyle(pal.muted)
                            Button {
                                store.removeFood(entry.id, from: store.today)
                                Notify.buzz()
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(pal.muted)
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
    }
}

// MARK: - Food picker

struct FoodPickerView: View {

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var pal

    @State private var meal: String
    @State private var query = ""
    @State private var selected: FoodRef?
    @State private var quantity: Double = 1
    @State private var showNew = false

    @State private var newName = ""
    @State private var newUnit = "۱ واحد"
    @State private var newKcal = ""
    @State private var newProtein = ""
    @State private var newCarb = ""
    @State private var newFat = ""

    init(meal: String = "ناهار") {
        _meal = State(initialValue: meal)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .trailing, spacing: 12) {
                HStack {
                    Text("افزودن غذا")
                        .font(.fa(18, bold: true))
                        .foregroundStyle(pal.text)
                    Spacer()
                    Button("بستن") { dismiss() }
                        .buttonStyle(.softSmall)
                }

                Picker("وعده", selection: $meal) {
                    ForEach(Library.meals, id: \.self) { item in
                        Text(item).tag(item)
                    }
                }
                .pickerStyle(.menu)
                .tint(pal.accent)

                TextField("جستجو", text: $query)
                    .inputStyle()

                let results = filtered
                if results.isEmpty {
                    Subtitle(text: "چیزی پیدا نشد؛ غذای دلخواه بساز.")
                } else {
                    ForEach(results.prefix(80)) { food in
                        Button {
                            selected = food
                            quantity = 1
                        } label: {
                            HStack {
                                Text(food.name)
                                    .font(.fa(13))
                                    .foregroundStyle(pal.text)
                                Text("(\(food.unit))")
                                    .font(.fa(11))
                                    .foregroundStyle(pal.muted)
                                Spacer()
                                Text("\(FA.whole(food.kcal)) kcal · \(FA.one(food.protein))g")
                                    .font(.fa(11))
                                    .foregroundStyle(pal.muted)
                            }
                            .padding(.vertical, 8)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider().opacity(0.3)
                    }
                }

                if let food = selected {
                    Card(padding: 12) {
                        VStack(alignment: .trailing, spacing: 8) {
                            HStack {
                                Text(food.name)
                                    .font(.fa(14, bold: true))
                                    .foregroundStyle(pal.text)
                                Spacer()
                                Text(food.unit)
                                    .font(.fa(11))
                                    .foregroundStyle(pal.muted)
                            }
                            HStack(spacing: 8) {
                                Button {
                                    quantity = max(0.5, quantity - 0.5)
                                } label: {
                                    Image(systemName: "minus")
                                        .font(.system(size: 13, weight: .bold))
                                        .frame(width: 32, height: 32)
                                }
                                .buttonStyle(.softSmall)

                                Text(FA.one(quantity))
                                    .font(.fa(18, bold: true))
                                    .foregroundStyle(pal.text)
                                    .frame(minWidth: 44)

                                Button {
                                    quantity += 0.5
                                } label: {
                                    Image(systemName: "plus")
                                        .font(.system(size: 13, weight: .bold))
                                        .frame(width: 32, height: 32)
                                }
                                .buttonStyle(.softSmall)

                                Spacer()

                                Text("\(FA.whole(food.kcal * quantity)) kcal")
                                    .font(.fa(12))
                                    .foregroundStyle(pal.muted)
                            }

                            Button("افزودن به \(meal)") {
                                store.addFood(food, quantity: quantity, meal: meal, to: store.today)
                                Notify.success()
                                toast.show("ثبت شد")
                                dismiss()
                            }
                            .buttonStyle(.softPrimary)
                            .frame(maxWidth: .infinity)
                        }
                    }
                }

                Divider().opacity(0.4)

                Button(showNew ? "بستن غذای دلخواه" : "غذای دلخواه") {
                    showNew.toggle()
                }
                .buttonStyle(.softSmall)

                if showNew {
                    newFoodForm
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(pal.background.ignoresSafeArea())
        .presentationDetents([.large])
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var newFoodForm: some View {
        VStack(alignment: .trailing, spacing: 8) {
            TextField("نام", text: $newName).inputStyle()
            TextField("واحد (مثلاً ۱ قاشق)", text: $newUnit).inputStyle()
            HStack(spacing: 8) {
                TextField("کالری", text: $newKcal).inputStyle().keyboardType(.decimalPad)
                TextField("پروتئین", text: $newProtein).inputStyle().keyboardType(.decimalPad)
            }
            HStack(spacing: 8) {
                TextField("کربو", text: $newCarb).inputStyle().keyboardType(.decimalPad)
                TextField("چربی", text: $newFat).inputStyle().keyboardType(.decimalPad)
            }
            Button("ذخیره") {
                let name = newName.trimmingCharacters(in: .whitespaces)
                guard !name.isEmpty, let kcal = FA.number(newKcal), kcal > 0 else {
                    toast.show("نام و کالری لازم است")
                    return
                }
                let food = FoodRef(
                    name: name,
                    unit: newUnit.isEmpty ? "۱ واحد" : newUnit,
                    kcal: kcal,
                    protein: FA.number(newProtein) ?? 0,
                    carb: FA.number(newCarb) ?? 0,
                    fat: FA.number(newFat) ?? 0,
                    isCustom: true
                )
                store.state.customFoods.append(food)
                newName = ""
                newKcal = ""
                newProtein = ""
                newCarb = ""
                newFat = ""
                showNew = false
                selected = food
                quantity = 1
                Notify.buzz()
            }
            .buttonStyle(.softPrimary)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(pal.fieldFill)
        )
    }

    private var filtered: [FoodRef] {
        let needle = query.trimmingCharacters(in: .whitespaces)
        guard !needle.isEmpty else { return store.allFoods }
        return store.allFoods.filter { $0.name.contains(needle) }
    }
}

// MARK: - Coach presets editor

struct TrainerPresetsSheet: View {

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var pal

    @State private var drafts: [MealPreset] = []
    @State private var newPresetName = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .trailing, spacing: 14) {
                Text("ویرایش پیشنهادهای مربی")
                    .font(.fa(18, bold: true))
                    .foregroundStyle(pal.text)
                Subtitle(text: "می‌توانی غذاها و مقادیر هر وعده را تغییر دهی یا وعده‌ی تازه بسازی.")

                ForEach(0..<drafts.count, id: \.self) { pairOffset in
                    Card(padding: 12) {
                        VStack(alignment: .trailing, spacing: 8) {
                            HStack {
                                TextField("نام وعده", text: Binding(
                                    get: { drafts[pairOffset].name },
                                    set: { drafts[pairOffset].name = $0 }
                                ))
                                .inputStyle()

                                Button {
                                    drafts.remove(at: pairOffset)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 12, weight: .bold))
                                        .frame(width: 32, height: 32)
                                        .foregroundStyle(pal.danger)
                                }
                                .buttonStyle(.plain)
                            }

                            Picker("وعده", selection: Binding(
                                get: { drafts[pairOffset].meal },
                                set: { drafts[pairOffset].meal = $0 }
                            )) {
                                ForEach(Library.meals, id: \.self) { item in
                                    Text(item).tag(item)
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(pal.accent)

                            ForEach(0..<drafts[pairOffset].items.count, id: \.self) { itemIndex in
                                HStack(spacing: 8) {
                                    Menu {
                                        ForEach(store.allFoods.prefix(120)) { food in
                                            Button(food.name) {
                                                drafts[pairOffset].items[itemIndex].name = food.name
                                            }
                                        }
                                    } label: {
                                        Text(drafts[pairOffset].items[itemIndex].name)
                                            .font(.fa(12))
                                            .foregroundStyle(pal.text)
                                            .lineLimit(1)
                                    }

                                    NumberInput(
                                        placeholder: "مقدار",
                                        initial: FA.edit(drafts[pairOffset].items[itemIndex].quantity),
                                        width: 58
                                    ) { value in
                                        drafts[pairOffset].items[itemIndex].quantity = max(0.5, value ?? 1)
                                    }

                                    Spacer()

                                    Button {
                                        drafts[pairOffset].items.remove(at: itemIndex)
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 10, weight: .bold))
                                            .frame(width: 26, height: 26)
                                    }
                                    .buttonStyle(.softSmall)
                                }
                            }

                            Button("＋ غذا") {
                                if let first = store.allFoods.first {
                                    drafts[pairOffset].items.append(PresetItem(name: first.name, quantity: 1))
                                }
                            }
                            .buttonStyle(.softSmall)
                        }
                    }
                }

                HStack(spacing: 8) {
                    TextField("وعده‌ی جدید", text: $newPresetName).inputStyle()
                    Button("＋") {
                        let name = newPresetName.trimmingCharacters(in: .whitespaces)
                        guard !name.isEmpty else { return }
                        drafts.append(MealPreset(name: name, meal: Library.meals[0], items: []))
                        newPresetName = ""
                    }
                    .buttonStyle(.softPrimary)
                }

                HStack(spacing: 8) {
                    Button("ذخیره") {
                        store.state.trainer = drafts.filter { !$0.items.isEmpty }
                        toast.show("ذخیره شد")
                        dismiss()
                    }
                    .buttonStyle(.softPrimary)

                    Button("انصراف") { dismiss() }
                        .buttonStyle(.soft)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(pal.background.ignoresSafeArea())
        .presentationDetents([.large])
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear {
            drafts = store.state.trainer
        }
    }
}
