import Foundation

struct StructuredCodeSpeechRenderer {
    func render(code: String, language: String?) -> String {
        switch language?.lowercased() {
        case "json":
            return renderJSON(code)
        case "python", "py":
            return renderPython(code)
        default:
            return renderGeneric(code, language: language)
        }
    }

    private func renderJSON(_ source: String) -> String {
        guard let data = source.data(using: .utf8),
              let value = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) else {
            return "بلوک کد جِی سان نامعتبر است.\n" + renderLines(source) + "پایان بلوک کد.\n"
        }

        var output = "شروع بلوک کد جِی سان.\n"
        output += describeJSON(value, subject: nil)
        output += "پایان بلوک کد جِی سان.\n"
        return output
    }

    private func describeJSON(_ value: Any, subject: String?) -> String {
        let prefix = subject.map { "\($0)، " } ?? ""

        if let object = value as? [String: Any] {
            let keys = object.keys.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
            var output = "\(prefix)یک شیء شامل \(PersianNumberWords.cardinal(keys.count)) کلید است.\n"
            for key in keys {
                guard let child = object[key] else { continue }
                output += describeJSON(child, subject: "کلید \(speakIdentifier(key))")
            }
            return output
        }

        if let array = value as? [Any] {
            var output = "\(prefix)یک آرایه شامل \(PersianNumberWords.cardinal(array.count)) عضو است.\n"
            for (index, child) in array.enumerated() {
                output += describeJSON(
                    child,
                    subject: "عضو \(PersianNumberWords.ordinal(index + 1))"
                )
            }
            return output
        }

        if value is NSNull {
            return "\(prefix)مقدار خالی دارد.\n"
        }

        if let boolean = value as? Bool {
            return "\(prefix)مقدار \(boolean ? "درست" : "نادرست") دارد.\n"
        }

        if let number = value as? NSNumber {
            let doubleValue = number.doubleValue
            let spokenNumber: String
            if doubleValue.rounded() == doubleValue,
               doubleValue >= 0,
               doubleValue < 1_000 {
                spokenNumber = PersianNumberWords.cardinal(number.intValue)
            } else {
                spokenNumber = number.stringValue
            }
            return "\(prefix)مقدار \(spokenNumber) دارد.\n"
        }

        if let string = value as? String {
            return "\(prefix)مقدار \(string) دارد.\n"
        }

        return "\(prefix)مقدار ناشناخته دارد.\n"
    }

    private func renderPython(_ source: String) -> String {
        var output = "شروع بلوک کد پایتون.\n"
        let lines = source.split(separator: "\n", omittingEmptySubsequences: false)

        for line in lines where !line.trimmingCharacters(in: .whitespaces).isEmpty {
            let rawLine = String(line)
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
            let indentation = rawLine.prefix { $0 == " " || $0 == "\t" }.reduce(0) {
                $0 + ($1 == "\t" ? 4 : 1)
            }
            let level = indentation == 0 ? 0 : max(1, indentation / 4)
            let context = level == 0
                ? ""
                : "در سطح \(PersianNumberWords.cardinal(level))، "
            output += context + describePythonLine(trimmed) + "\n"
        }

        output += "پایان بلوک کد پایتون.\n"
        return output
    }

    private func describePythonLine(_ line: String) -> String {
        if line.hasPrefix("#") {
            return "توضیح: \(line.dropFirst().trimmingCharacters(in: .whitespaces))."
        }

        if line.hasPrefix("@") {
            return "دکوراتور \(speakExpression(String(line.dropFirst())))."
        }

        if let captures = captures(
            in: line,
            pattern: "^(async\\s+)?def\\s+([A-Za-z_][A-Za-z0-9_]*)\\s*\\((.*)\\)\\s*(?:->\\s*([^:]+))?\\s*:$"
        ) {
            let asynchronous = captures[0] == nil ? "" : "ناهمگام "
            let name = speakIdentifier(captures[1] ?? "")
            let parameters = (captures[2] ?? "")
                .split(separator: ",")
                .map { speakExpression(String($0)) }
                .filter { !$0.isEmpty }
            let inputs = parameters.isEmpty
                ? "بدون ورودی"
                : "با ورودی‌های " + parameters.joined(separator: "، ")
            let returnType = captures[3].map { " و خروجی \(speakExpression($0))" } ?? ""
            return "تعریف تابع \(asynchronous)\(name)، \(inputs)\(returnType)."
        }

        if let captures = captures(
            in: line,
            pattern: "^class\\s+([A-Za-z_][A-Za-z0-9_]*)(?:\\s*\\((.*)\\))?\\s*:$"
        ) {
            let name = speakIdentifier(captures[0] ?? "")
            let parents = captures[1].map { " با پایهٔ \(speakExpression($0))" } ?? ""
            return "تعریف کلاس \(name)\(parents)."
        }

        if let captures = captures(in: line, pattern: "^from\\s+(.+?)\\s+import\\s+(.+)$") {
            return "از \(speakExpression(captures[0] ?? ""))، وارد کردن \(speakExpression(captures[1] ?? ""))."
        }

        if let captures = captures(in: line, pattern: "^import\\s+(.+)$") {
            return "وارد کردن \(speakExpression(captures[0] ?? ""))."
        }

        if let captures = captures(in: line, pattern: "^return(?:\\s+(.+))?$") {
            let value = captures[0].map(speakExpression) ?? "بدون مقدار"
            return "بازگرداندن \(value)."
        }

        if let captures = captures(in: line, pattern: "^if\\s+(.+):$") {
            return "اگر \(speakExpression(captures[0] ?? ""))."
        }

        if let captures = captures(in: line, pattern: "^elif\\s+(.+):$") {
            return "وگرنه اگر \(speakExpression(captures[0] ?? ""))."
        }

        if line == "else:" {
            return "در غیر این صورت."
        }

        if let captures = captures(in: line, pattern: "^for\\s+(.+?)\\s+in\\s+(.+):$") {
            return "برای هر \(speakExpression(captures[0] ?? "")) در \(speakExpression(captures[1] ?? ""))."
        }

        if let captures = captures(in: line, pattern: "^while\\s+(.+):$") {
            return "تا زمانی که \(speakExpression(captures[0] ?? ""))."
        }

        if line == "try:" {
            return "شروع تلاش."
        }

        if let captures = captures(in: line, pattern: "^except(?:\\s+(.+?))?:$") {
            let error = captures[0].map { " برای خطای \(speakExpression($0))" } ?? ""
            return "رسیدگی به خطا\(error)."
        }

        if line == "finally:" {
            return "در پایان، در هر حالت."
        }

        if let captures = captures(
            in: line,
            pattern: "^([A-Za-z_][A-Za-z0-9_.]*)\\s*=\\s*(?!=)(.+)$"
        ) {
            return "مقدار \(speakIdentifier(captures[0] ?? "")) برابر \(speakExpression(captures[1] ?? "")) است."
        }

        return "دستور: \(speakExpression(line))."
    }

    private func renderGeneric(_ source: String, language: String?) -> String {
        let name = language.map(speakIdentifier) ?? "نامشخص"
        return "شروع بلوک کد \(name).\n" + renderLines(source) + "پایان بلوک کد.\n"
    }

    private func renderLines(_ source: String) -> String {
        source
            .split(separator: "\n", omittingEmptySubsequences: false)
            .enumerated()
            .filter { !$0.element.trimmingCharacters(in: .whitespaces).isEmpty }
            .map {
                "خط \(PersianNumberWords.ordinal($0.offset + 1)): \(speakExpression(String($0.element))).\n"
            }
            .joined()
    }

    private func speakIdentifier(_ source: String) -> String {
        source
            .replacingOccurrences(of: "_", with: " آندرلاین ")
            .replacingOccurrences(of: ".", with: " نقطه ")
            .replacingOccurrences(of: "-", with: " خط تیره ")
            .replacingOccurrences(of: "[\\t ]+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }

    private func speakExpression(_ source: String) -> String {
        var result = source.trimmingCharacters(in: .whitespaces)

        if result.count >= 3,
           (result.hasPrefix("f\"") && result.hasSuffix("\"")
            || result.hasPrefix("f'") && result.hasSuffix("'")) {
            let content = String(result.dropFirst(2).dropLast())
            return "رشتهٔ قالب‌دار " + speakTemplateString(content)
        }

        if result.count >= 2,
           (result.hasPrefix("\"") && result.hasSuffix("\"")
            || result.hasPrefix("'") && result.hasSuffix("'")) {
            return "رشتهٔ " + String(result.dropFirst().dropLast())
        }

        let replacements = [
            ("===", " کاملاً برابر است با "),
            ("==", " برابر است با "),
            ("!=", " برابر نیست با "),
            (">=", " بزرگ‌تر یا برابر با "),
            ("<=", " کوچک‌تر یا برابر با "),
            ("->", " با خروجی "),
            ("**", " به توان "),
            ("//", " تقسیم صحیح بر "),
            ("True", " درست "),
            ("False", " نادرست "),
            ("None", " مقدار خالی "),
            ("+", " به‌علاوه "),
            ("-", " منهای "),
            ("*", " ضرب‌در "),
            ("/", " تقسیم بر "),
            ("=", " مساوی "),
            (">", " بزرگ‌تر از "),
            ("<", " کوچک‌تر از "),
            ("(", " پرانتز باز "),
            (")", " پرانتز بسته "),
            ("[", " کروشه باز "),
            ("]", " کروشه بسته "),
            ("{", " آکولاد باز "),
            ("}", " آکولاد بسته "),
            ("_", " آندرلاین "),
            (".", " نقطه "),
            (":", " دونقطه "),
            (",", "، "),
            ("\"", " "),
            ("'", " ")
        ]

        for (token, spoken) in replacements {
            result = result.replacingOccurrences(of: token, with: spoken)
        }

        return result
            .replacingOccurrences(of: "[\\t ]+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }

    private func speakTemplateString(_ source: String) -> String {
        guard let expression = try? NSRegularExpression(pattern: "\\s*\\{([^{}]+)\\}") else {
            return source
        }

        let mutable = NSMutableString(string: source)
        let matches = expression.matches(
            in: source,
            range: NSRange(location: 0, length: (source as NSString).length)
        )
        for match in matches.reversed() {
            let value = (source as NSString).substring(with: match.range(at: 1))
            mutable.replaceCharacters(
                in: match.range,
                with: "، با مقدار \(speakIdentifier(value))، "
            )
        }
        return (mutable as String)
            .replacingOccurrences(of: "[\\t ]+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func captures(in source: String, pattern: String) -> [String?]? {
        guard let expression = try? NSRegularExpression(pattern: pattern),
              let match = expression.firstMatch(
                in: source,
                range: NSRange(location: 0, length: (source as NSString).length)
              ),
              match.range.location == 0,
              NSMaxRange(match.range) == (source as NSString).length else {
            return nil
        }

        return (1..<match.numberOfRanges).map { index in
            let range = match.range(at: index)
            guard range.location != NSNotFound else { return nil }
            return (source as NSString).substring(with: range)
        }
    }
}
