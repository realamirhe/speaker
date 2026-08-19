import Testing
@testable import SpeakCore

@Test func removesMarkdownSyntaxAndLinkTargets() {
    let source = """
    # عنوان

    این **مهم** است و [مستندات](https://example.com) را بخوان.
    """

    let cleaned = MarkdownSpeechCleaner().clean(source)
    #expect(cleaned == "عنوان\nاین مهم است و مستندات را بخوان.")
}

@Test func keepsInlineCodeButNotBackticks() {
    let cleaned = MarkdownSpeechCleaner().clean("Use `speak --debug` here.")
    #expect(cleaned == "Use speak --debug here.")
}

@Test func ignoresRawHTML() {
    let cleaned = MarkdownSpeechCleaner().clean("Hello <span>hidden markup</span> world")
    #expect(cleaned == "Hello hidden markup world")
}
