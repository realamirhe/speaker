import Foundation

public struct SpeechPlan: Sendable {
    public let cleanedText: String
    public let segments: [SpeechSegment]

    public init(
        source: String,
        cleanMarkdown: Bool = true,
        pronunciationDictionary: PronunciationDictionary = .builtIn
    ) {
        let cleaned = cleanMarkdown ? MarkdownSpeechCleaner().clean(source) : source
        let pronounced = pronunciationDictionary.applying(to: cleaned)
        cleanedText = pronounced
        segments = LanguageSegmenter().segment(pronounced)
    }
}
