import AVFoundation
import Foundation
import SpeakCore

private struct Options {
    var cleanMarkdown = true
    var dryRun = false
    var debug = false
    var textArguments: [String] = []
}

private enum CommandError: Error, CustomStringConvertible {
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

private func parseOptions() -> Options {
    var options = Options()
    for argument in CommandLine.arguments.dropFirst() {
        switch argument {
        case "--no-markdown": options.cleanMarkdown = false
        case "--dry-run": options.dryRun = true
        case "--debug": options.debug = true
        case "--help", "-h":
            print("Usage: speak [--no-markdown] [--dry-run] [--debug] [text]")
            print("With no text argument, speak reads UTF-8 text from standard input.")
            exit(EXIT_SUCCESS)
        default: options.textArguments.append(argument)
        }
    }
    return options
}

private func inputText(for options: Options) -> String {
    if !options.textArguments.isEmpty {
        return options.textArguments.joined(separator: " ")
    }
    return String(data: FileHandle.standardInput.readDataToEndOfFile(), encoding: .utf8) ?? ""
}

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

    throw CommandError.missingVoice(language: language.rawValue, attempted: identifiers + [languageCode])
}

// AVSpeechSynthesizer and its delegate callbacks stay on this CLI's main run loop.
private final class SpeechDriver: NSObject, AVSpeechSynthesizerDelegate, @unchecked Sendable {
    private let synthesizer = AVSpeechSynthesizer()
    private var outstanding = 0
    private(set) var failed = false

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ segments: [SpeechSegment], debug: Bool) throws {
        for segment in segments {
            let selectedVoice = try voice(for: segment.language)
            let utterance = AVSpeechUtterance(string: segment.text)
            utterance.voice = selectedVoice
            utterance.rate = AVSpeechUtteranceDefaultSpeechRate
            outstanding += 1

            if debug {
                FileHandle.standardError.write(
                    Data("[\(segment.language.rawValue)] \(selectedVoice.identifier): \(segment.text)\n".utf8)
                )
            }
            synthesizer.speak(utterance)
        }

        while outstanding > 0 {
            RunLoop.current.run(mode: .default, before: Date(timeIntervalSinceNow: 0.1))
        }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        outstanding -= 1
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        failed = true
        outstanding -= 1
    }
}

private let options = parseOptions()
let source = inputText(for: options)
let plan = SpeechPlan(source: source, cleanMarkdown: options.cleanMarkdown)

guard !plan.segments.isEmpty else {
    FileHandle.standardError.write(Data("speak: no readable text was supplied\n".utf8))
    exit(EXIT_FAILURE)
}

if options.dryRun {
    for segment in plan.segments {
        print("[\(segment.language.rawValue)] \(segment.text)")
    }
    exit(EXIT_SUCCESS)
}

do {
    let driver = SpeechDriver()
    try driver.speak(plan.segments, debug: options.debug)
    exit(driver.failed ? EXIT_FAILURE : EXIT_SUCCESS)
} catch {
    FileHandle.standardError.write(Data("speak: \(error)\n".utf8))
    exit(EXIT_FAILURE)
}
