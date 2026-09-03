import AVFoundation
import Foundation
import SpeakCore

enum SpeechDriverError: Error, CustomStringConvertible {
    case missingVoice(language: String, attempted: [String])

    var description: String {
        switch self {
        case let .missingVoice(language, attempted):
            return "No \(language) voice was found. Tried: \(attempted.joined(separator: ", "))."
        }
    }
}

private let persianVoiceIDs = [
    "com.apple.voice.enhanced.fa-IR.Dariush",
    "com.apple.voice.compact.fa-IR.Dariush"
]

private let englishVoiceIDs = [
    "com.apple.voice.enhanced.en-US.Evan",
    "com.apple.voice.compact.en-US.Evan"
]

private func voice(for language: SpeechLanguage) throws -> AVSpeechSynthesisVoice {
    let identifiers = language == .persian ? persianVoiceIDs : englishVoiceIDs
    for identifier in identifiers {
        if let voice = AVSpeechSynthesisVoice(identifier: identifier) {
            return voice
        }
    }

    let languageCode = language == .persian ? "fa-IR" : "en-US"
    if let voice = AVSpeechSynthesisVoice(language: languageCode) {
        return voice
    }

    throw SpeechDriverError.missingVoice(
        language: language.rawValue,
        attempted: identifiers + [languageCode]
    )
}

// AVSpeechSynthesizer and its delegate callbacks stay on this process's main run loop.
final class SpeechDriver: NSObject, AVSpeechSynthesizerDelegate, @unchecked Sendable {
    private let synthesizer = AVSpeechSynthesizer()
    private var queue: [SpeechSegment] = []
    private var currentSegment: SpeechSegment?
    private var currentUtteranceText = ""
    private var lastSpokenRange = NSRange(location: 0, length: 0)
    private var restartForRateChange = false
    private var stoppedByUser = false
    private var debug = false
    private var completion: ((Bool) -> Void)?
    private(set) var rateMultiplier: Double = 1

    var isPaused: Bool { synthesizer.isPaused }
    var isSpeaking: Bool { synthesizer.isSpeaking }

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(
        _ segments: [SpeechSegment],
        rateMultiplier: Double,
        debug: Bool,
        completion: @escaping (Bool) -> Void
    ) throws {
        for language in Set(segments.map(\.language)) {
            _ = try voice(for: language)
        }

        self.rateMultiplier = Self.sanitizedRateMultiplier(rateMultiplier)
        self.debug = debug
        self.completion = completion
        stoppedByUser = false
        queue = segments.flatMap(Self.chunk)
        speakNext()
    }

    func setRateMultiplier(_ value: Double) {
        let newValue = Self.sanitizedRateMultiplier(value)
        guard newValue != rateMultiplier else { return }
        rateMultiplier = newValue
        guard currentSegment != nil, synthesizer.isSpeaking, !synthesizer.isPaused else { return }

        restartForRateChange = true
        if !synthesizer.stopSpeaking(at: .word) {
            restartForRateChange = false
        }
    }

    @discardableResult
    func togglePause() -> Bool {
        if synthesizer.isPaused {
            _ = synthesizer.continueSpeaking()
            return false
        }

        _ = synthesizer.pauseSpeaking(at: .word)
        return true
    }

    func stop() {
        stoppedByUser = true
        restartForRateChange = false
        queue.removeAll()
        if !synthesizer.stopSpeaking(at: .immediate) {
            finish(success: true)
        }
    }

    private func speakNext() {
        guard !queue.isEmpty else {
            finish(success: !stoppedByUser)
            return
        }

        let segment = queue.removeFirst()
        currentSegment = segment
        currentUtteranceText = segment.text
        lastSpokenRange = NSRange(location: 0, length: 0)

        do {
            let selectedVoice = try voice(for: segment.language)
            let utterance = AVSpeechUtterance(string: segment.text)
            utterance.voice = selectedVoice
            utterance.rate = Self.utteranceRate(for: rateMultiplier)

            if debug {
                FileHandle.standardError.write(
                    Data(
                        (
                            "[\(segment.language.rawValue)] \(selectedVoice.identifier) "
                                + "@ \(rateMultiplier)x: \(segment.text)\n"
                        ).utf8
                    )
                )
            }

            synthesizer.speak(utterance)
        } catch {
            FileHandle.standardError.write(Data("speak: \(error)\n".utf8))
            finish(success: false)
        }
    }

    private func finish(success: Bool) {
        currentSegment = nil
        currentUtteranceText = ""
        queue.removeAll()
        guard let completion else { return }
        self.completion = nil
        completion(success)
    }

    func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        willSpeakRangeOfSpeechString characterRange: NSRange,
        utterance: AVSpeechUtterance
    ) {
        lastSpokenRange = characterRange
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        currentSegment = nil
        currentUtteranceText = ""
        speakNext()
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        if restartForRateChange, let segment = currentSegment {
            restartForRateChange = false
            let text = currentUtteranceText as NSString
            let restartLocation = min(lastSpokenRange.location, text.length)
            let remainder = text.substring(from: restartLocation)
            if !remainder.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                queue.insert(
                    SpeechSegment(language: segment.language, text: remainder),
                    at: 0
                )
            }
            currentSegment = nil
            currentUtteranceText = ""
            speakNext()
            return
        }

        currentSegment = nil
        currentUtteranceText = ""
        finish(success: stoppedByUser)
    }

    private static func utteranceRate(for multiplier: Double) -> Float {
        min(
            AVSpeechUtteranceMaximumSpeechRate,
            max(
                AVSpeechUtteranceMinimumSpeechRate,
                AVSpeechUtteranceDefaultSpeechRate * Float(multiplier)
            )
        )
    }

    private static func sanitizedRateMultiplier(_ value: Double) -> Double {
        [1.0, 1.25, 1.5, 2.0].min(by: { abs($0 - value) < abs($1 - value) }) ?? 1
    }

    private static func chunk(_ segment: SpeechSegment) -> [SpeechSegment] {
        var chunks: [SpeechSegment] = []
        var current = ""
        let boundaries: Set<Character> = ["\n", ".", "!", "?", "؟", "؛"]

        func commit() {
            guard !current.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                current = ""
                return
            }
            chunks.append(SpeechSegment(language: segment.language, text: current))
            current = ""
        }

        for character in segment.text {
            current.append(character)
            if boundaries.contains(character) {
                commit()
            } else if current.count >= 280, character.isWhitespace {
                commit()
            }
        }
        commit()
        return chunks
    }
}
