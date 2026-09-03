import Foundation

enum PlaybackRates {
    static let supported = [1.0, 1.1, 1.15, 1.25]

    static var defaultValue: Double { supported[0] }

    static var labels: [String] {
        supported.map { "\(displayText(for: $0))×" }
    }

    static var usageText: String {
        supported.map(displayText).joined(separator: "|")
    }

    static var choiceText: String {
        let choices = supported.map(displayText)
        guard let last = choices.last else { return "" }
        guard choices.count > 1 else { return last }
        return "\(choices.dropLast().joined(separator: ", ")), or \(last)"
    }

    static func closest(to value: Double) -> Double {
        supported.min(by: { abs($0 - value) < abs($1 - value) }) ?? defaultValue
    }

    private static func displayText(for rate: Double) -> String {
        rate.rounded() == rate ? String(Int(rate)) : String(rate)
    }
}
