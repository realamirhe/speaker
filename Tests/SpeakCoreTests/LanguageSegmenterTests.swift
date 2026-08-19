import Testing
@testable import SpeakCore

@Test func routesAllArabicScriptToPersian() {
    let segments = LanguageSegmenter().segment("این یک متن فارسی است. العربية أيضاً")

    #expect(segments == [
        SpeechSegment(language: .persian, text: "این یک متن فارسی است. العربية أيضاً")
    ])
}

@Test func separatesPersianAndEnglishWithoutLosingPunctuation() {
    let segments = LanguageSegmenter().segment("سلام، hello world! خوبی؟")

    #expect(segments == [
        SpeechSegment(language: .persian, text: "سلام، "),
        SpeechSegment(language: .english, text: "hello world! "),
        SpeechSegment(language: .persian, text: "خوبی؟")
    ])
}

@Test func routesPunctuationOnlyTextToPersian() {
    let segments = LanguageSegmenter().segment("...")
    #expect(segments == [SpeechSegment(language: .persian, text: "...")])
}
