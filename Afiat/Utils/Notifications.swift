//
//  Notifications.swift
//  Afiat
//
//  Local notifications and haptics
//

import Foundation
import UserNotifications
import UIKit

enum Notify {

    static func request() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    static func authorizationStatus() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    static func send(title: String = "عافیت", body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1.5, repeats: false)
        )
        UNUserNotificationCenter.current().add(request)
    }

    static func schedule(seconds: TimeInterval, body: String, identifier: String? = nil) {
        let content = UNMutableNotificationContent()
        content.title = "عافیت"
        content.body = body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
        let request = UNNotificationRequest(
            identifier: identifier ?? "afiat-\(Int(Date().timeIntervalSince1970))",
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }

    static func cancel(_ identifier: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }

    static func buzz() {
        let generator = UIImpactFeedbackGenerator(style: .rigid)
        generator.impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

@MainActor
final class RestTimer: ObservableObject {

    @Published private(set) var remaining = 0
    @Published private(set) var running = false

    private var task: Task<Void, Never>?
    private var notificationID: String?

    func start(_ seconds: Int) {
        let length = max(1, seconds)
        stop()
        running = true
        remaining = length
        Notify.buzz()

        let identifier = "afiat-rest-\(Int(Date().timeIntervalSince1970))"
        notificationID = identifier
        Notify.schedule(seconds: TimeInterval(length), body: "استراحتت تموم شد 💪 بریم سراغ ست بعدی!", identifier: identifier)
        LiveWorkout.shared.rest(until: Date().addingTimeInterval(TimeInterval(length)))

        task = Task { [weak self] in
            for _ in 0..<length {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                guard let self else { return }
                self.remaining = max(0, self.remaining - 1)
            }
            if Task.isCancelled { return }
            self?.finish()
        }
    }

    private func finish() {
        running = false
        remaining = 0
        LiveWorkout.shared.rest(until: nil)
        Notify.success()
    }

    func stop() {
        task?.cancel()
        task = nil
        if let identifier = notificationID {
            Notify.cancel(identifier)
            notificationID = nil
        }
        running = false
        remaining = 0
        LiveWorkout.shared.rest(until: nil)
    }

    var clock: String { FA.hoursText(remaining) }
}

@MainActor
final class ToastCenter: ObservableObject {

    @Published var message: String?

    private var task: Task<Void, Never>?

    func show(_ text: String, seconds: Double = 2.4) {
        message = text
        task?.cancel()
        task = Task {
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            if Task.isCancelled { return }
            self.message = nil
        }
    }
}
