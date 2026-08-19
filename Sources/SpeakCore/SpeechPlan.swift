import Foundation

public struct SpeechPlan: Sendable {
    public let cleanedText: String
    public let segments: [SpeechSegment]

    public init(source: String, cleanMarkdown: Bool = true) {
        let cleaned = cleanMarkdown ? MarkdownSpeechCleaner().clean(source) : source
        cleanedText = cleaned
        segments = LanguageSegmenter().segment(cleaned)
    }
}
