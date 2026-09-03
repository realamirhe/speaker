import Testing
@testable import SpeakCore

@Test func removesMarkdownSyntaxAndLinkTargets() {
    let source = """
    # عنوان

    این **مهم** است و [مستندات](https://example.com) را بخوان.
    """

    let cleaned = MarkdownSpeechCleaner().clean(source)
    #expect(cleaned == "عنوان اصلی: عنوان.\nاین مهم است و مستندات را بخوان.")
}

@Test func keepsInlineCodeButNotBackticks() {
    let cleaned = MarkdownSpeechCleaner().clean("Use `speak --debug` here.")
    #expect(cleaned == "Use speak --debug here.")
}

@Test func ignoresRawHTML() {
    let cleaned = MarkdownSpeechCleaner().clean("Hello <span>hidden markup</span> world")
    #expect(cleaned == "Hello hidden markup world")
}

@Test func announcesOrderedListsAndNestedItems() {
    let source = """
    1. نصب برنامه
    2. تنظیمات صدا
       - انتخاب گوینده
       - تنظیم سرعت
    3. اجرای دستور
    """

    let cleaned = MarkdownSpeechCleaner().clean(source)
    #expect(cleaned == """
    شروع فهرست شماره‌دار شامل سه مورد.
    مورد اول: نصب برنامه
    مورد دوم: تنظیمات صدا
    شروع زیرفهرست شامل دو مورد.
    زیرمورد اول: انتخاب گوینده
    زیرمورد دوم: تنظیم سرعت
    پایان زیرفهرست.
    مورد سوم: اجرای دستور
    پایان فهرست.
    """)
}

@Test func announcesTaskState() {
    let cleaned = MarkdownSpeechCleaner().clean("- [x] نصب شده\n- [ ] باقی مانده")
    #expect(cleaned == """
    شروع فهرست شامل دو مورد.
    مورد اول: انجام شده، نصب شده
    مورد دوم: انجام نشده، باقی مانده
    پایان فهرست.
    """)
}

@Test func readsTablesByHeaderAndRow() {
    let source = """
    | کلید | مقدار |
    | --- | --- |
    | name | علی |
    """

    let cleaned = MarkdownSpeechCleaner().clean(source)
    #expect(cleaned == """
    شروع جدول شامل دو ستون و یک ردیف.
    نام ستون‌ها: کلید، مقدار.
    ردیف اول: ستون کلید، name؛ ستون مقدار، علی.
    پایان جدول.
    """)
}

@Test func recursivelyReadsJSONCodeBlocks() {
    let source = """
    ```json
    {"user":{"name":"علی","active":true},"count":3}
    ```
    """

    let cleaned = MarkdownSpeechCleaner().clean(source)
    #expect(cleaned.contains("شروع بلوک کد جِی سان."))
    #expect(cleaned.contains("کلید count، مقدار سه دارد."))
    #expect(cleaned.contains("کلید user، یک شیء شامل دو کلید است."))
    #expect(cleaned.contains("کلید active، مقدار درست دارد."))
    #expect(cleaned.contains("کلید name، مقدار علی دارد."))
    #expect(cleaned.hasSuffix("پایان بلوک کد جِی سان."))
}

@Test func describesCommonPythonStatements() {
    let source = """
    ```python
    def greet(name):
        message = f"سلام {name}"
        return message
    ```
    """

    let cleaned = MarkdownSpeechCleaner().clean(source)
    #expect(cleaned.contains("تعریف تابع greet، با ورودی‌های name."))
    #expect(cleaned.contains("در سطح یک، مقدار message برابر رشتهٔ قالب‌دار سلام، با مقدار name، است."))
    #expect(cleaned.contains("در سطح یک، بازگرداندن message."))
}

@Test func appliesPronunciationDictionaryBeforeLanguageRouting() {
    let dictionary = PronunciationDictionary(entries: ["JSON": "جیسون", "API": "اِی پی آی"])
    let plan = SpeechPlan(
        source: "JSON and API",
        cleanMarkdown: false,
        pronunciationDictionary: dictionary
    )

    #expect(plan.cleanedText == "جیسون and اِی پی آی")
    #expect(plan.segments.first == SpeechSegment(language: .persian, text: "جیسون "))
}

@Test func pronunciationEntriesRespectWordBoundaries() {
    let dictionary = PronunciationDictionary(entries: ["API": "اِی پی آی"])
    #expect(dictionary.applying(to: "API APIs CAPITAL") == "اِی پی آی APIs CAPITAL")
}
