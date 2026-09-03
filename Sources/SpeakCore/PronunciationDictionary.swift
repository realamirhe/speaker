import Foundation

public enum PronunciationDictionaryError: Error, CustomStringConvertible {
    case invalidFormat

    public var description: String {
        switch self {
        case .invalidFormat:
            return "The pronunciation file must be a JSON object whose keys and values are strings."
        }
    }
}

public struct PronunciationDictionary: Sendable {
    public static let builtIn = PronunciationDictionary(entries: [
        "API": "اِی پی آی",
        "JSON": "جِی سان",
        "README": "رید می",
        "Python": "پایتون"
    ])

    public let entries: [String: String]

    public init(entries: [String: String] = [:]) {
        self.entries = entries.filter { !$0.key.isEmpty }
    }

    public init(contentsOf url: URL) throws {
        let data = try Data(contentsOf: url)
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              object.values.allSatisfy({ $0 is String }) else {
            throw PronunciationDictionaryError.invalidFormat
        }
        entries = object.compactMapValues { $0 as? String }.filter { !$0.key.isEmpty }
    }

    public func merging(_ overrides: PronunciationDictionary) -> PronunciationDictionary {
        PronunciationDictionary(entries: entries.merging(overrides.entries) { _, override in override })
    }

    public func applying(to source: String) -> String {
        guard !source.isEmpty, !entries.isEmpty else { return source }

        let keys = entries.keys.sorted {
            if $0.count == $1.count {
                return $0.localizedCaseInsensitiveCompare($1) == .orderedAscending
            }
            return $0.count > $1.count
        }
        let alternatives = keys.map(NSRegularExpression.escapedPattern(for:)).joined(separator: "|")
        let pattern = "(?<![\\p{L}\\p{N}])(?:\(alternatives))(?![\\p{L}\\p{N}])"
        guard let expression = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return source
        }

        let mutable = NSMutableString(string: source)
        let matches = expression.matches(
            in: source,
            range: NSRange(location: 0, length: (source as NSString).length)
        )

        for match in matches.reversed() {
            let matched = (source as NSString).substring(with: match.range)
            guard let key = keys.first(where: {
                $0.compare(matched, options: [.caseInsensitive]) == .orderedSame
            }), let replacement = entries[key] else {
                continue
            }
            mutable.replaceCharacters(in: match.range, with: replacement)
        }

        return mutable as String
    }
}
