import Foundation

enum Money {
    static func symbol(_ currency: String?) -> String {
        switch (currency ?? "").uppercased() {
        case "USD": return "$"
        case "EUR": return "€"
        case "KZT": return "₸"
        case "UAH": return "₴"
        case "RUB": return "₽"
        default: return (currency ?? "").uppercased()
        }
    }

    /// Форматирует сумму в копейках/центах.
    static func format(_ cents: Int?, _ currency: String?) -> String {
        guard let cents else { return "—" }
        let code = (currency ?? "RUB").uppercased()
        switch code {
        case "RUB":
            return thousands(Int((Double(cents) / 100.0).rounded())) + " ₽"
        case "KZT":
            return thousands(Int((Double(cents) / 100.0).rounded())) + " ₸"
        case "UAH":
            return thousands(Int((Double(cents) / 100.0).rounded())) + " ₴"
        case "USD":
            return "$" + decimal(cents)
        case "EUR":
            return "€" + decimal(cents)
        default:
            return decimal(cents) + " " + code
        }
    }

    static func decimal(_ cents: Int) -> String {
        let sign = cents < 0 ? "-" : ""
        let value = abs(cents)
        let major = value / 100
        let minor = value % 100
        return sign + String(major) + "." + (minor < 10 ? "0" + String(minor) : String(minor))
    }

    static func thousands(_ value: Int) -> String {
        let sign = value < 0 ? "-" : ""
        let digits = Array(String(abs(value)))
        var out = ""
        for (i, ch) in digits.enumerated() {
            if i > 0 && (digits.count - i) % 3 == 0 { out.append(" ") }
            out.append(ch)
        }
        return sign + out
    }

    /// Экономия от скидки в копейках/центах.
    static func savingsFromDiscount(_ finalCents: Int?, _ discountPercent: Int) -> Int? {
        guard let finalCents, finalCents > 0, discountPercent >= 1, discountPercent <= 99 else { return nil }
        let original = Int((Double(finalCents) * 100.0 / Double(100 - discountPercent)).rounded())
        let savings = original - finalCents
        return savings > 0 ? savings : nil
    }

    static func editableAmount(_ cents: Int?, _ currency: String?) -> String {
        guard let cents else { return "" }
        let code = (currency ?? "RUB").uppercased()
        if code == "RUB" || code == "KZT" || code == "UAH" { return String(cents / 100) }
        if cents % 100 == 0 { return String(cents / 100) }
        return decimal(cents)
    }

    static func parseTarget(_ input: String, _ currency: String?) -> Int? {
        let code = (currency ?? "RUB").uppercased()
        let cleaned = input.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
        if cleaned.isEmpty { return nil }
        if code == "RUB" || code == "KZT" || code == "UAH" {
            let digits = cleaned.filter { $0.isNumber }
            guard let value = Int(digits), value > 0 else { return nil }
            return value * 100
        }
        guard cleaned.range(of: "^\\d{0,6}(\\.\\d{0,2})?$", options: .regularExpression) != nil else { return nil }
        guard let value = Double(cleaned), value > 0 else { return nil }
        let cents = Int((value * 100.0).rounded())
        return cents > 0 ? cents : nil
    }

    static func filterTargetInput(_ input: String, _ currency: String?) -> String {
        let code = (currency ?? "RUB").uppercased()
        if code == "RUB" || code == "KZT" || code == "UAH" {
            return String(input.filter { $0.isNumber }.prefix(7))
        }
        let normalized = input.replacingOccurrences(of: ",", with: ".").filter { $0.isNumber || $0 == "." }
        guard let dot = normalized.firstIndex(of: ".") else { return String(normalized.prefix(6)) }
        let intPart = String(normalized[..<dot].prefix(6))
        let fracPart = String(normalized[normalized.index(after: dot)...].filter { $0.isNumber }.prefix(2))
        return intPart + "." + fracPart
    }
}
