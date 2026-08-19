BUILD AND TEST
--------------

Run the complete test suite:

    swift test

Preview routing without producing audio:

    swift run speak --dry-run 'سلام، hello world!'

Expected routes:

    [persian] سلام،
    [english] hello world!

Run an audible mixed-language check:

    swift run speak --debug 'این یک متن فارسی است. This is English.'

The --debug option writes the language, selected Apple voice identifier, and
segment text to standard error before speaking it.


COMMAND-LINE USAGE
------------------

    speak [--no-markdown] [--dry-run] [--debug] [text]

Options:

    --dry-run
        Print the generated speech segments without speaking.

    --debug
        Print selected voice identifiers and segment text to standard error.

    --no-markdown
        Bypass Markdown parsing and use the original input text.

    --help, -h
        Print command help and exit.

Text may be supplied as command arguments:

    swift run speak 'این یک متن فارسی است.'

It may also be supplied as UTF-8 data through standard input:

    printf '%s\n' '# عنوان **مهم**' | swift run speak --dry-run

If no readable text remains after cleanup, the command writes an error to
standard error and exits with a non-zero status.


INSTALL THE QUICK ACTION
------------------------

Review scripts/install-quick-action.sh before running it. Then install the
release executable and Quick Action with:

    zsh scripts/install-quick-action.sh

The installer builds the release product and creates:

    ~/Library/Application Support/Speak/speak
    ~/Library/Services/Speak.workflow

It does not assign a keyboard shortcut. It also does not change speech
preferences, voice files, accessibility permissions, SIP, or clipboard contents.


ASSIGN OPTION-ESCAPE
--------------------

1. Open System Settings.
2. Open Keyboard -> Keyboard Shortcuts -> Services -> Text.
3. Find "Speak" and assign Option-Escape.
4. Select text in an application and press Option-Escape.

Apple's built-in Speak Selection may already reserve Option-Escape, preventing
the same shortcut from being assigned to the Quick Action. 😐

If that happens, open:

    System Settings
        -> Accessibility
        -> Read & Speak

Disable or change the built-in Speak Selection shortcut, then return to Keyboard
Shortcuts and assign Option-Escape to Speak.

The first Quick Action prototype also failed to appear in Services because its
workflow bundle did not include Contents/Info.plist. 😐 This repository includes
the required service metadata and the installer copies it into the installed
workflow.


HOW IT WORKS
------------

The normal Quick Action flow is:

    Selected text in an application
        -> macOS Services / Quick Action
        -> speak executable through standard input
        -> MarkdownSpeechCleaner
        -> LanguageSegmenter
        -> SpeechPlan
        -> AVSpeechSynthesizer
        -> Dariush for Arabic script, Evan for Latin script

Markdown is parsed with Apple's open-source swift-markdown package. The custom
speech renderer keeps readable content and inline code while removing formatting
markers, link destinations, and raw HTML tags.

Voice selection uses this fallback order:

    Persian
        1. com.apple.voice.enhanced.fa-IR.Dariush
        2. com.apple.voice.compact.fa-IR.Dariush
        3. Any installed voice returned for fa-IR

    English
        1. com.apple.voice.enhanced.en-US.Evan
        2. com.apple.voice.compact.en-US.Evan
        3. Any installed voice returned for en-US

The program queues every segment and keeps its run loop alive until all queued
utterances finish or are cancelled. It does not use a fixed timeout.



PROJECT LAYOUT
--------------

    Package.swift
        Swift package definition and swift-markdown dependency.

    Sources/SpeakCore/LanguageSegmenter.swift
        Unicode-script detection and ordered segment construction.

    Sources/SpeakCore/MarkdownSpeechCleaner.swift
        Markdown parsing and speech-friendly text rendering.

    Sources/SpeakCore/SpeechPlan.swift
        Cleanup and segmentation orchestration.

    Sources/speak/main.swift
        CLI parsing, voice lookup, AVSpeechSynthesizer lifecycle, and diagnostics.

    Tests/SpeakCoreTests/
        Tests for routing, punctuation, Markdown, inline code, and raw HTML.

    QuickActions/Speak.workflow/
        Automator Service template and service registration metadata.

    scripts/install-quick-action.sh
        Release builder and local-user installer.

    bin/speak-selection.swift
        Original investigation prototype retained for reference.


DEVELOPMENT NOTES
-----------------

LanguageSegmenter checks Unicode scalar ranges rather than asking macOS to infer
the language. Neutral characters such as spaces and punctuation are held until
the adjacent script is known. When the script changes, punctuation remains with
the preceding phrase.

MarkdownSpeechCleaner uses swift-markdown instead of regular expressions for the
document structure. Its renderer handles text, paragraphs, headings, soft and
hard breaks, inline code, code blocks, thematic breaks, lists, and block quotes.

SpeechDriver owns one AVSpeechSynthesizer. The CLI uses a single main run loop for
the synthesizer and its delegate callbacks. Cancellation produces a failing exit
status.

Tests use Swift Testing. Add routing behavior to LanguageSegmenterTests.swift and
Markdown behavior to MarkdownSpeechCleanerTests.swift.


UNINSTALL
---------

Move these two installed items to the Trash:

    ~/Library/Application Support/Speak
    ~/Library/Services/Speak.workflow

No voice assets or macOS system files need to be restored.

