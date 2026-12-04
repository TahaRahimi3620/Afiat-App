//
//  TrainView.swift
//  Afiat
//
//  Daily plan, set logging and the rest timer
//

import SwiftUI
import Foundation

struct TrainView: View {

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var timer: RestTimer
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.palette) private var pal

    @State private var showTemplates = false
    @State private var addDay: AddTarget?
    @State private var live = false
    @State private var summary: SessionSummary?
    @State private var renameOpen = false
    @State private var renameText = ""
    @State private var deleteOpen = false
    @State private var addNewDay = false
    @State private var newDayName = ""

    var body: some View {
        planCard
        exercisesCard
        restCard
        .sheet(isPresented: $showTemplates) {
            TemplatesSheet()
        }
        .sheet(item: $addDay) { target in
            AddExerciseSheet(dayIndex: target.dayIndex)
        }
        .sheet(item: $summary) { value in
            SummarySheet(summary: value)
        }
        .alert("نام روز", isPresented: $renameOpen) {
            TextField("مثلاً روز ۱ · سینه", text: $renameText)
            Button("ذخیره") {
                let text = renameText.trimmingCharacters(in: .whitespaces)
                guard !text.isEmpty else { return }
                store.state.days[store.dayIndex].name = text
            }
            Button("انصراف", role: .cancel) {}
        }
        .alert("روز جدید", isPresented: $addNewDay) {
            TextField("مثلاً روز ۷ · سراسری", text: $newDayName)
            Button("افزودن") {
                let text = newDayName.trimmingCharacters(in: .whitespaces)
                store.state.days.append(PlanDay(name: text.isEmpty ? "روز جدید" : text, exercises: []))
                store.state.selectedDay = store.state.days.count - 1
                newDayName = ""
            }
            Button("انصراف", role: .cancel) {}
        }
        .alert("حذف روز", isPresented: $deleteOpen) {
            Button("حذف", role: .destructive) {
                guard store.state.days.count > 1 else {
                    toast.show("حداقل یک روز لازم است")
                    return
                }
                store.state.days.remove(at: store.dayIndex)
                store.state.selectedDay = 0
                store.state.focusDay = 0
            }
            Button("انصراف", role: .cancel) {}
        } message: {
            Text("این روز با همه‌ی حرکاتش حذف می‌شود.")
        }
    }

    // MARK: - Plan card

    private var planCard: some View {
        Card {
            VStack(alignment: .trailing, spacing: 10) {
                HStack(spacing: 8) {
                    Text("روز تمرین")
                        .font(.fa(16, bold: true))
                        .foregroundStyle(pal.text)
                    Spacer(minLength: 6)
                    Button {
                        store.state.editingPlan.toggle()
                        Notify.buzz()
                    } label: {
                        Text(store.state.editingPlan ? "✓ پایان ویرایش" : "✎ ویرایش برنامه")
                    }
                    .buttonStyle(.softSmall)
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                    ForEach(store.state.days.indices, id: \.self) { index in
                        Button {
                            store.state.selectedDay = index
                            store.state.focusDay = index
                            Notify.buzz()
                        } label: {
                            VStack(spacing: 2) {
                                Text(store.state.days[index].chipTitle)
                                    .font(.fa(11, bold: index == store.dayIndex))
                                    .lineLimit(1)
                                Text(store.state.days[index].chipSubtitle)
                                    .font(.fa(10))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.6)
                                    .opacity(0.85)
                            }
                            .foregroundStyle(index == store.dayIndex ? pal.accentInk : pal.text)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .padding(.horizontal, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(index == store.dayIndex ? AnyShapeStyle(pal.accentGradient) : AnyShapeStyle(pal.fieldFill))
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    if store.state.editingPlan {
                        Button {
                            newDayName = ""
                            addNewDay = true
                        } label: {
                            VStack(spacing: 2) {
                                Text("＋").font(.fa(13, bold: true))
                                Text("روز جدید").font(.fa(10))
                            }
                            .foregroundStyle(pal.text)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(pal.border, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack {
                    Subtitle(text: "\(FA.digits(store.currentDay.exercises.count)) حرکت در این روز")
                    Spacer()
                    Button("📋 قالب‌های آماده") { showTemplates = true }
                        .buttonStyle(.softSmall)
                }

                if store.state.editingPlan {
                    HStack(spacing: 8) {
                        Button("تغییر نام") {
                            renameText = store.currentDay.name
                            renameOpen = true
                        }
                        .buttonStyle(.softSmall)

                        Button("حذف این روز") { deleteOpen = true }
                            .buttonStyle(.softSmall)
                            .foregroundStyle(pal.danger)

                        Spacer()
                    }
                }
            }
        }
    }

    // MARK: - Exercises

    private var exercisesCard: some View {
        Card {
            VStack(alignment: .trailing, spacing: 8) {
                HStack(spacing: 8) {
                    Text(store.currentDay.name)
                        .font(.fa(16, bold: true))
                        .foregroundStyle(pal.text)
                        .lineLimit(2)
                    Spacer(minLength: 6)
                    Button("🏋️ استراحت ۹۰ ثانیه") { timer.start(90) }
                        .buttonStyle(.softSmall)
                }

                if store.currentDay.exercises.isEmpty {
                    Subtitle(text: "هنوز حرکتی برای این روز نیست. «ویرایش برنامه» و سپس «افزودن حرکت».")
                }

                ForEach(store.currentDay.exercises.indices, id: \.self) { index in
                    let exercise = store.currentDay.exercises[index]
                    ExerciseRow(
                        exercise: exercise,
                        date: store.today,
                        index: index,
                        editing: store.state.editingPlan
                    )
                    .id("\(store.today)-\(store.dayIndex)-\(exercise.id)")
                    if index < store.currentDay.exercises.count - 1 {
                        Divider().opacity(0.3)
                    }
                }

                HStack(spacing: 8) {
                    Button("＋ افزودن حرکت") {
                        addDay = AddTarget(dayIndex: store.dayIndex)
                    }
                    .buttonStyle(.softSmall)
                    .opacity(store.state.editingPlan ? 1 : 0)
                    .disabled(!store.state.editingPlan)

                    Spacer()

                    Subtitle(
                        text: "کالری تخمینی: \(FA.digits(store.burned(store.today))) kcal"
                            + " · چربی ≈ \(FA.one(store.fatGrams(store.burned(store.today)))) g",
                        size: 11
                    )
                }

                HStack(spacing: 8) {
                    Button {
                        startLive()
                    } label: {
                        Text(live ? "⏺ نمایش زنده روشن" : "▶ شروع تمرین")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(live ? .softSmall : .soft)

                    Button {
                        finish()
                    } label: {
                        Text(sessionDone ? "✓ ثبت شد" : "پایان تمرین")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.softPrimary)
                }
            }
        }
    }

    private var sessionDone: Bool {
        store.state.sessions[store.today]?.done ?? false
    }

    // MARK: - Rest card

    private var restCard: some View {
        Card {
            VStack(alignment: .trailing, spacing: 10) {
                Text("استراحت")
                    .font(.fa(16, bold: true))
                    .foregroundStyle(pal.text)

                HStack(spacing: 10) {
                    Text(timer.clock)
                        .font(.fa(30, bold: true))
                        .foregroundStyle(pal.text)
                        .monospacedDigit()

                    Spacer()

                    Button("۶۰") { timer.start(60) }.buttonStyle(.softSmall)
                    Button("۹۰") { timer.start(90) }.buttonStyle(.softSmall)
                    Button("۱۲۰") { timer.start(120) }.buttonStyle(.softSmall)
                    Button("توقف") {
                        timer.stop()
                    }
                    .buttonStyle(.softSmall)
                    .foregroundStyle(pal.danger)
                }
            }
        }
    }

    // MARK: - Live session

    private func startLive() {
        let exercises = store.currentDay.exercises
        guard let first = exercises.first else {
            toast.show("اول یک حرکت به این روز اضافه کن")
            return
        }
        guard !sessionDone else {
            toast.show("این تمرین قبلاً ثبت شده ✓")
            return
        }

        let done = store.sets(of: first, on: store.today).filter { $0.done }.count
        let total = exercises.reduce(0) { $0 + max(1, $1.sets) }

        let started = LiveWorkout.shared.start(
            dayTitle: store.currentDay.chipSubtitle,
            exercise: first.name,
            setNumber: min(max(1, first.sets), done + 1),
            setCount: max(1, first.sets),
            completed: done,
            total: total
        )

        live = started
        if started {
            Notify.success()
            toast.show("نمایش زنده روی صفحه‌ی قفل و بالای صفحه روشن شد")
        } else {
            toast.show("نمایش زنده روی این آیفون خاموش است (تنظیمات › عافیت › Live Activities)")
        }
    }

    // MARK: - Finish

    private func finish() {
        if sessionDone {
            toast.show("این تمرین قبلاً ثبت شده ✓")
            return
        }

        var session = store.state.sessions[store.today] ?? Session(dayIndex: store.dayIndex)
        session.done = true

        var done = 0
        var total = 0
        var volume = 0.0
        var up = 0
        var down = 0

        for exercise in store.currentDay.exercises {
            let list = store.sets(of: exercise, on: store.today)
            let currentVolume = store.volume(list, exercise: exercise.name)
            volume += currentVolume
            done += list.filter { $0.done }.count
            total += max(1, exercise.sets)

            let previous = store.previousVolume(of: exercise, before: store.today)
            if previous > 0 && currentVolume > 0 {
                if currentVolume > previous * 1.02 { up += 1 }
                else if currentVolume < previous * 0.9 { down += 1 }
            }
        }

        if down > up {
            session.tone = "drop"
        } else if done >= total {
            session.tone = "done"
        } else {
            session.tone = "part"
        }

        store.state.sessions[store.today] = session

        LiveWorkout.shared.finish()
        live = false

        let kcal = store.burned(store.today)
        summary = SessionSummary(
            kcal: kcal,
            fat: store.fatGrams(kcal),
            sets: done,
            volume: volume,
            message: store.coachLine(),
            record: (session.prCount > 0)
        )
    }
}

struct AddTarget: Identifiable {
    let id = UUID()
    let dayIndex: Int
}

struct SessionSummary: Identifiable {
    let id = UUID()
    let kcal: Int
    let fat: Double
    let sets: Int
    let volume: Double
    let message: String
    let record: Bool
}

// MARK: - Exercise row

struct ExerciseRow: View {

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var timer: RestTimer
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.palette) private var pal

    let exercise: Exercise
    let date: String
    let index: Int
    let editing: Bool

    @State private var open = false

    private var isCardio: Bool { Library.isCardio(exercise.name) }
    private var sets: [SetEntry] { store.sets(of: exercise, on: date) }
    private var doneCount: Int { sets.filter { $0.done }.count }
    private var allDone: Bool { !sets.isEmpty && doneCount == sets.count }

    var body: some View {
        VStack(alignment: .trailing, spacing: 0) {
            header
            if open {
                setList
                    .padding(.top, 10)
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, allDone ? 10 : 0)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(allDone ? pal.accent.opacity(0.10) : Color.clear)
        )
        .animation(.snappy(duration: 0.2), value: open)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .trailing, spacing: 3) {
                Text(exercise.name + (allDone ? " ✓" : ""))
                    .font(.fa(14, bold: true))
                    .foregroundStyle(pal.text)
                    .fixedSize(horizontal: false, vertical: true)

                if isCardio {
                    Text("\(FA.digits(FA.repsDefault(exercise.reps))) دقیقه · \(FA.digits(doneCount))/\(FA.digits(sets.count))")
                        .font(.fa(11))
                        .foregroundStyle(pal.muted)
                } else {
                    let last = store.lastWeight(exercise.name, before: date)
                    Text(
                        "\(FA.digits(exercise.sets)) ست × \(exercise.reps)"
                            + (last > 0 ? " · قبلی \(FA.edit(last)) kg" : "")
                            + " · \(FA.digits(doneCount))/\(FA.digits(sets.count))"
                    )
                    .font(.fa(11))
                    .foregroundStyle(pal.muted)
                }

                if doneCount > 0 {
                    let kcal = sets.reduce(0) { $0 + store.calories(of: $1, exercise: exercise.name) }
                    Text("🔥 \(FA.digits(kcal)) kcal · چربی ≈ \(FA.one(store.fatGrams(kcal))) g")
                        .font(.fa(11))
                        .foregroundStyle(pal.accent)
                }
            }

            Spacer(minLength: 4)

            if editing {
                HStack(spacing: 4) {
                    tool("chevron.up") { move(-1) }
                    tool("chevron.down") { move(1) }
                    tool("trash") { delete() }
                }
            } else {
                Image(systemName: "chevron.down")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(pal.muted)
                    .rotationEffect(.degrees(open ? 180 : 0))
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.snappy(duration: 0.2)) { open.toggle() }
        }
    }

    private var setList: some View {
        VStack(spacing: 7) {
            if editing {
                editControls
                    .padding(.bottom, 4)
            }

            ForEach(sets.indices, id: \.self) { position in
                setRow(position, sets[position])
            }
        }
    }

    private var editControls: some View {
        HStack(spacing: 8) {
            Text(isCardio ? "دقیقه" : "ست")
                .font(.fa(11))
                .foregroundStyle(pal.muted)

            Button { changeSets(-1) } label: { Text("−") }
                .buttonStyle(.softSmall)
            Text(FA.digits(exercise.sets))
                .font(.fa(14, bold: true))
                .foregroundStyle(pal.text)
            Button { changeSets(1) } label: { Text("+") }
                .buttonStyle(.softSmall)

            Text(isCardio ? "دقیقه" : "تکرار")
                .font(.fa(11))
                .foregroundStyle(pal.muted)

            TextField("۱۰", text: Binding(
                get: { exercise.reps },
                set: { text in
                    setReps(FA.latin(text))
                }
            ))
            .font(.fa(13))
            .multilineTextAlignment(.center)
            .frame(width: 70)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 9).fill(pal.fieldFill))
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private func setRow(_ position: Int, _ entry: SetEntry) -> some View {
        HStack(spacing: 6) {
            Text(FA.digits(position + 1))
                .font(.fa(12, bold: true))
                .foregroundStyle(pal.muted)
                .frame(width: 16)

            if isCardio {
                NumberInput(
                    placeholder: "دقیقه",
                    initial: entry.reps > 0 ? String(entry.reps) : "",
                    width: 86
                ) { value in
                    update(position, reps: Int(value ?? 0))
                }
            } else {
                Text(store.previousSet(exercise.name, index: position, before: date))
                    .font(.fa(10))
                    .foregroundStyle(pal.muted)
                    .frame(width: 46)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                NumberInput(
                    placeholder: "kg",
                    initial: entry.weight > 0 ? FA.edit(entry.weight) : "",
                    width: 52
                ) { value in
                    update(position, weight: value)
                }

                NumberInput(
                    placeholder: "تکرار",
                    initial: entry.reps > 0 ? String(entry.reps) : "",
                    width: 48
                ) { value in
                    update(position, reps: Int(value ?? 0))
                }
            }

            Button {
                toggle(position)
            } label: {
                Image(systemName: entry.done ? "checkmark" : "circle")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(entry.done ? pal.accentInk : pal.accent)
                    .frame(width: 28, height: 28)
                    .background(
                        Circle().fill(entry.done ? AnyShapeStyle(pal.accentGradient) : AnyShapeStyle(Color.clear))
                    )
                    .overlay(
                        Circle().stroke(entry.done ? Color.clear : pal.accent, lineWidth: 1.6)
                    )
            }
            .buttonStyle(.plain)

            Text("\(FA.digits(store.calories(of: entry, exercise: exercise.name))) kcal")
                .font(.fa(10))
                .foregroundStyle(pal.muted)
                .frame(minWidth: 46, alignment: .trailing)
        }
    }

    // MARK: - Actions

    private func update(_ position: Int, weight: Double? = nil, reps: Int? = nil) {
        var list = sets
        guard position < list.count else { return }
        if let weight { list[position].weight = max(0, weight) }
        if let reps { list[position].reps = max(0, reps) }
        store.store(sets: list, for: exercise, on: date)
    }

    private func toggle(_ position: Int) {
        var list = sets
        guard position < list.count else { return }
        list[position].done.toggle()
        let isDone = list[position].done

        if isDone {
            if list[position].weight == 0, !isCardio, let last = store.lastWeight(exercise.name, before: date) {
                list[position].weight = last
            }
            if list[position].reps == 0 {
                list[position].reps = FA.repsDefault(exercise.reps)
            }
        }

        store.store(sets: list, for: exercise, on: date)

        guard isDone else { return }

        refreshLive(position: position, entries: list)

        if !isCardio, list[position].weight > 0, store.isRecord(exercise.name, weight: list[position].weight, before: date) {
            var session = store.state.sessions[date] ?? Session(dayIndex: store.dayIndex)
            session.prCount += 1
            store.state.sessions[date] = session
            toast.show(say(Lines.record, name: store.state.profile.shortName))
        } else {
            timer.start(isCardio ? 60 : 90)
        }

        if list.allSatisfy({ $0.done }) {
            toast.show(say(Lines.exerciseDone, name: store.state.profile.shortName))
        } else {
            toast.show(say(Lines.setDone, name: store.state.profile.shortName))
        }
    }

    private func refreshLive(position: Int, entries: [SetEntry]) {
        guard LiveWorkout.shared.isActive else { return }
        let plan = store.currentDay
        let total = plan.exercises.reduce(0) { $0 + max(1, $1.sets) }
        let completed = plan.exercises.reduce(0) { partial, item in
            partial + store.sets(of: item, on: date).filter { $0.done }.count
        }
        let doneHere = entries.filter { $0.done }.count

        LiveWorkout.shared.focus(
            exercise: exercise.name,
            setNumber: min(max(1, exercise.sets), max(1, doneHere + 1)),
            setCount: max(1, exercise.sets),
            completed: completed,
            total: total
        )
    }

    private func setReps(_ value: String) {
        let day = store.dayIndex
        guard store.state.days.indices.contains(day),
              store.state.days[day].exercises.indices.contains(index) else { return }
        store.state.days[day].exercises[index].reps = value
    }

    private func changeSets(_ delta: Int) {
        guard store.state.days.indices.contains(store.dayIndex) else { return }
        var day = store.state.days[store.dayIndex]
        guard index < day.exercises.count else { return }
        day.exercises[index].sets = min(12, max(1, day.exercises[index].sets + delta))
        store.state.days[store.dayIndex] = day
        Notify.buzz()
    }

    private func move(_ delta: Int) {
        guard store.state.days.indices.contains(store.dayIndex) else { return }
        var day = store.state.days[store.dayIndex]
        let target = index + delta
        guard day.exercises.indices.contains(target), day.exercises.indices.contains(index) else { return }
        day.exercises.swapAt(index, target)
        store.state.days[store.dayIndex] = day
    }

    private func delete() {
        guard store.state.days.indices.contains(store.dayIndex) else { return }
        var day = store.state.days[store.dayIndex]
        guard day.exercises.indices.contains(index) else { return }
        day.exercises.remove(at: index)
        store.state.days[store.dayIndex] = day
        toast.show("حرکت حذف شد")
    }

    private func tool(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button {
            action()
            Notify.buzz()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(pal.text)
                .frame(width: 26, height: 26)
                .background(Circle().fill(pal.fieldFill))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Numeric field

struct NumberInput: View {

    @Environment(\.palette) private var pal

    let placeholder: String
    let initial: String
    var width: CGFloat = 56
    let onCommit: (Double?) -> Void

    @State private var text = ""

    var body: some View {
        TextField(placeholder, text: $text)
            .font(.fa(13))
            .foregroundStyle(pal.text)
            .multilineTextAlignment(.center)
            .keyboardType(.decimalPad)
            .frame(width: width)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(pal.fieldFill)
            )
            .onAppear {
                if text.isEmpty { text = initial }
            }
            .onChange(of: text) { _, newValue in
                onCommit(FA.number(newValue))
            }
            .onChange(of: initial) { _, newValue in
                if text.isEmpty, !newValue.isEmpty {
                    text = newValue
                }
            }
    }
}

// MARK: - Sheets

struct SummarySheet: View {

    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var pal

    let summary: SessionSummary

    var body: some View {
        ScrollView {
            VStack(alignment: .trailing, spacing: 12) {
                Text("تمرین ثبت شد 🎉")
                    .font(.fa(18, bold: true))
                    .foregroundStyle(pal.text)

                Text(summary.message)
                    .font(.fa(13))
                    .foregroundStyle(pal.text)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 6) {
                    chip("🔥 \(FA.digits(summary.kcal)) kcal")
                    chip("چربی ≈ \(FA.one(summary.fat)) g")
                    chip("\(FA.digits(summary.sets)) ست")
                    chip("حجم \(FA.whole(summary.volume)) kg")
                }

                if summary.record {
                    Text("🏆 رکورد جدید ثبت شد!")
                        .font(.fa(13, bold: true))
                        .foregroundStyle(pal.accent)
                }

                Subtitle(text: "کالری و چربی فقط تخمین تقریبی هستند.")

                Button("باشه") { dismiss() }
                    .buttonStyle(.softPrimary)
                    .frame(maxWidth: .infinity)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .background(pal.background.ignoresSafeArea())
        .presentationDetents([.medium])
        .environment(\.layoutDirection, .rightToLeft)
    }

    private func chip(_ text: String) -> some View {
        Text(text)
            .font(.fa(11))
            .foregroundStyle(pal.accentInk)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(Capsule().fill(pal.accentGradient))
    }
}

struct TemplatesSheet: View {

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var pal

    var body: some View {
        ScrollView {
            VStack(alignment: .trailing, spacing: 12) {
                Text("قالب‌های آماده")
                    .font(.fa(18, bold: true))
                    .foregroundStyle(pal.text)
                Subtitle(text: "با انتخاب قالب، روزهای برنامه‌ی فعلی جایگزین می‌شوند.")

                ForEach(Library.templates) { template in
                    Button {
                        store.state.days = template.days
                        store.state.selectedDay = 0
                        store.state.focusDay = 0
                        toast.show("قالب اعمال شد")
                        Notify.success()
                        dismiss()
                    } label: {
                        HStack {
                            Text(template.title)
                                .font(.fa(14, bold: true))
                                .foregroundStyle(pal.text)
                            Spacer()
                            Text("\(FA.digits(template.days.count)) روز ▸")
                                .font(.fa(11))
                                .foregroundStyle(pal.muted)
                        }
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Divider().opacity(0.35)
                }

                Button("انصراف") { dismiss() }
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

struct AddExerciseSheet: View {

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var pal

    let dayIndex: Int

    @State private var query = ""
    @State private var newName = ""
    @State private var newSets = "۳"
    @State private var newReps = "۱۰"

    var body: some View {
        ScrollView {
            VStack(alignment: .trailing, spacing: 12) {
                Text("افزودن حرکت")
                    .font(.fa(18, bold: true))
                    .foregroundStyle(pal.text)

                TextField("جستجو یا نام حرکت جدید", text: $query)
                    .inputStyle()

                ForEach(filteredGroups.indices, id: \.self) { groupIndex in
                    let group = filteredGroups[groupIndex]
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(group.title)
                            .font(.fa(12, bold: true))
                            .foregroundStyle(pal.accent)
                            .padding(.top, 10)
                            .padding(.bottom, 4)

                        ForEach(group.names, id: \.self) { name in
                            Button {
                                add(name)
                            } label: {
                                HStack {
                                    Text(name)
                                        .font(.fa(13))
                                        .foregroundStyle(pal.text)
                                    Spacer()
                                    if isUsed(name) {
                                        Text("✓").font(.fa(12)).foregroundStyle(pal.accent)
                                    } else {
                                        Text("＋").font(.fa(12)).foregroundStyle(pal.muted)
                                    }
                                }
                                .padding(.vertical, 8)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider().opacity(0.4)

                Text("حرکت دلخواه")
                    .font(.fa(13, bold: true))
                    .foregroundStyle(pal.text)

                TextField("نام حرکت", text: $newName).inputStyle()

                HStack(spacing: 8) {
                    TextField("ست", text: $newSets).inputStyle()
                    TextField("تکرار", text: $newReps).inputStyle()
                }

                HStack(spacing: 8) {
                    Button("افزودن") {
                        let name = newName.trimmingCharacters(in: .whitespaces)
                        guard !name.isEmpty else {
                            toast.show("نام حرکت را وارد کن")
                            return
                        }
                        add(name)
                        newName = ""
                    }
                    .buttonStyle(.softPrimary)

                    Button("بستن") { dismiss() }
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
    }

    private var normalized: String {
        query.trimmingCharacters(in: .whitespaces)
    }

    private var filteredGroups: [(title: String, names: [String])] {
        let needle = normalized
        guard !needle.isEmpty else { return Library.groups }
        return Library.groups.compactMap { group in
            let names = group.names.filter { $0.contains(needle) || group.title.contains(needle) }
            return names.isEmpty ? nil : (title: group.title, names: names)
        }
    }

    private func isUsed(_ name: String) -> Bool {
        guard store.state.days.indices.contains(dayIndex) else { return false }
        return store.state.days[dayIndex].exercises.contains { $0.name == name }
    }

    private func add(_ name: String) {
        guard store.state.days.indices.contains(dayIndex) else { return }
        guard !isUsed(name) else {
            toast.show("این حرکت از قبل در این روز هست")
            return
        }
        let sets = Int(FA.latin(newSets).filter { $0.isNumber }) ?? 3
        let reps = newReps.trimmingCharacters(in: .whitespaces)
        store.state.days[dayIndex].exercises.append(
            Exercise(name: name, sets: min(12, max(1, sets)), reps: reps.isEmpty ? "10" : reps)
        )
        toast.show("«\(name)» اضافه شد")
        Notify.buzz()
        dismiss()
    }
}
