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
    private var listDepth = 0
    private let codeRenderer = StructuredCodeSpeechRenderer()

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
            append(codeRenderer.render(code: code.code, language: code.language))
        case let heading as Heading:
            append(headingPrefix(for: heading.level))
            renderChildren(of: heading)
            append(".\n")
        case let list as OrderedList:
            renderOrderedList(list)
        case let list as UnorderedList:
            renderUnorderedList(list)
        case let table as Table:
            renderTable(table)
        case is ThematicBreak:
            append("پایان بخش.\n")
        case is HTMLBlock, is InlineHTML:
            break
        case is Paragraph, is ListItem, is BlockQuote:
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

    private func headingPrefix(for level: Int) -> String {
        switch level {
        case 1:
            return "عنوان اصلی: "
        case 2:
            return "عنوان: "
        default:
            return "زیرعنوان سطح \(PersianNumberWords.cardinal(level)): "
        }
    }

    private mutating func renderOrderedList(_ list: OrderedList) {
        renderList(
            items: Array(list.listItems),
            startingAt: Int(list.startIndex),
            ordered: true
        )
    }

    private mutating func renderUnorderedList(_ list: UnorderedList) {
        renderList(items: Array(list.listItems), startingAt: 1, ordered: false)
    }

    private mutating func renderList(items: [ListItem], startingAt: Int, ordered: Bool) {
        let nested = listDepth > 0
        let kind = ordered ? "شماره‌دار " : ""
        append(
            "شروع \(nested ? "زیر" : "")فهرست \(kind)شامل "
                + "\(PersianNumberWords.cardinal(items.count)) مورد.\n"
        )

        listDepth += 1
        for (offset, item) in items.enumerated() {
            let index = startingAt + offset
            append(listDepth == 1 ? "مورد " : "زیرمورد ")
            append(PersianNumberWords.ordinal(index))
            append(": ")

            if let checkbox = item.checkbox {
                switch checkbox {
                case .checked:
                    append("انجام شده، ")
                case .unchecked:
                    append("انجام نشده، ")
                }
            }

            renderChildren(of: item)
            appendLineBreakIfNeeded()
        }
        listDepth -= 1

        append("پایان \(nested ? "زیر" : "")فهرست.\n")
    }

    private mutating func renderTable(_ table: Table) {
        let headers = Array(table.head.cells).map {
            $0.plainText.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let rows = Array(table.body.rows)

        append(
            "شروع جدول شامل \(PersianNumberWords.cardinal(headers.count)) ستون و "
                + "\(PersianNumberWords.cardinal(rows.count)) ردیف.\n"
        )

        if !headers.isEmpty {
            append("نام ستون‌ها: \(headers.joined(separator: "، ")).\n")
        }

        for (rowIndex, row) in rows.enumerated() {
            append("ردیف \(PersianNumberWords.ordinal(rowIndex + 1)): ")
            let cells = Array(row.cells)
            for (columnIndex, cell) in cells.enumerated() {
                let header = columnIndex < headers.count && !headers[columnIndex].isEmpty
                    ? headers[columnIndex]
                    : "ستون \(PersianNumberWords.ordinal(columnIndex + 1))"
                let value = cell.plainText.trimmingCharacters(in: .whitespacesAndNewlines)
                append("ستون \(header)، \(value.isEmpty ? "خالی" : value)")
                append(columnIndex == cells.count - 1 ? "." : "؛ ")
            }
            append("\n")
        }

        append("پایان جدول.\n")
    }

    private mutating func appendLineBreakIfNeeded() {
        if !output.hasSuffix("\n") {
            append("\n")
        }
    }
}
