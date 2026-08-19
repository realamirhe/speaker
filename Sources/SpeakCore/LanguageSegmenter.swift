import Foundation

public enum SpeechLanguage: String, Sendable {
    case persian
    case english
}

public struct SpeechSegment: Equatable, Sendable {
    public let language: SpeechLanguage
    public let text: String

    public init(language: SpeechLanguage, text: String) {
        self.language = language
        self.text = text
    }
}

public struct LanguageSegmenter: Sendable {
    public init() {}

    public func segment(_ source: String) -> [SpeechSegment] {
        var result: [SpeechSegment] = []
        var currentLanguage: SpeechLanguage?
        var currentText = ""
        var pendingNeutral = ""

        func commit(_ language: SpeechLanguage, _ text: String, into result: inout [SpeechSegment]) {
            guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            result.append(SpeechSegment(language: language, text: text))
        }

        for character in source {
            guard let language = language(of: character) else {
                pendingNeutral.append(character)
                continue
            }

            if let active = currentLanguage {
                currentText.append(pendingNeutral)
                pendingNeutral = ""

                if active != language {
                    commit(active, currentText, into: &result)
                    currentText = ""
                }
            } else {
                currentText.append(pendingNeutral)
                pendingNeutral = ""
            }

            currentLanguage = language
            currentText.append(character)
        }

        if let active = currentLanguage {
            commit(active, currentText + pendingNeutral, into: &result)
        } else if !pendingNeutral.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            // Punctuation-only input is harmlessly routed through Dariush.
            commit(.persian, pendingNeutral, into: &result)
        }

        return result
    }

    private func language(of character: Character) -> SpeechLanguage? {
        if character.unicodeScalars.contains(where: { Self.isArabicScript($0.value) }) {
            // This deliberately includes Persian, Arabic, Urdu, and other Arabic-script
            // characters. The user requested that none of them select an Arabic voice.
            return .persian
        }

        if character.unicodeScalars.contains(where: { Self.isLatin($0.value) }) {
            return .english
        }

        return nil
    }

    private static func isArabicScript(_ value: UInt32) -> Bool {
        switch value {
        case 0x0600...0x06FF,
             0x0750...0x077F,
             0x0870...0x089F,
             0x08A0...0x08FF,
             0xFB50...0xFDFF,
             0xFE70...0xFEFF,
             0x10E60...0x10E7F,
             0x1EE00...0x1EEFF:
            return true
        default:
            return false
        }
    }

    private static func isLatin(_ value: UInt32) -> Bool {
        switch value {
        case 0x0041...0x005A,
             0x0061...0x007A,
             0x00C0...0x024F,
             0x1E00...0x1EFF:
            return true
        default:
            return false
        }
    }
}
