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

    speak [--no-markdown] [--dry-run] [--debug] [--no-controls]
          [--rate 1|1.25|1.5|2] [--pronunciations path] [text]

Options:

    --dry-run
        Print the generated speech segments without speaking.

    --debug
        Print selected voice identifiers and segment text to standard error.

    --no-markdown
        Bypass Markdown parsing and use the original input text.

    --no-controls
        Speak without showing the playback panel.

    --rate 1|1.25|1.5|2
        Set the initial playback speed. The panel remembers the last speed used.

    --pronunciations path
        Load pronunciation overrides from a JSON object at the given path.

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
    ~/Library/Application Support/Speak/pronunciations.json
    ~/Library/Services/Speak.workflow

The pronunciation file is created only when it does not already exist, so
running the installer again does not overwrite personal entries. Its format is:

    {
      "API": "اِی پی آی",
      "JSON": "جِی سان",
      "README": "رید می"
    }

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
        -> SpeechPlan
        -> MarkdownSpeechCleaner and structured code readers
        -> pronunciation dictionary
        -> LanguageSegmenter
        -> AVSpeechSynthesizer
        -> Dariush for Arabic script, Evan for Latin script

Markdown is parsed with Apple's open-source swift-markdown package. The custom
speech renderer removes visual-only markers and announces headings, ordered and
unordered lists, nested items, task states, and tables. Fenced JSON is parsed and
described recursively. The Python reader recognizes common definitions, imports,
branches, loops, assignments, and returns, then falls back to named symbols and
line numbers for unfamiliar code.

Voice selection uses this fallback order:

    Persian
        1. com.apple.voice.enhanced.fa-IR.Dariush
        2. com.apple.voice.compact.fa-IR.Dariush
        3. Any installed voice returned for fa-IR

    English
        1. com.apple.voice.enhanced.en-US.Evan
        2. com.apple.voice.compact.en-US.Evan
        3. Any installed voice returned for en-US

The program speaks short chunks in sequence and keeps its run loop alive until
they finish or are cancelled. Changing speed restarts the current word-sized
position with the selected rate and applies that rate to subsequent chunks. It
does not use a fixed timeout.



PROJECT LAYOUT
--------------

    Package.swift
        Swift package definition and swift-markdown dependency.

    Sources/SpeakCore/LanguageSegmenter.swift
        Unicode-script detection and ordered segment construction.

    Sources/SpeakCore/MarkdownSpeechCleaner.swift
        Markdown structure and speech-friendly rendering.

    Sources/SpeakCore/StructuredCodeSpeechRenderer.swift
        Recursive JSON and line-oriented Python/code descriptions.

    Sources/SpeakCore/PronunciationDictionary.swift
        Built-in and user-defined pronunciation replacements.

    Sources/SpeakCore/SpeechPlan.swift
        Cleanup and segmentation orchestration.

    Sources/speak/main.swift
        CLI parsing, pronunciation loading, and process lifecycle.

    Sources/speak/SpeechDriver.swift
        Voice lookup, chunked synthesis, pause, stop, and rate changes.

    Sources/speak/PlaybackPanelController.swift
        Native transient playback controls.

    Tests/SpeakCoreTests/
        Tests for routing, punctuation, Markdown structure, JSON, Python,
        pronunciation replacement, inline code, and raw HTML.

    config/pronunciations.fa.json
        Default editable pronunciation entries installed for the current user.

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
hard breaks, inline code, code blocks, thematic breaks, lists, tables, and block
quotes.

SpeechDriver owns one AVSpeechSynthesizer. The CLI and playback panel use a single
main run loop for synthesizer and UI callbacks. User cancellation is successful;
unexpected cancellation produces a failing exit status.

Tests use Swift Testing. Add routing behavior to LanguageSegmenterTests.swift and
Markdown behavior to MarkdownSpeechCleanerTests.swift.


UNINSTALL
---------

Move these two installed items to the Trash:

    ~/Library/Application Support/Speak
    ~/Library/Services/Speak.workflow

No voice assets or macOS system files need to be restored.
