import Foundation
import Markdown

public struct MarkdownSpeechCleaner: Sendable {
    public init() {}

    public func clean(_ source: String) -> String {
        let document = Document(parsing: source)
        var renderer = SpeechTextRenderer()
        renderer.render(document)
        return normalize(renderer.output)
    }

    private func normalize(_ source: String) -> String {
        source
            .replacingOccurrences(of: "[\\t ]+", with: " ", options: .regularExpression)
            .replacingOccurrences(of: " *\\n *", with: "\n", options: .regularExpression)
            .replacingOccurrences(of: "\\n{3,}", with: "\n\n", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private struct SpeechTextRenderer {
    var output = ""

    mutating func render(_ markup: Markup) {
        switch markup {
        case let text as Text:
            append(text.string)
        case is SoftBreak:
            append(" ")
        case is LineBreak:
            append("\n")
        case let code as InlineCode:
            append(code.code)
        case let code as CodeBlock:
            append(code.code)
            append("\n")
        case is ThematicBreak:
            append(".\n")
        case is HTMLBlock, is InlineHTML:
            break
        case is Paragraph, is Heading, is ListItem, is BlockQuote:
            renderChildren(of: markup)
            append("\n")
        default:
            renderChildren(of: markup)
        }
    }

    private mutating func renderChildren(of markup: Markup) {
        for child in markup.children {
            render(child)
        }
    }

    private mutating func append(_ string: String) {
        output.append(string)
    }
}
