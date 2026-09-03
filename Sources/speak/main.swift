import AVFoundation
import AppKit
import Foundation
import SpeakCore

private struct Options {
    var cleanMarkdown = true
    var dryRun = false
    var debug = false
    var showControls = true
    var rate = storedRate()
    var pronunciationPath: String?
    var textArguments: [String] = []
}

private enum CommandError: Error, CustomStringConvertible {
    case invalidRate(String)
    case missingValue(String)
    case pronunciationFile(String)

    var description: String {
        switch self {
        case let .invalidRate(value):
            return "Unsupported rate '\(value)'. Choose \(PlaybackRates.choiceText)."
        case let .missingValue(option):
            return "Missing value after \(option)."
        case let .pronunciationFile(message):
            return message
        }
    }
}

private func storedRate() -> Double {
    let value = UserDefaults.standard.double(forKey: "Speak.playbackRate")
    return PlaybackRates.supported.contains(value) ? value : PlaybackRates.defaultValue
}

private func parseRate(_ source: String) throws -> Double {
    guard let rate = Double(source), PlaybackRates.supported.contains(rate) else {
        throw CommandError.invalidRate(source)
    }
    return rate
}

private func parseOptions() throws -> Options {
    var options = Options()
    let arguments = Array(CommandLine.arguments.dropFirst())
    var index = 0

    while index < arguments.count {
        let argument = arguments[index]
        switch argument {
        case "--no-markdown": options.cleanMarkdown = false
        case "--dry-run": options.dryRun = true
        case "--debug": options.debug = true
        case "--no-controls": options.showControls = false
        case "--rate":
            index += 1
            guard index < arguments.count else { throw CommandError.missingValue("--rate") }
            options.rate = try parseRate(arguments[index])
        case "--pronunciations":
            index += 1
            guard index < arguments.count else {
                throw CommandError.missingValue("--pronunciations")
            }
            options.pronunciationPath = arguments[index]
        case "--help", "-h":
            print(
                "Usage: speak [--no-markdown] [--dry-run] [--debug] "
                    + "[--no-controls] [--rate \(PlaybackRates.usageText)] "
                    + "[--pronunciations path] [text]"
            )
            print("With no text argument, speak reads UTF-8 text from standard input.")
            exit(EXIT_SUCCESS)
        default:
            if argument.hasPrefix("--rate=") {
                options.rate = try parseRate(String(argument.dropFirst("--rate=".count)))
            } else if argument.hasPrefix("--pronunciations=") {
                options.pronunciationPath = String(argument.dropFirst("--pronunciations=".count))
            } else {
                options.textArguments.append(argument)
            }
        }
        index += 1
    }
    return options
}

private func inputText(for options: Options) -> String {
    if !options.textArguments.isEmpty {
        return options.textArguments.joined(separator: " ")
    }
    return String(data: FileHandle.standardInput.readDataToEndOfFile(), encoding: .utf8) ?? ""
}

private func pronunciationDictionary(for options: Options) throws -> PronunciationDictionary {
    let defaultPath = ("~/Library/Application Support/Speak/pronunciations.json" as NSString)
        .expandingTildeInPath
    let path = options.pronunciationPath.map {
        ($0 as NSString).expandingTildeInPath
    } ?? defaultPath

    if options.pronunciationPath == nil, !FileManager.default.fileExists(atPath: path) {
        return .builtIn
    }

    do {
        let custom = try PronunciationDictionary(contentsOf: URL(fileURLWithPath: path))
        return PronunciationDictionary.builtIn.merging(custom)
    } catch {
        throw CommandError.pronunciationFile(
            "Could not load pronunciation file at \(path): \(error)"
        )
    }
}

private let options: Options
do {
    options = try parseOptions()
} catch {
    FileHandle.standardError.write(Data("speak: \(error)\n".utf8))
    exit(EXIT_FAILURE)
}

let source = inputText(for: options)
let dictionary: PronunciationDictionary
do {
    dictionary = try pronunciationDictionary(for: options)
} catch {
    FileHandle.standardError.write(Data("speak: \(error)\n".utf8))
    exit(EXIT_FAILURE)
}

let plan = SpeechPlan(
    source: source,
    cleanMarkdown: options.cleanMarkdown,
    pronunciationDictionary: dictionary
)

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
    if options.showControls {
        let application = NSApplication.shared
        application.setActivationPolicy(.accessory)
        let panel = PlaybackPanelController(driver: driver, initialRate: options.rate)
        try panel.start(segments: plan.segments, rate: options.rate, debug: options.debug)
        application.run()
        exit(panel.succeeded ? EXIT_SUCCESS : EXIT_FAILURE)
    }

    var succeeded = false
    var finished = false
    try driver.speak(
        plan.segments,
        rateMultiplier: options.rate,
        debug: options.debug
    ) { success in
        succeeded = success
        finished = true
    }
    while !finished {
        RunLoop.current.run(mode: .default, before: Date(timeIntervalSinceNow: 0.1))
    }
    exit(succeeded ? EXIT_SUCCESS : EXIT_FAILURE)
} catch {
    FileHandle.standardError.write(Data("speak: \(error)\n".utf8))
    exit(EXIT_FAILURE)
}
