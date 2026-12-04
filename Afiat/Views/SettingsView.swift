//
//  SettingsView.swift
//  Afiat
//
//  Profile, goals, appearance, backup and the shareable report
//

import SwiftUI
import Foundation
import UIKit
import PhotosUI
import UniformTypeIdentifiers

struct SettingsView: View {

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.palette) private var pal

    @State private var photoItem: PhotosPickerItem?
    @State private var showImport = false
    @State private var showReset = false
    @State private var showReport = false
    @State private var backup: URL?

    private let weekdays = ["شنبه", "یکشنبه", "دوشنبه", "سه‌شنبه", "چهارشنبه", "پنجشنبه", "جمعه"]

    var body: some View {
        profileCard
        goalsCard
        trainingCard
        remindersCard
        widgetCard
        appearanceCard
        dataCard
        footer
    }

    // MARK: - Profile

    private var profileCard: some View {
        Card {
            VStack(alignment: .trailing, spacing: 12) {
                Text("👤 پروفایل")
                    .font(.fa(16, bold: true))
                    .foregroundStyle(pal.text)

                VStack(spacing: 6) {
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        ZStack(alignment: .bottomLeading) {
                            if !store.state.profile.photo.isEmpty,
                               let image = UIImage(data: store.state.profile.photo) {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 84, height: 84)
                                    .clipShape(Circle())
                            } else {
                                Circle()
                                    .fill(pal.fieldFill)
                                    .frame(width: 84, height: 84)
                                    .overlay(
                                        Image(systemName: "person.fill")
                                            .font(.system(size: 30, weight: .semibold))
                                            .foregroundStyle(pal.muted)
                                    )
                            }

                            Image(systemName: "pencil")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(pal.accentInk)
                                .frame(width: 26, height: 26)
                                .background(Circle().fill(pal.accent))
                                .overlay(Circle().stroke(pal.bg1, lineWidth: 2))
                                .offset(x: 6, y: 6)
                        }
                    }
                    .buttonStyle(.plain)

                    Text(store.state.profile.fullName)
                        .font(.fa(16, bold: true))
                        .foregroundStyle(pal.text)

                    if !store.state.profile.photo.isEmpty {
                        Button("حذف عکس") {
                            store.state.profile.photo = Data()
                            Notify.buzz()
                        }
                        .buttonStyle(.softSmall)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)

                HStack(spacing: 8) {
                    profileStat("قد (cm)", store.state.profile.height > 0 ? FA.one(store.state.profile.height) : "–")
                    profileStat("وزن (kg)", FA.one(store.bodyWeight))
                    profileStat("سن", FA.digits(store.state.profile.age))
                }

                HStack(spacing: 8) {
                    LabeledField("نام") {
                        TextField("تها", text: Binding(
                            get: { store.state.profile.firstName },
                            set: { store.state.profile.firstName = $0 }
                        ))
                        .inputStyle()
                    }
                    LabeledField("نام خانوادگی") {
                        TextField("رحیمی", text: Binding(
                            get: { store.state.profile.lastName },
                            set: { store.state.profile.lastName = $0 }
                        ))
                        .inputStyle()
                    }
                }

                HStack(spacing: 8) {
                    LabeledField("قد (cm)") {
                        TextField("۱۷۸", text: Binding(
                            get: { FA.edit(store.state.profile.height) },
                            set: { store.state.profile.height = FA.number($0) ?? 0 }
                        ))
                        .inputStyle()
                        .keyboardType(.decimalPad)
                    }
                    LabeledField("سن") {
                        TextField("۲۵", text: Binding(
                            get: { FA.edit(store.state.profile.age) },
                            set: { store.state.profile.age = Int(FA.latin($0).filter { $0.isNumber }) ?? 0 }
                        ))
                        .inputStyle()
                        .keyboardType(.numberPad)
                    }
                    LabeledField("جنسیت") {
                        Picker("جنسیت", selection: Binding(
                            get: { store.state.profile.isMale },
                            set: { store.state.profile.isMale = $0 }
                        )) {
                            Text("مرد").tag(true)
                            Text("زن").tag(false)
                        }
                        .pickerStyle(.menu)
                        .tint(pal.accent)
                    }
                }

                HStack(spacing: 8) {
                    LabeledField("دور کمر (cm)") {
                        TextField("۸۵", text: Binding(
                            get: { FA.edit(store.state.profile.waist) },
                            set: { store.state.profile.waist = FA.number($0) ?? 0 }
                        ))
                        .inputStyle()
                        .keyboardType(.decimalPad)
                    }
                    LabeledField("وزن فعلی (kg)") {
                        TextField("۸۰", text: Binding(
                            get: { FA.edit(store.state.weights[store.today] ?? 0) },
                            set: { value in
                                guard let kilograms = FA.number(value), kilograms >= 30, kilograms <= 300 else { return }
                                store.state.weights[store.today] = kilograms
                            }
                        ))
                        .inputStyle()
                        .keyboardType(.decimalPad)
                    }
                }
            }
        }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                guard let data = try? await item.loadTransferable(type: Data.self),
                      let small = shrink(data) else { return }
                store.state.profile.photo = small
                Notify.success()
                toast.show("عکس ذخیره شد")
            }
        }
    }

    private func profileStat(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.fa(17, bold: true))
                .foregroundStyle(pal.text)
            Text(title)
                .font(.fa(10))
                .foregroundStyle(pal.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(pal.fieldFill)
        )
    }

    private func shrink(_ data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let side: CGFloat = 256
        let scale = max(side / max(image.size.width, 1), side / max(image.size.height, 1))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side))
        let output = renderer.image { _ in
            image.draw(in: CGRect(
                x: (side - size.width) / 2,
                y: (side - size.height) / 2,
                width: size.width,
                height: size.height
            ))
        }
        return output.jpegData(compressionQuality: 0.85)
    }

    // MARK: - Goals

    private var goalsCard: some View {
        Card {
            VStack(alignment: .trailing, spacing: 10) {
                Text("🎯 هدف‌ها")
                    .font(.fa(16, bold: true))
                    .foregroundStyle(pal.text)

                HStack(spacing: 8) {
                    LabeledField("هدف آب (لیوان)") {
                        TextField("۸", text: Binding(
                            get: { FA.edit(store.state.goals.water) },
                            set: { store.state.goals.water = max(1, Int(FA.latin($0).filter { $0.isNumber }) ?? 8) }
                        ))
                        .inputStyle()
                        .keyboardType(.numberPad)
                    }
                    LabeledField("حجم هر لیوان (ml)") {
                        TextField("۲۵۰", text: Binding(
                            get: { FA.edit(store.state.goals.glassML) },
                            set: { store.state.goals.glassML = max(50, Int(FA.latin($0).filter { $0.isNumber }) ?? 250) }
                        ))
                        .inputStyle()
                        .keyboardType(.numberPad)
                    }
                }

                HStack(spacing: 8) {
                    LabeledField("هدف خواب (ساعت)") {
                        TextField("۸", text: Binding(
                            get: { FA.edit(store.state.goals.sleep) },
                            set: { store.state.goals.sleep = FA.number($0) ?? 8 }
                        ))
                        .inputStyle()
                        .keyboardType(.decimalPad)
                    }
                    LabeledField("هدف قدم") {
                        TextField("۸۰۰۰", text: Binding(
                            get: { FA.edit(store.state.goals.steps) },
                            set: { store.state.goals.steps = max(500, Int(FA.latin($0).filter { $0.isNumber }) ?? 8000) }
                        ))
                        .inputStyle()
                        .keyboardType(.numberPad)
                    }
                }

                HStack(spacing: 8) {
                    LabeledField("هدف کالری (خالی = خودکار)") {
                        TextField("۲۲۰۰", text: Binding(
                            get: { FA.edit(store.state.goals.kcal) },
                            set: { store.state.goals.kcal = Int(FA.latin($0).filter { $0.isNumber }) ?? 0 }
                        ))
                        .inputStyle()
                        .keyboardType(.numberPad)
                    }
                    LabeledField("هدف پروتئین (خالی = خودکار)") {
                        TextField("۱۴۰", text: Binding(
                            get: { FA.edit(store.state.goals.protein) },
                            set: { store.state.goals.protein = Int(FA.latin($0).filter { $0.isNumber }) ?? 0 }
                        ))
                        .inputStyle()
                        .keyboardType(.numberPad)
                    }
                }
            }
        }
    }

    // MARK: - Training

    private var trainingCard: some View {
        Card {
            VStack(alignment: .trailing, spacing: 10) {
                Text("🏋️ تمرین")
                    .font(.fa(16, bold: true))
                    .foregroundStyle(pal.text)

                LabeledField("وزن میله‌ی هالتر (kg)") {
                    TextField("۲۰", text: Binding(
                        get: { FA.edit(store.state.barWeight) },
                        set: { store.state.barWeight = FA.number($0) ?? 20 }
                    ))
                    .inputStyle()
                    .keyboardType(.decimalPad)
                }

                Text("روزهای استراحت")
                    .font(.fa(12))
                    .foregroundStyle(pal.muted)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 4), spacing: 4) {
                    ForEach(0..<weekdays.count, id: \.self) { day in
                        Button {
                            if store.state.restDays.contains(day) {
                                store.state.restDays.removeAll { $0 == day }
                            } else {
                                store.state.restDays.append(day)
                            }
                            Notify.buzz()
                        } label: {
                            Text(weekdays[day])
                                .font(.fa(11, bold: store.state.restDays.contains(day)))
                                .foregroundStyle(store.state.restDays.contains(day) ? pal.accentInk : pal.text)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule().fill(store.state.restDays.contains(day) ? AnyShapeStyle(pal.accentGradient) : AnyShapeStyle(pal.fieldFill))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Toggle(isOn: Binding(
                    get: { store.state.showTraining },
                    set: { store.state.showTraining = $0 }
                )) {
                    Text("نمایش برنامه تمرین در صفحه اصلی")
                        .font(.fa(13))
                        .foregroundStyle(pal.text)
                }
                .tint(pal.accent)
            }
        }
    }

    // MARK: - Reminders

    private var remindersCard: some View {
        Card {
            VStack(alignment: .trailing, spacing: 10) {
                Text("🔔 یادآورها")
                    .font(.fa(16, bold: true))
                    .foregroundStyle(pal.text)

                Toggle(isOn: Binding(
                    get: { store.state.nudges },
                    set: { value in
                        store.state.nudges = value
                        if value { Notify.request() }
                    }
                )) {
                    Text("یادآورهای هوشمند (غذا، آب، تمرین)")
                        .font(.fa(13))
                        .foregroundStyle(pal.text)
                }
                .tint(pal.accent)

                Button("فعال‌سازی اعلان سیستم") {
                    Notify.request()
                    toast.show("اگر اجازه بدهی، یادآورها می‌رسند")
                }
                .buttonStyle(.soft)

                Subtitle(text: "یادآور استراحت بین ست‌ها و زمان دارو داخل اپ هم کار می‌کند.")
            }
        }
    }

    // MARK: - Widgets

    private var widgetCard: some View {
        Card {
            VStack(alignment: .trailing, spacing: 8) {
                Text("🧩 ویجت صفحه اصلی و صفحه‌ی قفل")
                    .font(.fa(16, bold: true))
                    .foregroundStyle(pal.text)

                Subtitle(text: "صفحه‌ی اصلی را نگه دار و «＋» گوشه‌ی بالا را بزن، بعد «عافیت – امروز» را انتخاب کن. برای صفحه‌ی قفل هم صفحه را نگه دار، «سفارشی‌سازی» و بعد «عافیت» را اضافه کن.", size: 12)

                Button("به‌روزرسانی ویجت‌ها") {
                    WidgetBridge.update(store)
                    toast.show("ویجت‌ها به‌روز شد")
                }
                .buttonStyle(.softSmall)
            }
        }
    }

    // MARK: - Appearance

    private var appearanceCard: some View {
        Card {
            VStack(alignment: .trailing, spacing: 12) {
                Text("🎨 ظاهر")
                    .font(.fa(16, bold: true))
                    .foregroundStyle(pal.text)

                HStack {
                    Text("حالت نمایش")
                        .font(.fa(13))
                        .foregroundStyle(pal.text)
                    Spacer()
                    HStack(spacing: 3) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Button {
                                store.state.mode = mode
                                Notify.buzz()
                            } label: {
                                Text(mode.title)
                                    .font(.fa(12, bold: store.state.mode == mode))
                                    .foregroundStyle(store.state.mode == mode ? pal.accentInk : pal.text)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule().fill(store.state.mode == mode ? AnyShapeStyle(pal.accentGradient) : AnyShapeStyle(Color.clear))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(3)
                    .background(Capsule().fill(pal.fieldFill))
                }

                HStack {
                    Text("تم رنگی")
                        .font(.fa(13))
                        .foregroundStyle(pal.text)
                    Spacer()
                    HStack(spacing: 9) {
                        ForEach(ThemeColor.allCases) { theme in
                            Button {
                                store.state.theme = theme
                                Notify.buzz()
                            } label: {
                                Circle()
                                    .fill(theme.swatch)
                                    .frame(width: 28, height: 28)
                                    .overlay(
                                        Circle().stroke(store.state.theme == theme ? pal.text : Color.clear, lineWidth: 2)
                                    )
                                    .scaleEffect(store.state.theme == theme ? 1.1 : 1)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Subtitle(text: "روشن، تاریک یا خودکار (هم‌پای سیستم).")
            }
        }
    }

    // MARK: - Data

    private var dataCard: some View {
        Card {
            VStack(alignment: .trailing, spacing: 10) {
                Text("📤 داده‌ها")
                    .font(.fa(16, bold: true))
                    .foregroundStyle(pal.text)
                Subtitle(text: "گزارش تصویری برای مربی یا پزشک، و پشتیبان‌گیری از داده‌ها.")

                HStack(spacing: 8) {
                    Button("گزارش تصویری") { showReport = true }
                        .buttonStyle(.softPrimary)

                    Button("خروجی JSON") {
                        backup = Persistence.exportURL(store.state)
                        toast.show("فایل پشتیبان آماده است")
                    }
                    .buttonStyle(.soft)

                    Button("ورود فایل پشتیبان") { showImport = true }
                        .buttonStyle(.soft)
                }

                if let backup {
                    ShareLink(item: backup) {
                        Text("اشتراک فایل پشتیبان")
                            .font(.fa(13))
                            .foregroundStyle(pal.accentInk)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(pal.accentGradient))
                    }
                }

                Button("پاک‌سازی همه‌ی داده‌ها") { showReset = true }
                    .buttonStyle(.soft)
                    .foregroundStyle(pal.danger)
            }
        }
        .sheet(isPresented: $showReport) {
            ReportSheet()
        }
        .fileImporter(isPresented: $showImport, allowedContentTypes: [.json]) { result in
            importBackup(result)
        }
        .alert("پاک‌سازی همه‌ی داده‌ها", isPresented: $showReset) {
            Button("پاک کن", role: .destructive) {
                store.replace(AppState())
                store.state.onboarded = true
                toast.show("همه‌ی داده‌ها پاک شد")
            }
            Button("انصراف", role: .cancel) {}
        } message: {
            Text("همه‌ی تمرین‌ها، غذاها، خواب و داروها پاک می‌شوند. این کار برگشت‌پذیر نیست.")
        }
    }

    private func importBackup(_ result: Result<URL, Error>) {
        guard case let .success(url) = result else {
            toast.show("فایل باز نشد")
            return
        }
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }

        guard let data = try? Data(contentsOf: url),
              let restored = try? JSONDecoder().decode(AppState.self, from: data) else {
            toast.show("فایل پشتیبان معتبر نیست")
            return
        }
        store.replace(restored)
        Notify.success()
        toast.show("پشتیبان بازیابی شد")
    }

    private var footer: some View {
        VStack(spacing: 4) {
            Text("عافیت · v\(AppInfo.version)")
                .font(.fa(12))
                .foregroundStyle(pal.muted)
            Text("Designed by Taha")
                .font(.system(size: 11))
                .foregroundStyle(pal.muted)
        }
        .padding(.top, 8)
        .frame(maxWidth: .infinity)
    }
}
