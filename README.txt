SPEAK
=====

A Read & Speak alternative for macOS, built because Speak Selection did not
work correctly for Persian text.


OVERVIEW
--------

Speak is a small native macOS command-line program and Quick Action. It reads
selected text with Apple's own speech synthesizer while making the voice-routing
decision itself.

The project exists because macOS Speak Selection can send Persian text to an
Arabic voice even when Apple's Dariush Persian voice is installed and working.
Speak keeps the native speech quality and replaces only the routing layer.

The executable is named "speak". The reusable Swift module is named
"SpeakCore". The macOS Quick Action is shown as "Speak" in the Services menu.


THE PROBLEM
-----------

The following setup was confirmed during the original investigation:

* AVSpeechSynthesizer correctly spoke text with the fa-IR voice.
* macOS Speak Selection still classified Persian text incorrectly and selected
  an Arabic voice. 😐
* Changing the general voice setup did not provide a reliable routing override
  for Speak Selection. 😐

The speech engine was therefore usable; the built-in language-routing behavior
was not. Speak avoids modifications to system voice assets, SIP, private voice
mappings, and other macOS internals.


BEHAVIOR
--------

Speak applies these rules:

* Persian, Arabic, Urdu, and other Arabic-script characters use Dariush.
* Latin-script characters use Evan.
* Mixed-script input is split into ordered speech segments.
* Spaces and punctuation are preserved when segments are split.
* Markdown headings, lists, task states, and tables are announced so their
  structure can be understood without looking at the screen.
* Fenced JSON is described recursively by key, value, object, and array.
* Common Python statements are converted to a less symbol-heavy description.
* A transient playback panel provides pause, stop, and 1x, 1.25x, 1.5x, and 2x
  speed controls.
* User-defined pronunciations are applied before language segmentation.
* No Arabic voice is deliberately selected.
* The process exits after the final utterance finishes.
* No background daemon, menu-bar process, or clipboard replacement is used.

Routing every Arabic-script character to Dariush is intentional. It reflects the
requirements of this project and is not intended to be general-purpose language
identification.


REQUIREMENTS
------------

Runtime:

* macOS 13 or newer.
* Apple's Dariush Persian voice.
* Apple's Evan English voice.

Development:

* Xcode or a Swift 6 toolchain.
* Network access during the first dependency resolution, unless
  swift-markdown is already cached.

Voices can be inspected or installed from:

    System Settings
        -> Accessibility
        -> Read & Speak
        -> System voice
        -> Manage Voices

Dariush Enhanced is preferred but not required when the Compact voice or another
fa-IR voice is available.


KNOWN LIMITATIONS
-----------------

* Applications must expose selected text through the standard macOS Services
  system. Some applications do not.
* There is no Accessibility API fallback for applications that do not support
  Services.
* Arabic-script languages are intentionally spoken with Dariush, even when the
  text is actually Arabic or Urdu.
* Only Persian and English voice routes are currently implemented.
* Python reading is a deterministic, line-oriented description of common
  statements; it is not a complete Python parser.
* Pitch, volume, and per-user voice selection are not configurable.


FUTURE WORK
-----------

The scoped plan for optional, local Persian voice cloning with MLX is tracked in
TODO.md. It is deliberately separate from the native Apple voice path and has
not been installed or enabled yet.
