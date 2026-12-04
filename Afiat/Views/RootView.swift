//
//  RootView.swift
//  Afiat
//
//  Header, tab bar and the seven screens
//

import SwiftUI
import Combine
import Foundation

enum Tab: String, CaseIterable, Identifiable {
    case today, train, food, sleep, meds, progress, settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: return "امروز"
        case .train: return "تمرین"
        case .food: return "تغذیه"
        case .sleep: return "خواب"
        case .meds: return "دارو"
        case .progress: return "پیشرفت"
        case .settings: return "تنظیمات"
        }
    }

    var symbol: String {
        switch self {
        case .today: return "circle.circle"
        case .train: return "dumbbell"
        case .food: return "fork.knife"
        case .sleep: return "moon.stars"
        case .meds: return "pills"
        case .progress: return "chart.line.uptrend.xyaxis"
        case .settings: return "gearshape"
        }
    }
}

struct RootView: View {

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var timer: RestTimer
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.palette) private var pal

    private let ticker = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    @State private var tab: Tab = .today
    @State private var showOnboarding = false
    @State private var showWhatsNew = false

    var body: some View {
        ZStack(alignment: .top) {
            pal.background.ignoresSafeArea()

            VStack(spacing: 0) {
                Header()

                if timer.running {
                    RestBar()
                }

                ScrollView {
                    VStack(spacing: 14) {
                        switch tab {
                        case .today:
                            TodayView(tab: $tab)
                        case .train:
                            TrainView()
                        case .food:
                            FoodView()
                        case .sleep:
                            SleepView()
                        case .meds:
                            MedsView()
                        case .progress:
                            ProgressTabView()
                        case .settings:
                            SettingsView()
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 12)
                }
                .scrollDismissesKeyboard(.interactively)
                .safeAreaInset(edge: .bottom) {
                    TabBar(tab: $tab)
                }
            }

            if let message = toast.message {
                ToastBanner(text: message)
                    .padding(.top, 74)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: toast.message)
        .sheet(isPresented: $showOnboarding, onDismiss: {
            store.state.onboarded = true
            store.saveNow()
        }) {
            OnboardingView()
        }
        .alert("تغییرات جدید \(AppInfo.version)", isPresented: $showWhatsNew) {
            Button("باشه", role: .cancel) {}
        } message: {
            Text(AppInfo.whatsNew)
        }
        .onReceive(ticker) { _ in
            store.sendDueReminders()
        }
        .onOpenURL { url in
            guard url.scheme == "afiat" else { return }
            withAnimation(.snappy(duration: 0.22)) { tab = .train }
        }
        .onAppear {
            if store.state.onboarded {
                Notify.request()
            }
            let isNew = store.state.onboarded && store.state.seenVersion != AppInfo.version
            store.state.seenVersion = AppInfo.version
            showOnboarding = !store.state.onboarded
            showWhatsNew = isNew
            if let line = store.dietLine() {
                toast.show(line, seconds: 4)
            }
        }
    }
}

// MARK: - Header

struct Header: View {

    @EnvironmentObject private var store: AppStore
    @Environment(\.palette) private var pal

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .trailing, spacing: 1) {
                Text("عافیت")
                    .font(.fa(27, bold: true))
                    .foregroundStyle(pal.accent)
                Text(subtitle)
                    .font(.fa(12))
                    .foregroundStyle(pal.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 8)

            Circle()
                .fill(pal.accent.opacity(0.14))
                .frame(width: 40, height: 40)
                .overlay(
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(pal.accent)
                )
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    private var subtitle: String {
        let name = store.state.profile.shortName
        let date = FA.longText()
        return name.isEmpty ? date : "سلام \(name) 👋 · \(date)"
    }
}

// MARK: - Rest timer bar

struct RestBar: View {

    @EnvironmentObject private var timer: RestTimer
    @Environment(\.palette) private var pal

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "timer")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(pal.accent)
            Text("استراحت")
                .font(.fa(12))
                .foregroundStyle(pal.muted)
            Text(timer.clock)
                .font(.fa(16, bold: true))
                .foregroundStyle(pal.text)
                .monospacedDigit()
            Spacer()
            Button {
                timer.start(timer.remaining + 30)
            } label: {
                Text("+۳۰")
            }
            .buttonStyle(.softSmall)

            Button {
                timer.stop()
            } label: {
                Text("بستن")
            }
            .buttonStyle(.softSmall)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(
            Capsule(style: .continuous)
                .fill(pal.accent.opacity(0.12))
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}

// MARK: - Tab bar

struct TabBar: View {

    @Environment(\.palette) private var pal
    @Binding var tab: Tab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases) { item in
                Button {
                    guard tab != item else { return }
                    withAnimation(.snappy(duration: 0.22)) { tab = item }
                    Notify.buzz()
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 15, weight: .semibold))
                            .frame(height: 18)
                        Text(item.title)
                            .font(.fa(9, bold: tab == item))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .foregroundStyle(tab == item ? pal.text : pal.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background {
                        if tab == item {
                            Capsule(style: .continuous).fill(pal.fieldFill)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(pal.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(pal.border, lineWidth: 1)
        )
        .shadow(color: .black.opacity(pal.isLight ? 0.08 : 0.45), radius: 14, x: 0, y: 8)
        .padding(.horizontal, 12)
        .padding(.bottom, 4)
    }
}

// MARK: - Toast

struct ToastBanner: View {

    @Environment(\.palette) private var pal
    let text: String

    var body: some View {
        Text(text)
            .font(.fa(13))
            .foregroundStyle(pal.text)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(pal.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(pal.border, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.3), radius: 12, x: 0, y: 6)
            .padding(.horizontal, 24)
    }
}

// MARK: - Onboarding

struct OnboardingView: View {

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var pal

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var age = ""
    @State private var height = ""
    @State private var weight = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .trailing, spacing: 14) {
                Text("سلام! بیا آشنا شیم 👋")
                    .font(.fa(20, bold: true))
                    .foregroundStyle(pal.text)
                Subtitle(text: "این اطلاعات فقط روی همین گوشی می‌مونه. می‌تونی بعداً از تنظیمات تغییرشون بدی.")

                LabeledField("نام") {
                    TextField("مثلاً تها", text: $firstName).inputStyle()
                }
                LabeledField("نام خانوادگی") {
                    TextField("مثلاً رحیمی", text: $lastName).inputStyle()
                }
                LabeledField("سن") {
                    TextField("۲۵", text: $age).inputStyle().keyboardType(.numberPad)
                }
                LabeledField("قد (سانتی‌متر)") {
                    TextField("۱۷۸", text: $height).inputStyle().keyboardType(.decimalPad)
                }
                LabeledField("وزن (کیلوگرم)") {
                    TextField("۷۵", text: $weight).inputStyle().keyboardType(.decimalPad)
                }

                HStack(spacing: 10) {
                    Button("بعداً") {
                        store.state.onboarded = true
                        store.saveNow()
                        dismiss()
                    }
                    .buttonStyle(.soft)

                    Button("ثبت") {
                        guard let kilograms = FA.number(weight), kilograms >= 30 else {
                            toast.show("وزن را درست وارد کن (۳۰ تا ۳۰۰ کیلوگرم)")
                            return
                        }
                        if let ageValue = Int(FA.latin(age)) { store.state.profile.age = ageValue }
                        if let heightValue = FA.number(height) { store.state.profile.height = heightValue }
                        store.state.profile.firstName = firstName.trimmingCharacters(in: .whitespaces)
                        store.state.profile.lastName = lastName.trimmingCharacters(in: .whitespaces)
                        store.state.weights[store.today] = kilograms
                        store.state.onboarded = true
                        store.saveNow()
                        Notify.buzz()
                        toast.show(store.state.profile.shortName.isEmpty ? "خوش اومدی 🙌" : "\(store.state.profile.shortName) جان خوش اومدی 🙌")
                        dismiss()
                    }
                    .buttonStyle(.softPrimary)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .background(pal.background.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear {
            firstName = store.state.profile.firstName
            lastName = store.state.profile.lastName
            age = FA.edit(store.state.profile.age)
            height = FA.edit(store.state.profile.height)
            weight = FA.edit(store.bodyWeight)
        }
    }
}
