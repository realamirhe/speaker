import Foundation

enum PersianNumberWords {
    private static let small: [Int: String] = [
        0: "صفر",
        1: "یک",
        2: "دو",
        3: "سه",
        4: "چهار",
        5: "پنج",
        6: "شش",
        7: "هفت",
        8: "هشت",
        9: "نه",
        10: "ده",
        11: "یازده",
        12: "دوازده",
        13: "سیزده",
        14: "چهارده",
        15: "پانزده",
        16: "شانزده",
        17: "هفده",
        18: "هجده",
        19: "نوزده"
    ]

    private static let tens: [Int: String] = [
        20: "بیست",
        30: "سی",
        40: "چهل",
        50: "پنجاه",
        60: "شصت",
        70: "هفتاد",
        80: "هشتاد",
        90: "نود"
    ]

    private static let hundreds: [Int: String] = [
        100: "صد",
        200: "دویست",
        300: "سیصد",
        400: "چهارصد",
        500: "پانصد",
        600: "ششصد",
        700: "هفتصد",
        800: "هشتصد",
        900: "نهصد"
    ]

    private static let specialOrdinals: [Int: String] = [
        1: "اول",
        2: "دوم",
        3: "سوم"
    ]

    static func cardinal(_ value: Int) -> String {
        guard value >= 0, value < 1_000 else {
            return String(value)
        }

        if let word = small[value] {
            return word
        }

        if value < 100 {
            let tensValue = value / 10 * 10
            let remainder = value % 10
            return join(tens[tensValue], remainder == 0 ? nil : cardinal(remainder))
        }

        let hundredsValue = value / 100 * 100
        let remainder = value % 100
        return join(hundreds[hundredsValue], remainder == 0 ? nil : cardinal(remainder))
    }

    static func ordinal(_ value: Int) -> String {
        if let special = specialOrdinals[value] {
            return special
        }
        return cardinal(value) + "م"
    }

    private static func join(_ first: String?, _ second: String?) -> String {
        [first, second].compactMap { $0 }.joined(separator: " و ")
    }
}
