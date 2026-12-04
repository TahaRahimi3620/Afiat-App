//
//  Persian.swift
//  Afiat
//
//  Persian digits, Jalali dates and duration helpers
//

import Foundation

enum FA {

    static let persianDigits: [Character] = ["۰", "۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹"]

    // MARK: - Digits

    static func digits(_ text: String) -> String {
        var out = ""
        out.reserveCapacity(text.count)
        for character in text {
            if let value = character.wholeNumberValue, (0...9).contains(value) {
                out.append(persianDigits[value])
            } else {
                out.append(character)
            }
        }
        return out
    }

    static func digits(_ value: Int) -> String { digits(String(value)) }

    static func latin(_ text: String) -> String {
        var out = ""
        out.reserveCapacity(text.count)
        for character in text {
            if let value = character.wholeNumberValue, (0...9).contains(value) {
                out.append(Character(String(value)))
            } else if character == "٫" {
                out.append(".")
            } else if character == "٬" || character == "،" {
                out.append(",")
            } else {
                out.append(character)
            }
        }
        return out
    }

    // MARK: - Numbers

    /// Rounded, Persian digits (72.4 → ۷۲)
    static func whole(_ value: Double) -> String {
        digits(String(Int(value.rounded())))
    }

    /// One decimal at most, Persian digits (72.5 → ۷۲٫۵ , 72.0 → ۷۲)
    static func one(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10
        if rounded == rounded.rounded() {
            return digits(String(Int(rounded)))
        }
        let text = String(format: "%.1f", rounded).replacingOccurrences(of: ".", with: "٫")
        return digits(text)
    }

    /// Plain Latin text for an editable text field
    static func edit(_ value: Double) -> String {
        if value == 0 { return "" }
        let rounded = (value * 10).rounded() / 10
        if rounded == rounded.rounded() { return String(Int(rounded)) }
        return String(format: "%.1f", rounded)
    }

    static func edit(_ value: Int) -> String { value == 0 ? "" : String(value) }

    static func number(_ text: String) -> Double? {
        let cleaned = latin(text)
            .replacingOccurrences(of: "٬", with: "")
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return nil }
        return Double(cleaned)
    }

    /// First number inside a reps string: "8-10" → 8 , "۶۰ ثانیه" → 60
    static func repsDefault(_ text: String) -> Int {
        let numbers = latin(text).compactMap { $0.wholeNumberValue }
        guard !numbers.isEmpty else { return 8 }
        var value = 0
        for digit in numbers {
            value = value * 10 + digit
            if value > 300 { break }
        }
        return max(1, value)
    }

    // MARK: - Dates

    private static let keyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static func key(_ date: Date) -> String { keyFormatter.string(from: date) }

    static func date(_ key: String) -> Date {
        keyFormatter.date(from: key) ?? Date()
    }

    static func today() -> String { key(Date()) }

    static func add(to key: String, days: Int) -> String {
        let date = Calendar.current.date(byAdding: .day, value: days, to: self.date(key)) ?? Date()
        return self.key(date)
    }

    private static func formatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "fa_IR")
        formatter.calendar = Calendar(identifier: .persian)
        formatter.dateFormat = format
        return formatter
    }

    private static let jalali = formatter("yyyy/MM/dd")
    private static let jalaliShort = formatter("d MMM")
    private static let jalaliDay = formatter("d")
    private static let long = formatter("EEEE d MMMM")
    private static let weekday = formatter("EEEE")

    static func dateText(_ date: Date) -> String { jalali.string(from: date) }
    static func dateText(_ key: String) -> String { jalali.string(from: self.date(key)) }
    static func shortText(_ key: String) -> String { jalaliShort.string(from: date(key)) }
    static func dayText(_ key: String) -> String { jalaliDay.string(from: date(key)) }
    static func longText(_ date: Date = Date()) -> String { long.string(from: date) }
    static func weekdayName(_ date: Date = Date()) -> String { weekday.string(from: date) }

    // MARK: - Durations

    /// "7:30" or "7.5" → 450 minutes
    static func minutes(_ text: String) -> Int {
        let trimmed = latin(text).trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return 0 }
        let pieces = trimmed.split(separator: ":", omittingEmptySubsequences: false)
        if pieces.count == 2, let hours = Int(pieces[0]), let mins = Int(pieces[1]) {
            return max(0, hours * 60 + mins)
        }
        let value = Double(trimmed.replacingOccurrences(of: ",", with: ".")) ?? 0
        return Int((value * 60).rounded())
    }

    /// 450 → "۷:۳۰"
    static func hoursText(_ minutes: Int) -> String {
        let total = max(0, minutes)
        return digits("\(total / 60):" + String(format: "%02d", total % 60))
    }

    /// "08:00, 21:00" → ["08:00", "21:00"]
    static func clockTimes(_ text: String) -> [String] {
        var result: [String] = []
        let cleaned = latin(text)
        for token in cleaned.split(whereSeparator: { $0 == "," || $0 == " " || $0 == "؛" || $0 == ";" }) {
            let piece = token.trimmingCharacters(in: .whitespaces)
            guard !piece.isEmpty else { continue }
            let parts = piece.split(separator: ":", omittingEmptySubsequences: false)
            var hour: Int
            var minute: Int
            if parts.count == 2 {
                guard let h = Int(parts[0]), let m = Int(parts[1]) else { continue }
                hour = h
                minute = m
            } else {
                let digits = piece.compactMap { $0.wholeNumberValue }
                if digits.count == 1 {
                    hour = digits[0]
                    minute = 0
                } else if digits.count == 2 {
                    hour = digits[0] * 10 + digits[1]
                    minute = 0
                } else if digits.count >= 3 {
                    hour = digits[0]
                    minute = digits[1] * 10 + digits[2]
                } else {
                    continue
                }
            }
            guard (0..<24).contains(hour), (0..<60).contains(minute) else { continue }
            let value = String(format: "%02d:%02d", hour, minute)
            if !result.contains(value) { result.append(value) }
        }
        return result.sorted()
    }

    static func now() -> String {
        let components = Calendar.current.dateComponents([.hour, .minute], from: Date())
        return String(format: "%02d:%02d", components.hour ?? 0, components.minute ?? 0)
    }

    /// 22 → "۲۲:۰۰"
    static func clockText(_ value: String) -> String { digits(value) }
}
